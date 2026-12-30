import 'dart:math';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/all_time.dart';
import '../domain/analytics.dart';
import '../domain/entry.dart';
import '../domain/entry_filter.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'budget_screen.dart';
import 'charts.dart';
import 'entry_screen.dart';
import 'entry_view.dart';
import 'export_screen.dart';
import 'home_screen.dart';
import 'icons.dart';
import 'period_bar.dart';
import 'pickers.dart';
import 'records_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Opens the Transactions screen, on this month unless told otherwise.
typedef OpenTransactions = void Function([EntryFilter filter, Period? period]);

/// Where the money went in a month or a year and how that compares, or how it
/// all adds up since the first record.
class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key, required this.openTransactions});

  final OpenTransactions openTransactions;

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  Period _period = Period.monthOf(clock.now());

  void _show(Period period) => setState(() => _period = period);

  void _setMode(PeriodMode mode) {
    final now = clock.now();
    var next = _period.withMode(mode);
    // This year has months that are still to come.
    if (mode == PeriodMode.month &&
        DateTime(next.year, next.month).isAfter(now)) {
      next = Period.monthOf(now);
    }
    _show(next);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final now = clock.now();
    final a = Analysis(_period, now: now, entries: store.entries);
    final isMonth = _period.mode == PeriodMode.month;
    final isAll = _period.mode == PeriodMode.all;
    // A new period starts with nothing picked.
    final key = ValueKey((_period.mode, _period.label));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
      children: [
        Text('Analytics', style: context.heading),
        const SizedBox(height: 12),
        if (store.entries.isEmpty)
          const _Empty()
        else ...[
          Segmented(
            options: const {
              PeriodMode.month: 'Month',
              PeriodMode.year: 'Year',
              PeriodMode.all: 'All',
            },
            selected: _period.mode,
            onPick: _setMode,
          ),
          const SizedBox(height: 4),
          if (isAll) const SinceLine() else PeriodBar(_period, _show),
          const SizedBox(height: 4),
          if (a.isEmpty && !isAll)
            Panel(
              children: [
                _Heading(
                  'Nothing recorded in ${a.name}',
                  'Use the arrows to look at another '
                      '${isMonth ? 'month' : 'year'}.',
                ),
              ],
            )
          else
            for (final card in [
              _SavedCard(a),
              if (isAll) ..._accounts(context, now),
              _CategoriesCard(
                a,
                onOpen: (id) => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => CategoryAnalyticsScreen(
                      id,
                      _period,
                      openTransactions: widget.openTransactions,
                    ),
                  ),
                ),
              ),
              if (isMonth) ...[
                ?_budget(context, a),
                if (a.totals.expense > 0) _DaysCard(a, key: key),
              ],
              if (isAll) ...[
                if (a.totals.expense > 0) _UsualMonthsCard(now),
                ?_highlights(context, now),
              ] else ...[
                _MonthsCard(a, key: ValueKey(_period.year)),
                if (!isMonth) ?_trend(context, a),
                ?_tags(context, a),
              ],
            ]) ...[card, const SizedBox(height: 12)],
        ],
      ],
    );
  }

  Widget? _budget(BuildContext context, Analysis a) {
    final store = context.store;
    final status = store.budgetStatus(DateTime(_period.year, _period.month));
    if (status == null) {
      // A month that is over can't get a budget any more.
      if (!_period.contains(a.now)) return null;
      return Panel(
        children: [
          _Heading(
            'Against your budget',
            'You don’t have a budget for ${a.name}.',
          ),
          FilledButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute<void>(builder: (_) => const BudgetScreen()),
            ),
            child: const Text('Set a budget'),
          ),
        ],
      );
    }
    String number(int amount) => formatNumber(amount, store.currency);
    return Panel(
      children: [
        _Heading(
          'Against your budget',
          status.exceeded
              ? 'Exceeded by ${number(-status.left)}'
              : '${number(status.spent)} of ${number(status.budget.limit)} '
                    'spent',
          color: status.exceeded ? context.colors.expense : null,
        ),
        BudgetLine(
          status,
          until: _period.contains(a.now) ? a.now.day : status.days,
        ),
      ],
    );
  }

  /// What is in each account, and how the total got there.
  List<Widget> _accounts(BuildContext context, DateTime now) {
    final store = context.store;
    final accounts = store.ordinaryAccounts;
    final have = accounts.fold(0, (sum, a) => sum + store.balanceOf(a.id));
    final money = MoneyOverTime(store.entries, have: have, now: now);
    final change = money.change;
    return [
      Panel(
        children: [
          _Line(
            Text('What you have', style: context.title),
            BalanceText(have, style: context.amount),
          ),
          for (final a in accounts)
            Row(
              spacing: 12,
              children: [
                IconBadge(a.icon, context.colors.link),
                Expanded(
                  child: _Line(
                    Text(a.name, overflow: TextOverflow.ellipsis),
                    BalanceText(store.balanceOf(a.id)),
                  ),
                ),
              ],
            ),
        ],
      ),
      Panel(
        children: [
          _Heading(
            'Your money over time',
            change == 0
                ? 'The same as when you started'
                : '${_change(change, (n) => formatNumber(n, store.currency))} '
                      'than when you started',
          ),
          MoneyLine(money),
        ],
      ),
    ];
  }

  Widget? _highlights(BuildContext context, DateTime now) {
    final store = context.store;
    final h = Highlights.of(store.entries, now);
    if (h == null) return null;
    return Panel(
      children: [
        Text('Highlights', style: context.title),
        for (final (name, detail, amount) in [
          if (h.expensive case (final month, final amount))
            ('Most expensive month', month, amount),
          if (h.best case (final month, final amount))
            ('Best month for saving', month, amount),
          (
            'Spent in a usual month',
            'The average of ${h.months} months',
            h.usual,
          ),
        ])
          _Line(
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name),
                Text(detail, style: context.muted),
              ],
            ),
            Text(formatNumber(amount, store.currency), style: context.amount),
          ),
      ],
    );
  }

  /// The spending of each month of a year, as a line.
  Widget? _trend(BuildContext context, Analysis a) {
    final store = context.store;
    if (a.totals.expense == 0) return null;
    final trend = Trend(_period, null, now: a.now, entries: store.entries);
    // A line needs two months. A year that is over won't get them any more.
    if (trend.count < 2 && !_period.contains(a.now)) return null;
    return Panel(
      children: [
        _Heading(
          'Spending in ${a.name}',
          trend.count < 2
              ? 'A line of your spending appears here once you have records in '
                    'two months.'
              : 'The dashed line is your average, '
                    '${formatNumber(roundAverage(trend.average), store.currency)} '
                    'a month',
        ),
        if (trend.count > 1) TrendLine(trend),
      ],
    );
  }

  Widget? _tags(BuildContext context, Analysis a) {
    final store = context.store;
    final sums = spendingByTag(a.entries).take(5).toList();
    if (sums.isEmpty) return null;
    return Panel(
      gap: 0,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      children: [
        Text('Top tags', style: context.title),
        const SizedBox(height: 4),
        for (final MapEntry(key: id, value: amount) in sums)
          _Tappable(
            onTap: () => _openRecords(
              context,
              '#${store.tag(id)?.name ?? ''} in ${a.name}',
              (e) =>
                  e.type == EntryType.expense &&
                  a.period.contains(e.when) &&
                  e.tagIds.contains(id),
            ),
            child: _Line(
              Text(
                '#${store.tag(id)?.name ?? ''}',
                overflow: TextOverflow.ellipsis,
              ),
              _Signed(EntryType.expense, amount),
            ),
          ),
      ],
    );
  }
}

