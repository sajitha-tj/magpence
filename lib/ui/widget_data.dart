import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/all_time.dart';
import '../domain/analytics.dart';
import '../domain/budget.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import '../domain/recurring.dart';
import 'budget_card.dart';
import 'budget_look_screen.dart';
import 'home_screen.dart';
import 'icons.dart';
import 'theme.dart';

/// How many days the widgets are right for without the app being opened.
const widgetDays = 62;

/// Everything the widgets on the home screen show, as text for Android, which
/// only draws it. It holds today and the days to come, because what can be
/// spent per day changes at midnight, when the app may not be running.
///
/// With [sample] it shows made-up amounts, for a picture of a widget.
String widgetData(AppStore store, {bool sample = false}) {
  final now = clock.now();
  final made = sampleBudget(now);
  final (light, dark) = palettes[store.theme] ?? palettes['magpie']!;
  final charts = _Charts();
  final days = sample
      ? [
          {
            ..._day(store, now, made, Totals(95000000, made.spent)),
            ..._sampleCharts(store, now, charts),
          },
        ]
      : _days(store, now, charts);
  return jsonEncode({
    'brightness': store.brightness,
    'light': _colors(light),
    'dark': _colors(dark),
    'categories': [
      for (final c in store.quickCategories)
        {'id': c.id, 'name': c.name, 'path': iconLines(c.icon)},
    ],
    'days': days,
    'charts': charts.all,
  });
}

/// The charts of all the days. Each is there once, as most days have the same
/// ones, and a day only has its place in the list.
class _Charts {
  final List<Map<String, Object?>> all = [];
  final _places = <String, int>{};

  int add(Map<String, Object?> chart) =>
      _places.putIfAbsent(jsonEncode(chart), () {
        all.add(chart);
        return all.length - 1;
      });
}

List<Map<String, Object?>> _days(AppStore store, DateTime now, _Charts charts) {
  final today = DateTime(now.year, now.month, now.day);
  DateTime after(int days) => DateTime(now.year, now.month, now.day + days);
  final last = after(widgetDays - 1);
  // Only these can be in a month that is shown.
  final first = DateTime(now.year, now.month);
  final end = DateTime(last.year, last.month + 1);
  final entries = [
    for (final e in store.entries)
      if (!e.when.isBefore(first) && e.when.isBefore(end)) e,
  ];
  final pending = [
    for (final e in store.pending)
      if (!store.isSeparate(e.accountId)) e,
  ];
  final recurring = [
    for (final r in store.recurring)
      if (!store.isSeparate(r.accountId) && !store.hasStopped(r)) r,
  ];
  // The records that the app adds on their dates, once it is opened.
  final coming = [
    for (final r in recurring)
      for (final date in r.dates(after: r.addedUntil ?? today, until: last))
        if (date.isAfter(today)) _recordOf(r, date),
  ];
  final past = _summed(store.entries, today);
  final have = store.ordinaryAccounts.fold(
    0,
    (sum, a) => sum + store.balanceOf(a.id),
  );
  return [
    for (var i = 0; i < widgetDays; i++)
      if (after(i) case final day)
        () {
          final added = coming.where((e) => !e.when.isAfter(day));
          final sure = added.where((e) => !e.pending).toList();
          final counted = [...entries, ...sure];
          final month = Period.monthOf(day);
          final budget = _budgetOf(store, day, now);
          final all = [...past, ...sure];
          return {
            ..._day(
              store,
              day,
              budget == null
                  ? null
                  : BudgetStatus(
                      budget,
                      year: day.year,
                      month: day.month,
                      now: day,
                      entries: counted,
                      pending: [...pending, ...added.where((e) => e.pending)],
                      recurring: recurring,
                    ),
              Totals.of(counted.where((e) => month.contains(e.when))),
            ),
            'spending': charts.add(_spending(store, day, all)),
            'money': charts.add(
              _money(store, day, all, have + Totals.of(sure).net),
            ),
          };
        }(),
  ];
}

