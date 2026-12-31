import 'dart:math';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/entry_filter.dart';
import '../domain/home_cards.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'accounts_screen.dart';
import 'analytics_screen.dart' show OpenTransactions;
import 'arrange_home_screen.dart';
import 'approval.dart';
import 'balance_check_screen.dart';
import 'budget_card.dart';
import 'budget_screen.dart';
import 'entry_screen.dart';
import 'entry_view.dart';
import 'icons.dart';
import 'matured.dart';
import 'interest_screen.dart';
import 'recurring_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, required this.openTransactions});

  final OpenTransactions openTransactions;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final now = clock.now();
    final month = Period.monthOf(now);
    final thisMonth = store.entries
        .where((e) => month.contains(e.when))
        .toList();
    final year = month.withMode(PeriodMode.year);
    final budget = store.budgetStatus(now);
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
        ..._waiting(context),
        for (final (:card, :shown) in store.homeCards)
          if (shown)
            for (final widget in switch (card) {
              HomeCard.budget => [
                if (budget != null)
                  BudgetCard(
                    budget,
                    now,
                    onOpen: () => _open(context, const BudgetScreen()),
                  )
                else
                  _SpendingCard(
                    thisMonth,
                    now,
                    onBudget: () => _open(context, const BudgetScreen()),
                  ),
              ],
              HomeCard.month => [_MonthCard(Totals.of(thisMonth))],
              HomeCard.year => [
                _TotalsCard(
                  '${now.year}',
                  Totals.of(store.entries.where((e) => year.contains(e.when))),
                ),
              ],
              HomeCard.allTime => [
                _TotalsCard('All time', Totals.of(store.entries)),
              ],
              HomeCard.accounts => [
                _AccountsCard(
                  store,
                  onOpen: () => _open(context, const AccountsScreen()),
                ),
              ],
              HomeCard.upcoming => _upcoming(context, now),
              HomeCard.categories => _categories(context, thisMonth),
              HomeCard.recent => _recent(context),
            }) ...[widget, const SizedBox(height: 12)],
        Center(
          child: TextButton.icon(
            onPressed: () => _open(context, const ArrangeHomeScreen()),
            icon: MagIcon('grip', size: 20, color: context.colors.link),
            label: const Text('Arrange Home'),
          ),
        ),
      ],
    );
  }

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute<void>(builder: (_) => screen));

  /// Records that wait for a yes, deposits that are over, and the yearly check
  /// of the balances.
  List<Widget> _waiting(BuildContext context) {
    final store = context.store;
    final year = store.yearToCheck;
    final matured = store.maturedDeposits;
    if (store.pending.isEmpty && matured.isEmpty && year == null) {
      return const [];
    }
    final now = clock.now();
    return [
      Panel(
        gap: 0,
        padding: const EdgeInsets.fromLTRB(16, 16, 4, 8),
        children: [
          Text('Waiting for approval', style: context.title),
          for (final e in store.pending)
            EntryTile(
              e,
              date: e.isInterest
                  ? recentDate(e.when, now)
                  : shortDate(e.when, now),
              onTap: () => e.isInterest
                  ? openInterest(context, e)
                  : openEntryScreen(context, entry: e),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconTap(
                    'check',
                    'Approve',
                    () => approveEntry(context, e),
                    color: context.colors.income,
                  ),
                  IconTap('close', 'Skip', () => skipEntry(context, e)),
                ],
              ),
            ),
          for (final a in matured) MaturedRow(a),
          if (year != null) BalanceCheckRow(year),
        ],
      ),
      const SizedBox(height: 12),
    ];
  }

  /// What repeats in the next seven days.
  List<Widget> _upcoming(BuildContext context, DateTime now) {
    final store = context.store;
    final today = DateTime(now.year, now.month, now.day);
    final until = DateTime(now.year, now.month, now.day + 7);
    final coming = [
      for (final r in store.recurring)
        if (!store.hasStopped(r) &&
            (!store.isSeparate(r.accountId) ||
                r.toAccountId != null && !store.isSeparate(r.toAccountId)))
          for (final date in r.dates(after: today, until: until)) (date, r),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    if (coming.isEmpty) return const [];
    return [
      Panel(
        gap: 0,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        children: [
          Text('Next 7 days', style: context.title),
          for (final (date, r) in coming)
            LinkRow(
              leading: RecurringBadge(r),
              title: store.nameOf(r),
              subtitle: shortDate(date, now),
              amount: Text(
                recurringAmount(context, r),
                style: context.amount.copyWith(
                  color: colorOfType(context, r.type),
                ),
              ),
              onTap: () => _open(context, const RecurringScreen()),
            ),
        ],
      ),
    ];
  }

  List<Widget> _categories(BuildContext context, List<Entry> thisMonth) {
    final store = context.store;
    final sums = totalsByCategory(
      thisMonth,
      EntryType.expense,
    ).take(5).toList();
    if (sums.isEmpty) return const [];
    return [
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
      Panel(
        gap: 0,
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        children: [
          _between(
            Text('Recent transactions', style: context.title),
            TextButton(
              onPressed: () => openTransactions(),
              // Ends in line with the amounts below it.
              style: TextButton.styleFrom(
                padding: const EdgeInsets.only(left: 12),
              ),
              child: const Text('See all'),
            ),
          ),
          for (final e in entries.take(5))
            EntryTile(e, onTap: () => openEntryView(context, e)),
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

/// A quiet green for money saved and a quiet red for money lost.
Color netColor(Palette p, int net) => net == 0
    ? p.ink
    : Color.lerp(net > 0 ? p.income : p.expense, p.mute, 0.35)!;

/// What the difference between income and expenses is called.
String netWord(int net) => net < 0 ? 'lost' : 'saved';

/// The card that stands out: what was spent this month, with a bar for each
/// day.
class _SpendingCard extends StatelessWidget {
  const _SpendingCard(this.thisMonth, this.now, {required this.onBudget});

  final List<Entry> thisMonth;
  final DateTime now;
  final VoidCallback onBudget;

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
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '$month spending',
              style: context.title.copyWith(color: c.heroInk),
            ),
            TextButton(
              onPressed: onBudget,
              // In line with what is around it, also when large text puts it
              // on a line of its own.
              style: TextButton.styleFrom(
                foregroundColor: c.heroInk,
                padding: EdgeInsets.zero,
              ),
              child: const Text('Set a budget'),
            ),
          ],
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
            '${netWord(totals.net)}',
            style: context.amount.copyWith(color: netColor(c, totals.net)),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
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
            '${netWord(totals.net)}',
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
  const _AccountsCard(this.store, {required this.onOpen});

  final AppStore store;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final accounts = store.ordinaryAccounts;
    final total = accounts.fold(0, (sum, a) => sum + store.balanceOf(a.id));
    final c = context.colors;
    return Panel(
      // The row at the bottom reaches the edges of the card.
      padding: const EdgeInsets.only(top: 16),
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              _between(
                Text('Accounts', style: context.title),
                // With one account, this would only say the same amount twice.
                accounts.length > 1
                    ? BalanceText(total, style: context.amount)
                    : const SizedBox(),
              ),
              for (final a in accounts)
                Row(
                  spacing: 12,
                  children: [
                    IconBadge(a.icon, c.link),
                    Expanded(
                      child: _between(
                        Text(a.name, overflow: TextOverflow.ellipsis),
                        BalanceText(store.balanceOf(a.id)),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
        // Its own button, so that a screen reader doesn't read the whole card.
        Semantics(
          container: true,
          button: true,
          child: InkWell(
            onTap: onOpen,
            child: Container(
              constraints: const BoxConstraints(minHeight: 48),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.line)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      'Open accounts',
                      style: TextStyle(
                        color: c.link,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  MagIcon('right', size: 20, color: c.link),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A balance, in red when it is below zero.
class BalanceText extends StatelessWidget {
  const BalanceText(this.balance, {super.key, this.style, this.currency});

  final int balance;
  final TextStyle? style;

  /// The one of the app when this is null.
  final Currency? currency;

  @override
  Widget build(BuildContext context) => Text(
    formatMoney(balance, currency ?? context.store.currency),
    style: (style ?? context.amount.copyWith(fontWeight: FontWeight.w500))
        .copyWith(color: balance < 0 ? context.colors.expense : null),
  );
}
