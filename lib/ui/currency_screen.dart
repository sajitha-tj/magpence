import 'dart:io' show SocketException;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/currencies.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import '../domain/rate.dart';
import '../domain/rate_text.dart';
import 'file_widgets.dart';
import 'icons.dart';
import 'rate_widgets.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// The currency of the app, and the rates of others.
class CurrencyScreen extends StatefulWidget {
  const CurrencyScreen({super.key});

  @override
  State<CurrencyScreen> createState() => _CurrencyScreenState();
}

class _CurrencyScreenState extends State<CurrencyScreen> with OneAtATime {
  void _open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  Future<void> _switch(bool on) =>
      on ? askForLiveRates(context) : context.readStore.setLiveRates(false);

  Future<void> _advanced() async {
    final others = context.readStore.otherCurrencies;
    final picked = others.length == 1
        ? others.single
        : await showPanel<Currency>(
            context,
            title: 'For which currency?',
            builder: (context) => ListView(
              shrinkWrap: true,
              children: [
                for (final c in others)
                  LinkRow(
                    leading: const MagIcon('coins'),
                    title: c.name,
                    subtitle: c.code,
                    onTap: () => Navigator.pop(context, c),
                  ),
              ],
            ),
          );
    if (picked != null && mounted) _open(BankRateScreen(picked));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final others = store.otherCurrencies;
    final sites = {
      for (final c in others)
        if (store.hasAgreed(c.code))
          store.bankAddress(c.code)?.host ?? rateSite,
    };
    return Scaffold(
      appBar: AppBar(title: const Text('Currency')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            _panel([
              LinkRow(
                leading: const MagIcon('currency'),
                title: '${store.currency.name} (${store.currency.symbol})',
                subtitle: 'The currency of the app',
                onTap: () => _open(const _ChangeScreen()),
              ),
            ]),
            const SizedBox(height: 12),
            _panel([
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Live exchange rates',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
                ),
                subtitle: Text(
                  !store.liveRates
                      ? 'Off. The app doesn’t use the internet.'
                      : sites.isEmpty
                      ? 'On. Nothing is looked up at the moment.'
                      : 'On. Looked up at ${sites.join(' and ')}, at most '
                            'once a day.',
                  style: context.muted,
                ),
                value: store.liveRates,
                onChanged: (on) => once(() => _switch(on)),
              ),
              if (store.liveRates && others.isNotEmpty)
                LinkRow(
                  leading: const MagIcon('sliders'),
                  title: 'Advanced',
                  subtitle: 'Use your bank’s own rates',
                  onTap: () => once(_advanced),
                ),
            ]),
            const SizedBox(height: 20),
            Text('Rates', style: context.title),
            const SizedBox(height: 8),
            if (others.isEmpty)
              Text(
                'Rates are for accounts in another currency. You can add one '
                'in Accounts.',
                style: context.muted,
              )
            else
              for (final c in others) ..._rates(store, c),
          ],
        ),
      ),
    );
  }

  Widget _panel(List<Widget> children) => Panel(
    gap: 0,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    children: children,
  );

  List<Widget> _rates(AppStore store, Currency c) {
    final rate = store.rateOf(c.code);
    final own = store.ownRate(c.code);
    final bank = store.bankAddress(c.code)?.host;
    final isLive = rate?.kind == RateKind.live;
    Widget? value(Rate? rate) => rate == null
        ? null
        : Text(formatRate(rate.value, store.currency), style: context.amount);
    String from(Rate rate) => switch (rate.kind) {
      RateKind.live =>
        '${bank == null ? 'Live' : 'From $bank'}, ${fullDate(rate.date)}',
      RateKind.moved => 'From moving money on ${briefDate(rate.date)}',
      RateKind.typed => 'Typed on ${briefDate(rate.date)}',
    };
    final String? problem;
    if (!store.liveRates) {
      problem = null;
    } else if (!store.hasAgreed(c.code)) {
      problem = 'Open Advanced to say if Magpence can contact $bank.';
    } else if (store.rateFailed(c.code)) {
      problem =
          'Couldn’t read ${bank == null ? 'the live rate' : 'your bank’s rate'}.'
          '${own == null ? '' : ' Using your own rate from ${own.date.day} ${monthNames[own.date.month - 1]}.'}';
    } else {
      problem = null;
    }
    return [
      _panel([
        LinkRow(
          leading: MagIcon(isLive ? 'coins' : 'edit'),
          title: c.name,
          subtitle: rate == null ? 'No rate yet. Tap to type one.' : from(rate),
          trailing: value(rate),
          onTap: () => typeRate(context, c),
        ),
        if (isLive)
          LinkRow(
            leading: const MagIcon('edit'),
            title: 'Your own rate',
            subtitle: own == null ? 'For when there is no internet' : from(own),
            trailing: value(own),
            onTap: () => typeRate(context, c),
          ),
      ]),
      if (problem != null) Caution(problem),
      const SizedBox(height: 12),
    ];
  }
}