/// [entries] with those of the same month and type as one, so that years of
/// them are only gone through once and not for each day. Money over time is
/// drawn by day at first, and until then those of the same day are one.
List<Entry> _summed(List<Entry> entries, DateTime today) {
  int month(DateTime d) => d.year * 12 + d.month;
  final byDay = month(today) - month(firstDay(entries, today)) < 2;
  final sums = <(int, EntryType), (int, DateTime)>{};
  for (final e in entries) {
    final when = e.when;
    final key = (month(when) * 32 + (byDay ? when.day : 0), e.type);
    final (sum, first) = sums[key] ?? (0, when);
    // The first day stays right this way.
    sums[key] = (sum + e.amount, when.isBefore(first) ? when : first);
  }
  return [
    for (final MapEntry(key: (_, type), value: (amount, first)) in sums.entries)
      Entry(id: '', type: type, amount: amount, accountId: '', when: first),
  ];
}

/// The card of Analytics with the spending of each month of a year. Heights
/// are in thousandths of the chart, as no amount is written down while they
/// are hidden.
Map<String, Object?> _spending(
  AppStore store,
  DateTime day,
  Iterable<Entry> entries,
) {
  final t = Trend(
    Period(PeriodMode.year, day.year, day.month),
    null,
    now: day,
    entries: entries,
  );
  int height(int amount) => (amount / t.highest * 1000).round();
  final months = [for (var i = t.from; i < t.until; i++) t.amounts[i]];
  final spent = months.any((amount) => amount > 0);
  // An average, and a highest month, need two.
  final compares = spent && months.length > 1;
  final average = '${_shown(store, roundAverage(t.average))} a month';
  final title = 'Spending in ${day.year}';
  final short = !spent
      ? 'Nothing spent yet'
      : compares
      ? average
      : '${_shown(store, months.single)} so far';
  return {
    'title': title,
    'shortTitle': title,
    'line': compares ? 'Average $average' : short,
    'shortLine': short,
    'month': day.month - 1,
    'from': t.from,
    'points': months.map(height).toList(),
    if (compares) ...{
      'average': height(t.average),
      'peak': t.peak - t.from,
      if (!store.hideOnWidgets)
        'peakAmount': formatNumber(t.amounts[t.peak], store.currency),
    },
  };
}

/// The card of Analytics with all the money there was. [have] is what there is
/// on [day].
Map<String, Object?> _money(
  AppStore store,
  DateTime day,
  Iterable<Entry> entries,
  int have,
) {
  final m = MoneyOverTime(entries, have: have, now: day);
  int height(int amount) =>
      ((amount - m.low) / (m.high - m.low) * 1000).round();
  final change =
      '${_shown(store, m.change.abs())} ${m.change > 0 ? 'more' : 'less'}';
  return {
    'title': 'Your money over time',
    'shortTitle': 'Money over time',
    'line': m.change == 0
        ? 'The same as when you started'
        : '$change than when you started',
    'shortLine': m.change == 0 ? 'No change' : change,
    'points': m.amounts.map(height).toList(),
    'zero': height(0),
    'marks': [
      for (final (at, name) in m.marks) {'at': at, 'name': name},
    ],
  };
}

/// Made-up charts, which have a line in January too.
Map<String, Object?> _sampleCharts(
  AppStore store,
  DateTime now,
  _Charts charts,
) {
  final day = DateTime(now.year, max(now.month, 8), now.day);
  const spent = [48, 53, 42, 57, 51, 78, 46, 54, 50, 45, 71, 44];
  Entry made(EntryType type, int month, int thousands) => Entry(
    id: '',
    type: type,
    amount: thousands * 1000000,
    accountId: '',
    when: DateTime(day.year, month),
  );
  final entries = [
    for (var month = 1; month <= day.month; month++) ...[
      made(EntryType.income, month, 64),
      made(EntryType.expense, month, spent[month - 1]),
    ],
  ];
  return {
    'spending': charts.add(_spending(store, day, entries)),
    'money': charts.add(
      _money(store, day, entries, 60000000 + Totals.of(entries).net),
    ),
  };
}

/// An amount, or dots while amounts are hidden.
String _shown(AppStore store, int amount) => store.hideOnWidgets
    ? formatMoney(0, store.currency).replaceFirst('0', '••••')
    : formatMoney(amount, store.currency);