void _openRecords(
  BuildContext context,
  String title,
  bool Function(Entry) test,
) => Navigator.push(
  context,
  MaterialPageRoute<void>(builder: (_) => RecordsScreen(title, test)),
);

/// A card's title with a quiet line below it.
/// Said before there is a record, with the two ways to get one.
class _Empty extends StatefulWidget {
  const _Empty();

  @override
  State<_Empty> createState() => _EmptyState();
}

class _EmptyState extends State<_Empty> with OneAtATime<_Empty> {
  @override
  Widget build(BuildContext context) => Padding(
    // About the middle of the screen, or right below the title on a low one.
    padding: EdgeInsets.only(
      top: max(0, MediaQuery.sizeOf(context).height * 0.3 - 170),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: MagIcon(
            'box',
            size: 150,
            weight: 0.5,
            color: context.colors.link,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Nothing to show yet',
          textAlign: TextAlign.center,
          style: context.title,
        ),
        const SizedBox(height: 4),
        Text(
          'Your charts appear here after your first expense or income.',
          textAlign: TextAlign.center,
          style: context.muted,
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => openEntryScreen(context),
          child: const Text('Add a transaction'),
        ),
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: () => once(() => importRecords(context)),
          child: const Text('Import a file'),
        ),
      ],
    ),
  );
}

