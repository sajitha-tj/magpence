import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../data/store.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'file_widgets.dart';
import 'home_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// What Home asks in January, about the year before.
String balanceCheckTitle(int year) => 'Wrap up $year';

/// Ends the check of [year] without adding anything.
Future<void> _skip(BuildContext context, int year) async {
  final store = context.readStore;
  final messenger = ScaffoldMessenger.of(context);
  await store.finishCheck(year);
  say(messenger, 'Skipped for this year', onUndo: store.reopenCheck);
}

/// The question on Home, next to the records that wait for approval.
class BalanceCheckRow extends StatelessWidget {
  const BalanceCheckRow(this.year, {super.key});

  final int year;

  @override
  Widget build(BuildContext context) {
    void open() {
      ScaffoldMessenger.of(context).hideCurrentSnackBar();
      Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => BalanceCheckScreen(year)),
      );
    }

    return LinkRow(
      leading: IconBadge('bank', context.colors.link),
      title: balanceCheckTitle(year),
      subtitle: 'Check your balances and add what’s missing',
      onTap: open,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTap('right', 'Check balances', open, color: context.colors.link),
          IconTap('close', 'Skip this year', () => _skip(context, year)),
        ],
      ),
    );
  }
}

/// Compares the balances with the real ones, and adds a record at the end of
/// [year] for each that is off.
class BalanceCheckScreen extends StatefulWidget {
  const BalanceCheckScreen(this.year, {super.key});

  final int year;

  @override
  State<BalanceCheckScreen> createState() => _BalanceCheckScreenState();
}

class _BalanceCheckScreenState extends State<BalanceCheckScreen>
    with OneAtATime<BalanceCheckScreen> {
  /// What is typed for each account.
  final _typed = <String, String>{};

  String _textOf(AccountRow a) => (_typed[a.id] ?? '').trim();

  Future<void> _continue() async {
    final store = context.readStore;
    final really = {
      for (final a in store.activeAccounts)
        if (_textOf(a).isNotEmpty)
          a.id: ?parseAmount(_textOf(a), store.currencyOf(a.id)),
    };
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final found = store.recordsForCheck(widget.year, really);
    if (found.isNotEmpty) {
      final yes = await showPanel<bool>(
        context,
        title: 'Add ${counted(found.length, 'record', 'records')}?',
        builder: (_) => _Summary(found),
      );
      if (yes != true) return;
    }
    await store.finishCheck(widget.year, found);
    navigator.pop();
    say(
      messenger,
      found.isEmpty
          ? 'Your balances match'
          : '${counted(found.length, 'record', 'records')} added',
    );
  }

  Future<void> _skipYear() async {
    final navigator = Navigator.of(context);
    await _skip(context, widget.year);
    navigator.pop();
  }

  Widget _group(List<AccountRow> accounts) => Panel(
    gap: 0,
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    children: [
      for (final (i, a) in accounts.indexed) ...[
        if (i > 0) const Divider(),
        _AccountCheck(
          a,
          _textOf(a),
          key: ValueKey(a.id),
          onChanged: (t) => setState(() => _typed[a.id] = t),
        ),
      ],
    ],
  );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final ordinary = store.ordinaryAccounts;
    final separate = store.separateAccounts;
    final waiting = store.pending.where((e) => !store.isToCome(e)).length;
    final typed = store.activeAccounts.where((a) => _textOf(a).isNotEmpty);
    final ready =
        typed.isNotEmpty &&
        typed.every(
          (a) => parseAmount(_textOf(a), store.currencyOf(a.id)) != null,
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Check balances')),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                children: [
                  Text(
                    'Type what each account really has now. Leave one empty to '
                    'skip it.',
                    style: context.muted,
                  ),
                  const SizedBox(height: 12),
                  if (waiting > 0) ...[
                    Caution(
                      '${counted(waiting, 'record is', 'records are')} waiting '
                      'for approval on Home. Approve or skip '
                      '${waiting == 1 ? 'it' : 'them'} first, or these '
                      'balances change later.',
                    ),
                    const SizedBox(height: 8),
                  ],
                  if (ordinary.isNotEmpty) ...[
                    _group(ordinary),
                    const SizedBox(height: 20),
                  ],
                  if (separate.isNotEmpty) ...[
                    Text('Kept separate', style: context.title),
                    Text(
                      'What you add here doesn’t count in your totals.',
                      style: context.muted,
                    ),
                    const SizedBox(height: 8),
                    _group(separate),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 4,
                children: [
                  FilledButton(
                    onPressed: ready ? () => once(_continue) : null,
                    child: const Text('Continue'),
                  ),
                  TextButton(
                    onPressed: () => once(_skipYear),
                    child: const Text('Don’t ask this year'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One account, with a field for its real balance.
class _AccountCheck extends StatelessWidget {
  const _AccountCheck(
    this.account,
    this.text, {
    super.key,
    required this.onChanged,
  });

  final AccountRow account;
  final String text;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = context.colors;
    final balance = store.balanceNow(account.id);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 6,
        children: [
          Row(
            spacing: 12,
            children: [
              IconBadge(account.icon, c.link),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: BalanceText(
                        balance,
                        style: context.muted,
                        currency: store.currencyOf(account.id),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 136,
                child: Semantics(
                  label: 'Real balance of ${account.name}',
                  child: TextField(
                    onChanged: onChanged,
                    textAlign: TextAlign.end,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    style: context.amount.copyWith(fontWeight: FontWeight.w500),
                    decoration: const InputDecoration(hintText: 'Skip'),
                  ),
                ),
              ),
            ],
          ),
          if (text.isNotEmpty) _difference(context, store, balance),
        ],
      ),
    );
  }

  Widget _difference(BuildContext context, AppStore store, int balance) {
    final c = context.colors;
    final currency = store.currencyOf(account.id);
    final real = parseAmount(text, currency);
    if (real == null) {
      return Text(
        'Enter a number, like 1250.50',
        textAlign: TextAlign.end,
        style: context.muted.copyWith(color: c.expense),
      );
    }
    final amount = store.unrecorded(account.id, real);
    // With its symbol when that is another one than usual.
    final number = currency.code == store.currency.code
        ? formatNumber(amount.abs(), currency)
        : formatMoney(amount.abs(), currency);
    // More than 5% of the balance.
    final large = amount.abs() * 20 > balance.abs();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          amount == 0
              ? 'Matches'
              : amount > 0
              ? '$number not recorded'
              : '$number too much in Magpence',
          textAlign: TextAlign.end,
          style: context.muted.copyWith(
            fontWeight: FontWeight.w500,
            color: amount == 0
                ? null
                : amount > 0
                ? c.income
                : c.expense,
          ),
        ),
        if (amount != 0 && large)
          Text(
            'That is a lot. Look for a missed record first.',
            textAlign: TextAlign.end,
            style: context.muted,
          ),
      ],
    );
  }
}

/// The records that the check adds, before they are saved.
class _Summary extends StatelessWidget {
  const _Summary(this.found);

  final List<Entry> found;

  @override
  Widget build(BuildContext context) {
    final now = clock.now();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Flexible(
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final e in found)
                  EntryTile(e, date: shortDate(e.when, now)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        FilledButton(
          onPressed: () {
            // A second press must not close the screen behind this.
            if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context, true);
          },
          child: Text(found.length == 1 ? 'Add record' : 'Add records'),
        ),
      ],
    );
  }
}