/// Reads the rate of one currency from the person's own bank.
class BankRateScreen extends StatefulWidget {
  const BankRateScreen(this.currency, {super.key});

  final Currency currency;

  @override
  State<BankRateScreen> createState() => _BankRateScreenState();
}

class _BankRateScreenState extends State<BankRateScreen> with OneAtATime {
  late final _address = TextEditingController(
    text: context.readStore.bankAddress(widget.currency.code)?.toString(),
  );
  bool _looking = false;
  String? _error;
  Uri? _from;
  List<FoundRate> _found = const [];
  FoundRate? _picked;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _lookUp(Uri address) async {
    final store = context.readStore;
    final code = widget.currency.code;
    FocusScope.of(context).unfocus();
    setState(() {
      _looking = true;
      _error = null;
      _found = const [];
      _picked = null;
    });
    List<FoundRate>? found;
    String? error;
    try {
      found = await store.lookUpBank(code, address);
      if (found == null) {
        error =
            'Magpence can’t find a rate for $code there. It has to be the '
            'address that the page gets its numbers from, not the page itself.';
      }
    } on SocketException {
      error =
          'That site can’t be reached. Check the address and your internet.';
    }
    if (!mounted) return;
    // Leaves out numbers that can't be a rate, such as a position in a list.
    final last = (store.ownRate(code) ?? store.liveRate(code))?.value;
    final likely = [
      for (final f in found ?? const <FoundRate>[])
        if (last == null || (f.value > last / 5 && f.value < last * 5)) f,
    ];
    setState(() {
      _looking = false;
      _error = error;
      _from = address;
      _found = likely.isEmpty ? found ?? const [] : likely;
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = widget.currency;
    final address = parseBankAddress(_address.text);
    final last = store.ownRate(c.code);
    final picked = _picked;
    return Scaffold(
      appBar: AppBar(title: const Text('Your bank’s rates')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            TextField(
              controller: _address,
              keyboardType: TextInputType.url,
              autocorrect: false,
              enableSuggestions: false,
              minLines: 1,
              maxLines: 4,
              // An address has no line breaks.
              inputFormatters: [
                FilteringTextInputFormatter.deny(RegExp(r'\s')),
              ],
              decoration: InputDecoration(
                labelText: 'Address for ${c.name}',
                errorText: _error,
                errorMaxLines: 4,
              ),
              onChanged: (_) => setState(() {
                _error = null;
                _found = const [];
                _picked = null;
              }),
            ),
            const SizedBox(height: 4),
            Caution(
              address != null
                  ? 'Magpence will contact ${address.host} at most once a day. '
                        'Your amounts and records stay on your phone.'
                  : 'Paste the https address that your bank’s page gets its '
                        'rates from. It has to give plain data (JSON), and not '
                        'every bank has one.',
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: address == null || _looking
                  ? null
                  : () => once(() => _lookUp(address)),
              child: Text(_looking ? 'Looking…' : 'Agree and look up rates'),
            ),
            if (_found.isNotEmpty) ...[
              const SizedBox(height: 20),
              Text(
                'Which one is ${oneOf(c)} in ${store.currency.code}?',
                style: context.title,
              ),
              const SizedBox(height: 8),
              Panel(
                gap: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                children: [
                  for (final f in _found)
                    Semantics(
                      selected: f == picked,
                      child: LinkRow(
                        leading: MagIcon(
                          'check',
                          color: f == picked
                              ? context.colors.link
                              : Colors.transparent,
                        ),
                        title: f.label,
                        trailing: Text(
                          formatRate(f.value, store.currency),
                          style: context.amount,
                        ),
                        onTap: () => setState(() => _picked = f),
                      ),
                    ),
                ],
              ),
              Caution(
                'Buying is usually what the bank gives you for ${oneOf(c)}, '
                'and selling is what you pay for it.'
                '${last == null ? '' : ' Your own rate is ${formatRate(last.value, store.currency)}.'}',
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: picked == null
                    ? null
                    : () => once(() async {
                        final navigator = Navigator.of(context);
                        await store.useBank(c.code, _from!, picked);
                        navigator.pop();
                      }),
                child: const Text('Use this rate'),
              ),
            ],
            if (store.bankAddress(c.code) != null) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => once(() async {
                  final navigator = Navigator.of(context);
                  await store.stopBank(c.code);
                  navigator.pop();
                }),
                child: const Text('Go back to $rateSite'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Changes the currency later on.
class _ChangeScreen extends StatelessWidget {
  const _ChangeScreen();

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Currency of the app')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: CurrencyList(
            selected: store.currency,
            onPick: (picked) async {
              if (picked.code == store.currency.code) return;
              final navigator = Navigator.of(context);
              final yes = await confirm(
                context,
                title: 'Change to ${picked.name}?',
                text:
                    'Your amounts keep their numbers and are not converted. '
                    '100 ${store.currency.code} becomes 100 ${picked.code}.',
                action: 'Change',
              );
              if (!yes) return;
              await store.setCurrency(picked.code);
              navigator.pop();
            },
          ),
        ),
      ),
    );
  }
}

/// Every currency, with a search field that stays at the top.
class CurrencyList extends StatefulWidget {
  const CurrencyList({
    super.key,
    this.fromRegion = false,
    required this.selected,
    required this.onPick,
  });

  /// Whether the first one was found from the phone's region.
  final bool fromRegion;
  final Currency selected;
  final ValueChanged<Currency> onPick;

  @override
  State<CurrencyList> createState() => _CurrencyListState();
}

class _CurrencyListState extends State<CurrencyList> {
  String _query = '';

  /// The one in use when the list opened stays at the top.
  late final Currency _first = widget.selected;

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final found = [_first, ...currencies.where((x) => x.code != _first.code)]
        .where(
          (x) =>
              '${x.code} ${x.name} ${x.symbol}'.toLowerCase().contains(query),
        )
        .toList();
    return CustomScrollView(
      slivers: [
        PinnedHeaderSliver(
          child: ColoredBox(
            color: context.colors.bg,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search currencies',
                  prefixIcon: Center(widthFactor: 1, child: MagIcon('search')),
                ),
                onChanged: (text) => setState(() => _query = text),
              ),
            ),
          ),
        ),
        if (found.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
              child: Text(
                'No currency matches that. Try its three-letter code.',
                style: context.muted,
              ),
            ),
          )
        else
          SliverList.builder(
            itemCount: found.length,
            itemBuilder: (_, i) => _CurrencyRow(
              found[i],
              note: widget.fromRegion && found[i].code == _first.code
                  ? "${found[i].code}, from your phone's region"
                  : found[i].code,
              selected: found[i].code == widget.selected.code,
              onTap: () => widget.onPick(found[i]),
            ),
          ),
      ],
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow(
    this.currency, {
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final Currency currency;
  final String note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          selected: selected,
          selectedTileColor: c.tint,
          selectedColor: c.ink,
          leading: Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Brand.gold : c.bar,
              borderRadius: BorderRadius.circular(14),
            ),
            child: FittedBox(
              child: Text(
                currency.symbol,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: selected ? Brand.ink : c.ink,
                ),
              ),
            ),
          ),
          title: Text(
            currency.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(note, style: context.muted),
          trailing: selected ? MagIcon('check', color: c.link) : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