/// The budget of the month of [day]. One that hasn't started yet gets the
/// automatic template, as the app will do then.
Budget? _budgetOf(AppStore store, DateTime day, DateTime now) {
  final own = store.budget(budgetId(day));
  if (own != null || budgetId(day) == budgetId(now)) return own;
  return store.templates
      .where((t) => t.automatic)
      .firstOrNull
      ?.forMonth(budgetId(day));
}

Entry _recordOf(Recurring r, DateTime date) => Entry(
  id: '',
  type: r.type,
  amount: r.amount,
  accountId: r.accountId,
  categoryId: r.categoryId,
  when: date,
  pending: r.asks,
);

Map<String, Object?> _day(
  AppStore store,
  DateTime day,
  BudgetStatus? status,
  Totals totals,
) {
  String money(int amount) => _shown(store, amount);
  final all = totals.income + totals.expense;
  return {
    'date': '${budgetId(day)}-${day.day.toString().padLeft(2, '0')}',
    'budget': status == null ? null : _budget(status, day, money),
    'month': {
      'title': 'This month',
      'net': money(totals.net.abs()),
      'word': netWord(totals.net),
      'netColor': totals.net == 0
          ? 'ink'
          : totals.net > 0
          ? 'saved'
          : 'lost',
      'incomeWord': 'Income',
      'income': money(totals.income),
      'expenseWord': 'Expenses',
      'expense': money(totals.expense),
      'share': all == 0 ? -1 : totals.income / all,
    },
  };
}

Map<String, Object?> _budget(
  BudgetStatus s,
  DateTime day,
  String Function(int) money,
) {
  final share = s.budget.limit / s.days;
  final toGo = s.daysLeft - 1;
  return {
    'over': s.exceeded,
    'low': s.strain > 0,
    'title': s.exceeded ? 'Exceeded by' : 'Safe to spend',
    'amount': money(s.exceeded ? -s.left : s.perDay),
    'after': switch ((s.exceeded, toGo)) {
      (true, 0) => 'on the last day',
      (true, 1) => '1 day to go',
      (true, _) => '$toGo days to go',
      (false, 0) => 'for today',
      (false, _) => 'a day for ${s.daysLeft} days',
    },
    'leftWord': 'Left',
    'left': money(s.left),
    'leftLine': '${money(s.left)} left',
    'limitWord': 'Limit',
    'limit': money(s.budget.limit),
    'limitLine': '${money(s.budget.limit)} limit',
    'spentLine': '${money(s.spent)} spent',
    'usedLine': '${(s.used * 100).round()}% used',
    'usedPart': '${(s.used * 100).round()}%',
    'used': s.used,
    'today': day.day - 1,
    // The share is at 400 of 1000, and days past it are always above that.
    'bars': [
      for (final amount in s.byDay)
        amount > share
            ? (amount / share * 400).round().clamp(401, 1000)
            : (amount / share * 400).round().clamp(amount > 0 ? 1 : 0, 400),
    ],
  };
}

Map<String, int> _colors(Palette p) {
  // In some themes the strong card has the colour of the buttons.
  final seen = _contrast(p.main, p.hero) >= 2;
  return {
    for (final MapEntry(:key, :value) in {
      'hero': p.hero,
      'heroInk': p.heroInk,
      'heroMute': p.heroMute,
      'heroFaint': p.heroInk.withValues(alpha: 0.24),
      'heroDash': p.heroInk.withValues(alpha: 0.75),
      'heroButton': seen ? p.main : p.heroInk,
      'onHeroButton': seen ? p.onMain : p.hero,
      'lit': p.lit,
      'gold': p.gold,
      'over': overBar(p),
      'card': p.card,
      'ink': p.ink,
      'mute': p.mute,
      'bar': p.bar,
      'line': p.line,
      'main': p.main,
      'onMain': p.onMain,
      'link': p.link,
      'income': p.income,
      'expense': p.expense,
      'incomeBar': p.incomeBar,
      'expenseBar': p.expenseBar,
      'saved': netColor(p, 1),
      'lost': netColor(p, -1),
    }.entries)
      key: value.toARGB32(),
  };
}

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance() + 0.05, b.computeLuminance() + 0.05);
  return max(x, y) / min(x, y);
}