class _Heading extends StatelessWidget {
  const _Heading(this.title, this.text, {this.color});

  final String title;
  final String? text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 2,
    children: [
      Text(title, style: context.title),
      if (text != null)
        Text(text!, style: context.muted.copyWith(color: color)),
    ],
  );
}

/// A name on the left and an amount on the right.
class _Line extends StatelessWidget {
  const _Line(this.start, this.end);

  final Widget start;
  final Widget end;

  @override
  Widget build(BuildContext context) => Row(
    spacing: 12,
    children: [
      Expanded(child: start),
      FitAmount(end),
    ],
  );
}

class _Signed extends StatelessWidget {
  const _Signed(this.type, this.amount);

  final EntryType type;
  final int amount;

  @override
  Widget build(BuildContext context) => Text(
    signedAmount(context, type, amount),
    style: context.amount.copyWith(color: colorOfType(context, type)),
  );
}

class _Tappable extends StatelessWidget {
  const _Tappable({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: onTap,
    child: ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Align(
        heightFactor: 1,
        alignment: Alignment.centerLeft,
        child: child,
      ),
    ),
  );
}

/// What was picked in a chart, on a panel of its own below it.
class _Picked extends StatelessWidget {
  const _Picked({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: context.colors.bar,
    borderRadius: BorderRadius.circular(14),
    child: InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: child,
      ),
    ),
  );
}

/// The strong card when more was spent than earned, the same in every theme.
const overspentCard = Color(0xFFC8102E);
const overspentInk = Color(0xFFFFFFFF);
const overspentMute = Color(0xFFFFE0E3);

/// What was saved or overspent, with the income and expenses behind it.
class _SavedCard extends StatelessWidget {
  const _SavedCard(this.a);

  final Analysis a;

  String? _comparison(BuildContext context) {
    if (!a.canCompare) return null;
    final currency = context.store.currency;
    final now = a.totals.net;
    final before = a.totalsBefore.net;
    String money(int amount) => formatMoney(amount.abs(), currency);
    if (now >= 0 != before >= 0) {
      return '${before < 0 ? 'You overspent' : 'You saved'} '
          '${money(before)} ${a.timeBefore}';
    }
    final change = now.abs() - before.abs();
    return change == 0
        ? 'The same as ${a.timeBefore}'
        : '${money(change)} ${change > 0 ? 'more' : 'less'} than '
              '${a.timeBefore}';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final net = a.totals.net;
    final isAll = a.period.mode == PeriodMode.all;
    final (color, ink, mute) = a.isOverspentForSure
        ? (overspentCard, overspentInk, overspentMute)
        : (c.hero, c.heroInk, c.heroMute);
    final quiet = TextStyle(fontSize: 14, color: mute);
    final comparison = _comparison(context);
    Widget side(String label, EntryType type, int amount) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: quiet.copyWith(fontSize: 13)),
          FitAmount(
            Text(
              amount == 0 ? '0' : signedAmount(context, type, amount),
              style: context.amount.copyWith(fontSize: 18, color: ink),
            ),
          ),
        ],
      ),
    );
    return Panel(
      color: color,
      padding: const EdgeInsets.all(20),
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${net < 0 ? 'Overspent' : 'Saved'} in ${isAll ? 'all' : a.name}',
              style: quiet.copyWith(fontSize: 15),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatMoney(net.abs(), context.store.currency),
                style: TextStyle(
                  fontSize: 38,
                  height: 1.2,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -1.1,
                  color: ink,
                ),
              ),
            ),
            if (comparison != null) Text(comparison, style: quiet),
          ],
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 12,
          children: [
            side(
              isAll ? 'Earned' : 'Income',
              EntryType.income,
              a.totals.income,
            ),
            side(
              isAll ? 'Spent' : 'Expenses',
              EntryType.expense,
              a.totals.expense,
            ),
          ],
        ),
      ],
    );
  }
}

