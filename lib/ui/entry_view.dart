import 'package:material_ui/material_ui.dart';

import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'entry_screen.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Shows [shown] on a panel that slides up, with a button to edit it.
Future<void> openEntryView(BuildContext context, Entry shown) async {
  // Money moved in or out of a separate account opens as what it is.
  final entry = shown.original ?? shown;
  // A message from the last change would lie behind the panel.
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  final edit = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _EntryView(entry),
  );
  if (edit == true && context.mounted) {
    await openEntryScreen(context, entry: entry);
  }
}

class _EntryView extends StatefulWidget {
  const _EntryView(this.entry);

  final Entry entry;

  @override
  State<_EntryView> createState() => _EntryViewState();
}

class _EntryViewState extends State<_EntryView> with OneAtATime<_EntryView> {
  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final store = context.store;
    final e = widget.entry;
    final transfer = e.type == EntryType.transfer;
    final locked = store.archivedIn(e);
    final from = store.account(e.accountId);
    final to = store.account(e.toAccountId);
    final currency = store.currencyOf(e.accountId);
    final counts = transfer ? store.countsAs(e.accountId, e.toAccountId) : null;
    final sign = switch (e.type) {
      EntryType.income => '+',
      EntryType.expense => '−',
      EntryType.transfer => '',
    };

    Widget words(String text) => Text(
      text,
      textAlign: TextAlign.end,
      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
    );
    final rows = [
      (from?.icon, transfer ? 'From' : 'Account', words(from?.name ?? '')),
      if (transfer) (to?.icon, 'To', words(to?.name ?? '')),
      if (e.toAmount case final arrived?)
        (
          'coins',
          'Received',
          words(formatMoney(arrived, store.currencyOf(e.toAccountId))),
        ),
      if (counts != null)
        (
          store.category(e.categoryId)?.icon ?? 'bag',
          counts == EntryType.income ? 'Income in' : 'Spending in',
          words(
            store.category(e.categoryId ?? store.otherCategory(counts))!.name,
          ),
        ),
      if (e.note.isNotEmpty) ('note', 'Note', words(e.note)),
      if (e.tagIds.isNotEmpty)
        (
          'tag',
          'Tags',
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final id in e.tagIds)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border.all(color: c.line),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '#${store.tag(id)?.name ?? ''}',
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
            ],
          ),
        ),
    ];

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      spacing: 14,
                      children: [
                        CategoryBadge(transfer ? null : e.categoryId, size: 52),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                transfer
                                    ? '${from?.name} to ${to?.name}'
                                    : store.category(e.categoryId)?.name ?? '',
                                style: context.title.copyWith(fontSize: 18),
                              ),
                              Text(switch (e.type) {
                                EntryType.expense => 'Expense',
                                EntryType.income => 'Income',
                                EntryType.transfer => 'Transfer',
                              }, style: context.muted),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          '$sign${formatMoney(e.amount, currency)}',
                          style: TextStyle(
                            fontSize: 38,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -1,
                            color: colorOfType(context, e.type) ?? c.link,
                          ),
                        ),
                      ),
                    ),
                    Text(
                      '${longDate(e.when)} ${e.when.year}, '
                      '${TimeOfDay.fromDateTime(e.when).format(context)}',
                      style: context.muted,
                    ),
                    const SizedBox(height: 10),
                    for (final (i, (icon, label, value)) in rows.indexed)
                      Container(
                        constraints: const BoxConstraints(minHeight: 48),
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          border: i == 0
                              ? null
                              : Border(top: BorderSide(color: c.line)),
                        ),
                        child: Row(
                          spacing: 12,
                          children: [
                            MagIcon(icon ?? 'wallet', color: c.mute),
                            Text(label, style: context.muted),
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerRight,
                                child: value,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 10),
                    if (locked.isNotEmpty) ...[
                      Text(
                        '${archivedText(locked)}, so this record can’t be '
                        'changed.',
                        style: context.muted,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ],
                ),
              ),
            ),
            if (locked.isNotEmpty)
              OutlinedButton(
                onPressed: () =>
                    once(() => store.useAgain(locked.map((a) => a.id))),
                child: Text(
                  useAgainText(locked),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              )
            else
              Row(
                spacing: 10,
                children: [
                  IconButton(
                    tooltip: 'Delete transaction',
                    onPressed: () => once(() => deleteEntry(context, e)),
                    style: IconButton.styleFrom(
                      fixedSize: const Size.square(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: BorderSide(color: c.line),
                      ),
                    ),
                    icon: MagIcon('trash', color: c.expense),
                  ),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                      ),
                      onPressed: () {
                        // A second press must not close the screen behind.
                        if (ModalRoute.of(context)!.isCurrent) {
                          Navigator.pop(context, true);
                        }
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        spacing: 8,
                        children: [
                          MagIcon('edit', color: c.onMain),
                          const Text('Edit'),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
