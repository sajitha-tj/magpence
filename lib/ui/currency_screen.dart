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
import 'pickers.dart';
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

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final others = store.otherCurrencies;
    final sites = {
      for (final c in others)
        if (!store.usesOwnRate(c.code) && store.hasAgreed(c.code))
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
            else ...[
              _panel([
                for (final c in others)
                  LinkRow(
                    leading: MagIcon(
                      store.rateOf(c.code)?.kind == RateKind.live
                          ? 'coins'
                          : 'edit',
                    ),
                    title: c.name,
                    subtitle: switch (store.rateOf(c.code)) {
                      null => 'No rate yet',
                      final rate => _source(store, c, rate, briefDate),
                    },
                    trailing: switch (store.rateOf(c.code)) {
                      null => null,
                      final rate => Text(
                        formatRate(rate.value, store.currency),
                        style: context.amount,
                      ),
                    },
                    onTap: () => _open(RateScreen(c)),
                  ),
              ]),
              const SizedBox(height: 8),
              for (final c in others)
                if (_problem(store, c) case final problem?)
                  Caution('${c.name}: $problem'),
              Text(
                'Tap a currency to change where its rate comes from.',
                style: context.muted,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

Widget _panel(List<Widget> children) => Panel(
  gap: 0,
  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
  children: children,
);

/// `Frankfurter, 29 Dec`
String _source(
  AppStore store,
  Currency c,
  Rate rate,
  String Function(DateTime) day,
) => switch (rate.kind) {
  RateKind.live =>
    '${store.bankAddress(c.code)?.host ?? 'Frankfurter'}, ${day(rate.date)}',
  RateKind.moved => 'From moving money on ${briefDate(rate.date)}',
  RateKind.typed => 'Your own rate, ${day(rate.date)}',
};

/// Why the rate of [c] isn't the one that was asked for, if so.
String? _problem(AppStore store, Currency c) {
  if (!store.liveRates || store.usesOwnRate(c.code)) return null;
  final bank = store.bankAddress(c.code)?.host;
  if (!store.hasAgreed(c.code)) {
    return 'Magpence needs your OK to contact $bank. Pick My bank to give it.';
  }
  if (!store.rateFailed(c.code)) return null;
  final own = store.ownRate(c.code);
  return 'Couldn’t read ${bank == null ? 'the live rate' : 'your bank’s rate'}.'
      '${own == null ? '' : ' Using your own rate from ${own.date.day} ${monthNames[own.date.month - 1]}.'}';
}

/// The rate of one currency, and where it comes from.
class RateScreen extends StatefulWidget {
  const RateScreen(this.currency, {super.key});

  final Currency currency;

  @override
  State<RateScreen> createState() => _RateScreenState();
}

class _RateScreenState extends State<RateScreen> with OneAtATime {
  String get _code => widget.currency.code;

  /// Asks before the internet is used for the first time.
  Future<bool> _mayLookUp() async =>
      context.readStore.liveRates || await askForLiveRates(context);

  Future<void> _useUsual() async {
    final store = context.readStore;
    if (!await _mayLookUp()) return;
    if (store.usesOwnRate(_code) || store.bankAddress(_code) != null) {
      await store.useUsualRate(_code);
    }
  }

  Future<void> _useBank() async {
    if (!await _mayLookUp() || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => BankRateScreen(widget.currency)),
    );
  }

  Future<void> _useOwn() async {
    final store = context.readStore;
    // With live rates off nothing is looked up, so there is nothing to change.
    if (store.liveRates) await store.useOwnRate(_code);
    if (store.ownRate(_code) == null && mounted) {
      await typeRate(context, widget.currency);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = widget.currency;
    final colors = context.colors;
    final rate = store.rateOf(c.code);
    final own = store.ownRate(c.code);
    final bank = store.bankAddress(c.code)?.host;
    final onlyOwn = !store.liveRates || store.usesOwnRate(c.code);
    final problem = _problem(store, c);
    return Scaffold(
      appBar: AppBar(title: Text(c.name)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Panel(
              color: colors.hero,
              padding: const EdgeInsets.all(20),
              gap: 4,
              children: [
                Text(
                  '${oneOf(c)} is',
                  style: TextStyle(color: colors.heroMute),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    rate == null
                        ? 'No rate yet'
                        : formatRate(rate.value, store.currency),
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.8,
                      color: colors.heroInk,
                    ),
                  ),
                ),
                if (rate != null)
                  Text(
                    _source(store, c, rate, fullDate),
                    style: TextStyle(fontSize: 13, color: colors.heroMute),
                  ),
              ],
            ),
            if (problem != null) Caution(problem),
            const SizedBox(height: 20),
            Text('Where the rate comes from', style: context.title),
            const SizedBox(height: 8),
            _panel([
              _Choice(
                'Frankfurter',
                'The usual live rate',
                selected: !onlyOwn && bank == null,
                onTap: () => once(_useUsual),
              ),
              _Choice(
                'My bank',
                bank ?? 'Paste the address of its rates',
                selected: !onlyOwn && bank != null,
                opens: true,
                onTap: () => once(_useBank),
              ),
              _Choice(
                'My own rate',
                'Nothing is looked up for ${c.name}',
                selected: onlyOwn,
                onTap: () => once(_useOwn),
              ),
            ]),
            const SizedBox(height: 20),
            Text('Your own rate', style: context.title),
            const SizedBox(height: 2),
            Text(
              'Used when there is no internet, or when live rates are off.',
              style: context.muted,
            ),
            const SizedBox(height: 8),
            _panel([
              LinkRow(
                leading: const MagIcon('edit'),
                title: own == null
                    ? 'Type a rate'
                    : formatRate(own.value, store.currency),
                subtitle: switch (own?.kind) {
                  null => 'You have none yet',
                  RateKind.moved =>
                    'From moving money on ${briefDate(own!.date)}',
                  _ => 'Typed on ${briefDate(own!.date)}',
                },
                onTap: () => typeRate(context, c),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

/// One of a few ways, of which one is in use.
class _Choice extends StatelessWidget {
  const _Choice(
    this.title,
    this.subtitle, {
    required this.selected,
    required this.onTap,
    this.opens = false,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final bool opens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Semantics(
      container: true,
      checked: selected,
      inMutuallyExclusiveGroup: true,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Row(
            spacing: 14,
            children: [
              Container(
                width: 20,
                height: 20,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    width: 2,
                    color: selected ? c.link : c.mute,
                  ),
                ),
                child: selected
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: c.link,
                        ),
                      )
                    : null,
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(subtitle, style: context.muted),
                  ],
                ),
              ),
              if (opens) MagIcon('right', color: c.mute),
            ],
          ),
        ),
      ),
    );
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
    text: _addressOf(_filledFrom ?? widget.currency)?.toString(),
  );

  /// Another currency with an address, when this one has none. A bank often
  /// has all its rates in one place.
  late final Currency? _filledFrom = _addressOf(widget.currency) != null
      ? null
      : context.readStore.otherCurrencies
            .where((c) => _addressOf(c) != null)
            .firstOrNull;
  RateUnit _unit = RateUnit.one;
  bool _looking = false;
  String? _error;
  Uri? _from;
  List<FoundRate> _found = const [];
  FoundRate? _picked;

  Uri? _addressOf(Currency c) => context.readStore.bankAddress(c.code);

  /// A rate to compare with what the bank gives.
  double? get _usual {
    final store = context.readStore;
    final code = widget.currency.code;
    return (store.ownRate(code) ?? store.liveRate(code))?.value;
  }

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
    final usual = _usual;
    bool isLikely(FoundRate f) {
      if (usual == null) return true;
      bool near(RateUnit unit, int times) {
        final value = unit.convert(f.value);
        return value > usual / times && value < usual * times;
      }

      return near(RateUnit.one, 5) ||
          RateUnit.values.any((unit) => near(unit, 2));
    }

    final likely = [...?found?.where(isLikely)];
    setState(() {
      _looking = false;
      _error = error;
      _from = address;
      _found = likely.isEmpty ? found ?? const [] : likely;
    });
  }

  void _pick(FoundRate rate) {
    final usual = _usual;
    setState(() {
      _picked = rate;
      _unit = usual == null
          ? RateUnit.one
          : RateUnit.closest(rate.value, usual);
    });
  }

  /// What the bank's number can be for.
  String _amountOf(RateUnit unit) => unit == RateUnit.inverse
      ? oneOf(context.readStore.currency)
      : formatMoney(unit.amount * unitScale, widget.currency);

  Future<void> _pickUnit() async {
    final picked = await showPanel<RateUnit>(
      context,
      title: 'The bank’s number is for',
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final unit in RateUnit.values)
            LinkRow(
              leading: MagIcon(
                'check',
                color: unit == _unit ? context.colors.link : Colors.transparent,
              ),
              title: _amountOf(unit),
              subtitle: unit == RateUnit.inverse ? 'The other way round' : null,
              onTap: () => Navigator.pop(context, unit),
            ),
        ],
      ),
    );
    if (picked != null && mounted) setState(() => _unit = picked);
  }

  Future<void> _use(FoundRate rate) async {
    final store = context.readStore;
    final navigator = Navigator.of(context);
    final value = _unit.convert(rate.value);
    final usual = _usual;
    if (usual != null && isFarOff(value, usual)) {
      final one = oneOf(widget.currency);
      final yes = await confirm(
        context,
        title: 'Is $one really ${formatRate(value, store.currency)}?',
        text:
            'The rate you had is ${formatRate(usual, store.currency)}, which '
            'is far from this. You may have picked another number.',
        action: 'Use this rate',
      );
      if (!yes) return;
    }
    await store.useBank(widget.currency.code, _from!, rate, _unit);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = widget.currency;
    final address = parseBankAddress(_address.text);
    final usual = _usual;
    final picked = _picked;
    final value = picked == null ? null : _unit.convert(picked.value);
    final filled = _filledFrom;
    final agreed = address != null && store.hasAgreedTo(address);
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
            if (filled != null && address == _addressOf(filled))
              Caution(
                'Filled in from ${filled.name}, as one address often has all '
                'the rates.',
              ),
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
              child: Text(
                _looking
                    ? 'Looking…'
                    : agreed
                    ? 'Look up rates'
                    : 'Agree and look up rates',
              ),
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
                          plainRate(f.value),
                          style: context.amount,
                        ),
                        onTap: () => _pick(f),
                      ),
                    ),
                ],
              ),
              Caution(
                'Buying is usually what the bank gives you for ${oneOf(c)}, '
                'and selling is what you pay for it. '
                '${usual == null ? 'There is no other rate to compare with, so check the number on your bank’s page.' : 'The rate you had is ${formatRate(usual, store.currency)}.'}',
              ),
              const SizedBox(height: 8),
              FieldBox(
                label: 'The bank’s number is for',
                text: _amountOf(_unit),
                onTap: () => once(_pickUnit),
              ),
              if (value != null)
                Caution('${oneOf(c)} is ${formatRate(value, store.currency)}.'),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: picked == null
                    ? null
                    : () => once(() => _use(picked)),
                child: const Text('Use this rate'),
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