/// Each category, largest first, with how it changed.
class _CategoriesCard extends StatefulWidget {
  const _CategoriesCard(this.a, {required this.onOpen});

  final Analysis a;
  final ValueChanged<String> onOpen;

  @override
  State<_CategoriesCard> createState() => _CategoriesCardState();
}

class _CategoriesCardState extends State<_CategoriesCard> {
  EntryType _type = EntryType.expense;

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final store = context.store;
    String number(int amount) => formatNumber(amount, store.currency);
    final sums = totalsByCategory(a.entries, _type);
    final before = Map.fromEntries(totalsByCategory(a.before, _type));
    return Panel(
      children: [
        _Heading('By category', sums.isEmpty ? null : a.comparedWith),
        Segmented(
          options: const {
            EntryType.expense: 'Expenses',
            EntryType.income: 'Income',
          },
          selected: _type,
          onPick: (type) => setState(() => _type = type),
        ),
        if (sums.isEmpty)
          Text(
            _type == EntryType.income
                ? 'No income recorded ${a.inPeriod}.'
                : 'No expenses recorded ${a.inPeriod}.',
            style: context.muted,
          )
        else
          Column(
            children: [
              for (final MapEntry(key: id, value: amount) in sums)
                InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => widget.onOpen(id),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      spacing: 12,
                      children: [
                        CategoryBadge(id),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 5,
                            children: [
                              _Line(
                                Text(
                                  store.category(id)?.name ?? '',
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(number(amount), style: context.amount),
                              ),
                              ShareBar(
                                fraction: amount / sums.first.value,
                                color: context.colors.link,
                              ),
                              if (a.canCompare)
                                Text(
                                  _change(amount - (before[id] ?? 0), number),
                                  style: context.muted,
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
      ],
    );
  }
}

/// `2,200 more`, `500 less` or `the same`.
String _change(int by, String Function(int) number) =>
    by == 0 ? 'the same' : '${number(by.abs())} ${by > 0 ? 'more' : 'less'}';

/// A calendar of the month, coloured by what each day cost.
class _DaysCard extends StatefulWidget {
  const _DaysCard(this.a, {super.key});

  final Analysis a;

  @override
  State<_DaysCard> createState() => _DaysCardState();
}

class _DaysCardState extends State<_DaysCard> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final month = DateTime(a.period.year, a.period.month);
    final currency = context.store.currency;
    final days = spendingByDay(a.entries, month);
    var highest = 0;
    for (final (i, amount) in days.indexed) {
      if (amount > days[highest]) highest = i;
    }
    String name(int day) => longDate(DateTime(month.year, month.month, day));
    final soFar = a.period.contains(a.now) ? a.now.day : days.length;
    final average = roundAverage(a.totals.expense ~/ soFar);
    final picked = _picked;
    return Panel(
      children: [
        _Heading(
          'Daily spending',
          '${name(highest + 1).replaceFirst(',', '')} was the highest, at '
              '${formatNumber(days[highest], currency)}',
        ),
        DayCalendar(
          days,
          month: month,
          now: a.now,
          picked: picked,
          onPick: (day) =>
              setState(() => _picked = day == _picked ? null : day),
        ),
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 6,
          children: [
            Text(
              '${formatNumber(average, currency)} a day on average',
              style: context.muted,
            ),
            const LevelLegend(),
          ],
        ),
        if (picked != null)
          _Picked(
            onTap: days[picked - 1] == 0
                ? null
                : () => _openRecords(
                    context,
                    name(picked),
                    (e) =>
                        e.type == EntryType.expense &&
                        sameDay(
                          e.when,
                          DateTime(month.year, month.month, picked),
                        ),
                  ),
            child: Row(
              spacing: 10,
              children: [
                Expanded(child: Text(name(picked))),
                if (days[picked - 1] == 0)
                  Text('Nothing spent', style: context.muted)
                else ...[
                  FitAmount(_Signed(EntryType.expense, days[picked - 1])),
                  MagIcon('right', size: 18, color: context.colors.mute),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

/// Income and expenses for each month of the year.
class _MonthsCard extends StatefulWidget {
  const _MonthsCard(this.a, {super.key});

  final Analysis a;

  @override
  State<_MonthsCard> createState() => _MonthsCardState();
}

class _MonthsCardState extends State<_MonthsCard> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final a = widget.a;
    final c = context.colors;
    final store = context.store;
    final months = totalsByMonth(store.entries, a.period.year);
    final picked = _picked;
    return Panel(
      children: [
        _Heading('Month by month in ${a.period.year}', overspentIn(months)),
        MonthBars(
          months,
          strong: a.period.mode == PeriodMode.month
              ? a.period.month - 1
              : a.period.contains(a.now)
              ? a.now.month - 1
              : null,
          picked: picked,
          onPick: (i) => setState(() => _picked = i == _picked ? null : i),
        ),
        Wrap(
          spacing: 16,
          children: [
            ColorKey(c.incomeBar, 'Income'),
            ColorKey(c.expenseBar, 'Expenses'),
          ],
        ),
        if (picked != null)
          _Picked(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 4,
              children: [
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: [
                    Text(
                      monthNames[picked],
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    Text(
                      months[picked].income + months[picked].expense == 0
                          ? 'Nothing recorded'
                          : '${months[picked].net < 0 ? 'Overspent by' : 'Saved'} '
                                '${formatNumber(months[picked].net.abs(), store.currency)}',
                      style: context.muted,
                    ),
                  ],
                ),
                if (months[picked].income + months[picked].expense > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final (type, amount) in [
                        (EntryType.income, months[picked].income),
                        (EntryType.expense, months[picked].expense),
                      ])
                        if (amount > 0)
                          FitAmount(_Signed(type, amount))
                        else
                          const SizedBox(),
                    ],
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Which months of the year usually cost the most, for all spending or one
/// category.
class _UsualMonthsCard extends StatefulWidget {
  const _UsualMonthsCard(this.now);

  final DateTime now;

  @override
  State<_UsualMonthsCard> createState() => _UsualMonthsCardState();
}

class _UsualMonthsCardState extends State<_UsualMonthsCard> {
  String? _category;
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = context.colors;
    final spent = [
      for (final sum in totalsByCategory(store.entries, EntryType.expense))
        sum.key,
    ];
    // Its last record may have been deleted.
    final category = spent.contains(_category) ? _category : null;
    final months = UsualMonths(
      store.entries,
      now: widget.now,
      categoryId: category,
    );
    final picked = _picked;
    final basis = months.basis;
    return Panel(
      children: [
        _Heading('Months that cost the most', months.summary),
        Semantics(
          button: true,
          child: Material(
            color: c.bar,
            borderRadius: BorderRadius.circular(14),
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () async {
                final id = await pickCategoryToShow(context, spent, category);
                if (mounted) setState(() => _category = id);
              },
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Row(
                  spacing: 12,
                  children: [
                    Expanded(
                      child: Text(
                        category == null
                            ? 'All categories'
                            : store.category(category)?.name ?? '',
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    RotatedBox(
                      quarterTurns: 1,
                      child: MagIcon('right', size: 18, color: c.mute),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        UsualBars(
          months,
          picked: picked,
          onPick: (i) => setState(() => _picked = i == _picked ? null : i),
        ),
        if (basis != null) Text(basis, style: context.muted),
        if (picked != null)
          _Picked(
            child: _Line(
              Text(
                monthNames[picked],
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              Text(
                months.years[picked] == 0
                    ? 'No records yet'
                    : formatNumber(
                        roundAverage(months.averages[picked]),
                        store.currency,
                      ),
                style: months.years[picked] == 0
                    ? context.muted
                    : context.amount,
              ),
            ),
          ),
      ],
    );
  }
}

/// One category: what it came to, how it moves, and its latest records.
class CategoryAnalyticsScreen extends StatefulWidget {
  const CategoryAnalyticsScreen(
    this.categoryId,
    this.period, {
    super.key,
    required this.openTransactions,
  });

  final String categoryId;
  final Period period;
  final OpenTransactions openTransactions;

  @override
  State<CategoryAnalyticsScreen> createState() =>
      _CategoryAnalyticsScreenState();
}

class _CategoryAnalyticsScreenState extends State<CategoryAnalyticsScreen> {
  late Period _period = widget.period;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final id = widget.categoryId;
    final now = clock.now();
    final category = store.category(id);
    final name = category?.name ?? '';
    final isIncome = category?.type == EntryType.income;
    final a = Analysis(_period, now: now, entries: store.entries);
    int sum(Iterable<Entry> entries) => entries
        .where((e) => e.categoryId == id)
        .fold(0, (total, e) => total + e.amount);
    final records = a.entries.where((e) => e.categoryId == id).toList();
    final amount = sum(records);
    final all = isIncome ? a.totals.income : a.totals.expense;
    final change = amount - sum(a.before);
    final trend = Trend(_period, id, now: now, entries: store.entries);
    String number(int amount) => formatNumber(amount, store.currency);
    return Scaffold(
      appBar: AppBar(
        title: Row(
          spacing: 12,
          children: [
            CategoryBadge(id, size: 36),
            Flexible(child: Text(name, overflow: TextOverflow.ellipsis)),
          ],
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            if (_period.mode == PeriodMode.all)
              const SinceLine()
            else
              PeriodBar(_period, (p) => setState(() => _period = p)),
            const SizedBox(height: 4),
            Panel(
              gap: 2,
              children: [
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    formatMoney(amount, store.currency),
                    style: context.heading.copyWith(fontSize: 32),
                  ),
                ),
                if (a.canCompare)
                  Text(
                    change == 0
                        ? 'The same as ${a.timeBefore}'
                        : '${_change(change, number)} than ${a.timeBefore}',
                    style: context.muted,
                  ),
                if (amount > 0)
                  Text(
                    '${_percent(amount, all)} of what you '
                    '${isIncome ? 'earned' : 'spent'} ${a.inPeriod}',
                    style: context.muted,
                  ),
              ],
            ),
            const SizedBox(height: 12),
            // A line needs two months.
            if (trend.count > 1) ...[
              Panel(
                children: [
                  _Heading(
                    _period.mode == PeriodMode.year
                        ? 'Month by month in ${_period.year}'
                        : 'Last 12 months',
                    'The dashed line is your average, '
                    '${number(roundAverage(trend.average))} a month',
                  ),
                  TrendLine(trend),
                ],
              ),
              const SizedBox(height: 12),
            ],
            if (records.isEmpty)
              Panel(
                children: [
                  _Heading('$name ${a.inPeriod}', 'Nothing recorded.'),
                ],
              )
            else
              Panel(
                gap: 0,
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                children: [
                  Text('$name ${a.inPeriod}', style: context.title),
                  for (final e in records.take(5))
                    EntryTile(
                      e,
                      date: shortDate(e.when, now),
                      onTap: () => openEntryView(context, e),
                    ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context);
                      widget.openTransactions(
                        EntryFilter(categoryId: id),
                        _period,
                      );
                    },
                    child: const Text('See all in Transactions'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static String _percent(int part, int all) {
    final share = part / all * 100;
    return share < 1 ? 'Less than 1%' : '${share.round()}%';
  }
}
