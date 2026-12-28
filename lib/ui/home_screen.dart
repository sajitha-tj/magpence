import 'dart:math';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/entry.dart';
import '../domain/entry_filter.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'entry_screen.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.openTransactions});

  final void Function([EntryFilter filter]) openTransactions;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final now = clock.now();
    final month = Period.monthOf(now);
    final thisMonth = store.entries
        .where((e) => month.contains(e.when))
        .toList();
    final year = month.withMode(PeriodMode.year);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
      children: [
        Row(
          spacing: 10,
          children: [
            const MagpieLogo(),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Magpence',
                    style: context.heading.copyWith(fontSize: 21),
                  ),
                  Text(longDate(now), style: context.muted),
                ],
              ),
            ),
            IconTap('search', 'Search transactions', () => openTransactions()),
          ],
        ),
        const SizedBox(height: 12),
        if (store.entries.isEmpty) ...[
          const EmptyNote(
            'Nothing recorded yet',
            'Tap the plus button to add your first expense or income.',
          ),
          const SizedBox(height: 12),
        ],
        _SpendingCard(thisMonth, now),
        const SizedBox(height: 12),
        _MonthCard(Totals.of(thisMonth)),
        const SizedBox(height: 12),
        _TotalsCard(
          '${now.year}',
          Totals.of(store.entries.where((e) => year.contains(e.when))),
        ),
        const SizedBox(height: 12),
        _TotalsCard('All time', Totals.of(store.entries)),
        const SizedBox(height: 12),
        _AccountsCard(store),
        ..._categories(context, thisMonth),
        ..._recent(context),
      ],
    );
  }

  List<Widget> _categories(BuildContext context, List<Entry> thisMonth) {
    final store = context.store;
    final sums = totalsByCategory(
      thisMonth,
      EntryType.expense,
    ).take(5).toList();
    if (sums.isEmpty) return const [];
    return [
      const SizedBox(height: 12),
      Panel(
        gap: 4,
        children: [
          Text('Categories this month', style: context.title),
          for (final MapEntry(key: id, value: amount) in sums)
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => openTransactions(EntryFilter(categoryId: id)),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(
                  spacing: 12,
                  children: [
                    CategoryBadge(id),
                    Expanded(
                      child: Column(
                        spacing: 6,
                        children: [
                          _between(
                            Text(
                              store.category(id)?.name ?? '',
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              formatMoney(amount, store.currency),
                              style: context.amount,
                            ),
                          ),
                          ShareBar(
                            fraction: amount / sums.first.value,
                            color: Color(store.category(id)?.color ?? 0),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    ];
  }

  List<Widget> _recent(BuildContext context) {
    final entries = context.store.entries;
    if (entries.isEmpty) return const [];
    return [
      const SizedBox(height: 12),
      Panel(
        gap: 0,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        children: [
          _between(
            Text('Recent transactions', style: context.title),
            TextButton(
              onPressed: () => openTransactions(),
              child: const Text('See all'),
            ),
          ),
          for (final e in entries.take(5))
            EntryTile(e, onTap: () => openEntryScreen(context, entry: e)),
        ],
      ),
    ];
  }
}

Widget _between(Widget start, Widget end) => Row(
  mainAxisAlignment: MainAxisAlignment.spaceBetween,
  spacing: 12,
  children: [
    Flexible(child: start),
    FitAmount(end),
  ],
);

String _netWord(int net) => net < 0 ? 'lost' : 'saved';

/// The card that stands out: what was spent this month, with a bar for each
/// day.
class _SpendingCard extends StatelessWidget {
  const _SpendingCard(this.thisMonth, this.now);

  final List<Entry> thisMonth;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = context.store.currency;
    final month = monthNames[now.month - 1];
    final days = spendingByDay(thisMonth, now);
    final highest = days.reduce(max);
    final today = days[now.day - 1];
    final small = TextStyle(fontSize: 13, color: c.heroMute);
    return Panel(
      color: c.hero,
      padding: const EdgeInsets.all(20),
      gap: 14,
      children: [
        Text(
          '$month spending',
          style: context.title.copyWith(color: c.heroInk),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(days.fold(0, (a, b) => a + b), currency),
                style: TextStyle(
                  fontSize: 42,
                  height: 1.1,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.2,
                  color: c.heroInk,
                ),
              ),
            ),
            Text(
              today == 0
                  ? 'Nothing spent today'
                  : '${formatMoney(today, currency)} of it today',
              style: TextStyle(fontSize: 15, color: c.heroMute),
            ),
          ],
        ),
        Semantics(
          container: true,
          label: highest == 0
              ? 'No spending in $month'
              : 'Spending on each day. The highest is '
                    '${formatMoney(highest, currency)} on '
                    '${days.indexOf(highest) + 1} $month.',
          child: SizedBox(
            height: 40,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 3,
              children: [
                for (final (i, amount) in days.indexed)
                  Expanded(
                    child: Container(
                      height: amount == 0 ? 5 : 8 + 32 * amount / highest,
                      decoration: BoxDecoration(
                        color: i == now.day - 1
                            ? c.gold
                            : amount == 0
                            ? c.heroInk.withValues(alpha: 0.24)
                            : c.lit,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(child: Text('1 ${month.substring(0, 3)}', style: small)),
            Flexible(
              child: Text(
                '${days.length} ${month.substring(0, 3)}',
                style: small,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// This month's result, income and expenses.
class _MonthCard extends StatelessWidget {
  const _MonthCard(this.totals);

  final Totals totals;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = context.store.currency;
    Widget side(String label, int amount, Color color) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: context.muted),
          FitAmount(
            Text(
              formatMoney(amount, currency),
              style: context.amount.copyWith(fontSize: 20, color: color),
            ),
          ),
        ],
      ),
    );
    return Panel(
      children: [
        _between(
          Text('This month', style: context.title),
          Text(
            '${formatMoney(totals.net.abs(), currency)} '
            '${_netWord(totals.net)}',
            style: context.amount,
          ),
        ),
        Row(
          children: [
            side('Income', totals.income, c.income),
            side('Expenses', totals.expense, c.expense),
          ],
        ),
        if (totals.income + totals.expense > 0)
          ExcludeSemantics(
            child: Row(
              spacing: 2,
              children: [
                for (final (amount, color) in [
                  (totals.income, c.incomeBar),
                  (totals.expense, c.expenseBar),
                ])
                  if (amount > 0)
                    Expanded(
                      flex: (amount * 1000 ~/ (totals.income + totals.expense))
                          .clamp(10, 1000),
                      child: Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: color,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TotalsCard extends StatelessWidget {
  const _TotalsCard(this.title, this.totals);

  final String title;
  final Totals totals;

  @override
  Widget build(BuildContext context) {
    final currency = context.store.currency;
    return Panel(
      gap: 6,
      children: [
        _between(
          Text(title, style: context.title),
          Text(
            '${formatMoney(totals.net.abs(), currency)} '
            '${_netWord(totals.net)}',
            style: context.amount,
          ),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              'Income ${formatMoney(totals.income, currency)}',
              style: context.muted,
            ),
            Text(
              'Expenses ${formatMoney(totals.expense, currency)}',
              style: context.muted,
            ),
          ],
        ),
      ],
    );
  }
}

class _AccountsCard extends StatelessWidget {
  const _AccountsCard(this.store);

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final accounts = store.activeAccounts;
    final total = accounts.fold(0, (sum, a) => sum + store.balanceOf(a.id));
    return Panel(
      gap: 8,
      children: [
        _between(
          Text('Accounts', style: context.title),
          Text(formatMoney(total, store.currency), style: context.amount),
        ),
        for (final a in accounts)
          _between(
            Text(a.name, overflow: TextOverflow.ellipsis),
            BalanceText(store.balanceOf(a.id)),
          ),
      ],
    );
  }
}

/// A balance, in red when it is below zero.
class BalanceText extends StatelessWidget {
  const BalanceText(this.balance, {super.key, this.style});

  final int balance;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) => Text(
    formatMoney(balance, context.store.currency),
    style: (style ?? context.amount.copyWith(fontWeight: FontWeight.w500))
        .copyWith(color: balance < 0 ? context.colors.expense : null),
  );
}
