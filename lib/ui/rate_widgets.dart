import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/currencies.dart';
import '../domain/money.dart';
import '../domain/rate.dart';
import '../domain/rate_text.dart';
import 'file_widgets.dart';
import 'scope.dart';
import 'widgets.dart';

/// `$1`
String oneOf(Currency c) => formatMoney(unitScale, c);

/// `28 Dec`, with the year when it is another one.
String briefDate(DateTime d) {
  final [day, month, ...] = fullDate(d).split(' ');
  final year = d.year == clock.now().year ? '' : ' ${d.year}';
  return '$day ${month.substring(0, 3)}$year';
}

/// `$1 = Rs 329.15, your rate of 28 Dec`
String rateLine(AppStore store, Currency c) {
  final rate = store.rateOf(c.code);
  if (rate == null) return 'No rate for ${oneOf(c)} yet. Tap to add one.';
  final from = rate.kind == RateKind.live
      ? switch (store.bankAddress(c.code)?.host) {
          null => 'live rate',
          final host => 'from $host',
        }
      : 'your rate';
  final joined = rate.kind == RateKind.live && from != 'live rate'
      ? ', '
      : ' of ';
  return '${oneOf(c)} = ${formatRate(rate.value, store.currency)}, '
      '$from$joined${briefDate(rate.date)}';
}

/// What an account in another currency holds in the currency of the app, as
/// `≈ Rs 408,146`. Null when there is no need for it, or no rate.
String? aboutWorth(AppStore store, String accountId) {
  if (store.currencyOf(accountId).code == store.currency.code) return null;
  final worth = store.worthOf(accountId);
  return worth == null
      ? null
      : '≈ ${formatMoney(wholeUnits(worth), store.currency)}';
}

/// What the separate accounts hold and what there is with them, as
/// `≈ Rs 330,250` and `≈ Rs 378,360`. Money that has no rate follows on lines
/// of its own, in its own currency. Null without such accounts.
(String, String)? separateTotal(AppStore store) {
  final accounts = store.activeAccounts.where((a) => a.separate).toList();
  if (accounts.isEmpty) return null;
  var worth = 0;
  var about = false;
  var known = false;
  final unknown = <String, int>{};
  for (final a in accounts) {
    final c = store.currencyOf(a.id);
    final value = store.worthOf(a.id);
    if (value == null) {
      unknown[c.code] = (unknown[c.code] ?? 0) + store.balanceOf(a.id);
      continue;
    }
    known = true;
    worth += value;
    about = about || c.code != store.currency.code;
  }
  final ordinary = store.ordinaryAccounts.fold(
    0,
    (sum, a) => sum + store.balanceOf(a.id),
  );
  String money(int amount) => about
      ? '≈ ${formatMoney(wholeUnits(amount), store.currency)}'
      : formatMoney(amount, store.currency);
  final others = [
    for (final MapEntry(:key, :value) in unknown.entries)
      formatMoney(value, currencyByCode(key)),
  ];
  return (
    [if (known) money(worth), ...others].join('\n+ '),
    [money(ordinary + worth), ...others].join('\n+ '),
  );
}

/// Asks before the app uses the internet for the first time. Nothing is looked
/// up before the answer is yes.
Future<bool> askForLiveRates(BuildContext context) async {
  final store = context.readStore;
  // The banks that the person agreed to before are looked up again as well.
  final banks = {
    for (final c in store.otherCurrencies)
      if (!store.usesOwnRate(c.code) && store.hasAgreed(c.code))
        ?store.bankAddress(c.code)?.host,
  };
  final yes = await askToContact(
    context,
    title: 'Use the internet for rates?',
    texts: [
      'Magpence will look up exchange rates at '
          '${[rateSite, ...banks].join(' and ')}, at most once a day, '
          'when you have or add an account in another currency.',
      'It sends only the currency names, such as USD and LKR. Your amounts and '
          'records stay on your phone. Like any website, '
          '${banks.isEmpty ? 'Frankfurter' : 'they'} can see your internet '
          'address.',
    ],
    action: 'Turn on live rates',
  );
  if (yes) await store.setLiveRates(true);
  return yes;
}

Future<bool> askToContact(
  BuildContext context, {
  required String title,
  required List<String> texts,
  required String action,
}) async =>
    await showPanel<bool>(
      context,
      title: title,
      builder: (context) {
        // A second press must not close the screen behind the question.
        void answer(bool yes) {
          if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context, yes);
        }

        return SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final text in texts) Text(text),
              const SizedBox.shrink(),
              FilledButton(onPressed: () => answer(true), child: Text(action)),
              OutlinedButton(
                onPressed: () => answer(false),
                child: const Text('Not now'),
              ),
            ],
          ),
        );
      },
    ) ??
    false;

/// Lets the person type what one unit of [c] is worth.
Future<void> typeRate(BuildContext context, Currency c) => showPanel<void>(
  context,
  title: 'Your rate for ${oneOf(c)}',
  builder: (_) => _RateForm(c),
);

class _RateForm extends StatefulWidget {
  const _RateForm(this.currency);

  final Currency currency;

  @override
  State<_RateForm> createState() => _RateFormState();
}

class _RateFormState extends State<_RateForm> with OneAtATime {
  late final _text = TextEditingController(
    text: switch (context.readStore.ownRate(widget.currency.code)) {
      null => '',
      final rate => plainRate(rate.value),
    },
  );
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final value = parseRate(_text.text);
    setState(() => _error = value == null ? 'Enter a rate, like 329.15' : null);
    if (value == null) return;
    final navigator = Navigator.of(context);
    await context.readStore.setOwnRate(widget.currency.code, value);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _text,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText:
                '${oneOf(widget.currency)} in ${context.store.currency.code}',
            helperText:
                'It is used until you move money, which gives a newer rate.',
            helperMaxLines: 2,
            errorText: _error,
          ),
        ),
        FilledButton(onPressed: () => once(_save), child: const Text('Save')),
      ],
    ),
  );
}
