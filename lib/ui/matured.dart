import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../data/store.dart';
import '../domain/interest.dart';
import '../domain/money.dart';
import 'approval.dart';
import 'entry_screen.dart';
import 'icons.dart';
import 'interest_screen.dart';
import 'move_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// What Home and a reminder ask when a fixed deposit is over.
String maturedTitle(AccountRow a) => '${a.name} has matured';

/// `Say what happens to the $616.53`
String maturedText(AppStore store, String id) =>
    'Say what happens to the ${_amountIn(store, id)}';

String _amountIn(AppStore store, String id) =>
    formatMoney(store.amountMatured(id), store.currencyOf(id));

/// Ends the deposit without moving anything, and says so with Undo.
Future<void> _keep(BuildContext context, String id) async {
  final store = context.readStore;
  final messenger = ScaffoldMessenger.of(context);
  await store.closeDeposit(id);
  say(
    messenger,
    'No more interest on ${store.account(id)?.name}',
    onUndo: () => store.reopenDeposit(id),
    above: roomForSave,
  );
}

/// The question on Home, next to the records that wait for approval.
class MaturedRow extends StatelessWidget {
  const MaturedRow(this.account, {super.key});

  final AccountRow account;

  @override
  Widget build(BuildContext context) {
    void open() => openMatured(context, account.id);
    return LinkRow(
      leading: IconBadge(account.icon, context.colors.link),
      title: maturedTitle(account),
      subtitle: maturedText(context.store, account.id),
      onTap: open,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconTap(
            'right',
            'Say what happens',
            open,
            color: context.colors.link,
          ),
          IconTap(
            'close',
            'It stays where it is',
            () => _keep(context, account.id),
          ),
        ],
      ),
    );
  }
}

/// The account whose panel is open.
String? _open;

/// What the person can say about a deposit that is over.
enum _Answer { again, moved, stays }

/// Asks what happened to the money of a deposit that is over. It counts as
/// answered once that is saved.
Future<void> openMatured(BuildContext context, String id) async {
  // It can be opened from its notification too.
  if (_open == id) return;
  final store = context.readStore;
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  _open = id;
  final _Answer? answer;
  try {
    // The app can have been open since the day before.
    await store.catchUp();
    if (!context.mounted || !store.hasMatured(id)) return;
    answer = await showPanel<_Answer>(
      context,
      title: maturedTitle(store.account(id)!),
      builder: (_) => _MaturedPanel(id),
    );
  } finally {
    if (_open == id) _open = null;
  }
  if (answer == null || !context.mounted || !store.hasMatured(id)) return;
  switch (answer) {
    case _Answer.again:
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => InterestScreen(id, startsAgain: true),
        ),
      );
    case _Answer.moved:
      final now = clock.now();
      final balance = store.balanceNow(id);
      await openMoveScreen(
        context,
        from: id,
        closes: id,
        start: (
          old: null,
          amount: balance > 0 ? balance : null,
          to: null,
          when: DateTime(now.year, now.month, now.day, now.hour, now.minute),
          note: '',
          tags: const [],
        ),
      );
    case _Answer.stays:
      await _keep(context, id);
  }
}

class _MaturedPanel extends StatelessWidget {
  const _MaturedPanel(this.id);

  final String id;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = context.colors;
    final term = store.savedInterest(id)?.term;
    // Just removed, or answered elsewhere.
    if (term == null) return const SizedBox.shrink();
    final records = store.waitingIn(id);
    final interest = store.pending
        .where((e) => e.isInterest && e.accountId == id)
        .toList();
    void answer(_Answer answer) {
      if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context, answer);
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            'It should hold about ${_amountIn(store, id)} now.',
            style: context.muted,
          ),
          Panel(
            color: c.bg,
            gap: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              if (records.isNotEmpty) ...[
                LinkRow(
                  leading: IconBadge('swap', c.link),
                  title: switch (records) {
                    [final e] =>
                      '${formatMoney(e.effectOn(id).abs(), store.currencyOf(id))} '
                          'still waits',
                    _ => '${records.length} records still wait',
                  },
                  subtitle:
                      'Approve ${records.length == 1 ? 'it' : 'all of them'} first, '
                      'as interest counts on ${records.length == 1 ? 'it' : 'them'}',
                  trailing: MagIcon('check', color: c.income),
                  onTap: () => approveEntries(context, records),
                ),
                const Divider(height: 1),
              ],
              if (interest.firstOrNull case final e?) ...[
                LinkRow(
                  leading: IconBadge('percent', c.link),
                  title:
                      'Interest of '
                      '${formatMoney(e.amount, store.currencyOf(id))} '
                      'still waits',
                  subtitle: 'Approve it first, or it is left behind',
                  onTap: () => openInterest(context, e),
                ),
                const Divider(height: 1),
              ],
              LinkRow(
                leading: IconBadge('repeat', c.link),
                title: 'It started again',
                subtitle: 'For another ${describeLength(lengthOf(term))}',
                onTap: () => answer(_Answer.again),
              ),
              const Divider(height: 1),
              LinkRow(
                leading: IconBadge('swap', c.link),
                title: 'I moved the money',
                subtitle: 'Choose the account it went to',
                onTap: () => answer(_Answer.moved),
              ),
              const Divider(height: 1),
              LinkRow(
                leading: IconBadge('check', c.link),
                title: 'It stays where it is',
                subtitle: 'No more interest',
                onTap: () => answer(_Answer.stays),
              ),
            ],
          ),
          TextButton(
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Ask me later'),
          ),
        ],
      ),
    );
  }
}
