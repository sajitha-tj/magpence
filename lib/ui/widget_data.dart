import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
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
  return jsonEncode({
    'brightness': store.brightness,
    'light': _colors(light),
    'dark': _colors(dark),
    'categories': [
      for (final c in store.quickCategories)
        {'id': c.id, 'name': c.name, 'path': iconLines(c.icon)},
    ],
    'days': sample
        ? [_day(store, now, made, Totals(95000000, made.spent))]
        : _days(store, now),
  });
}

List<Map<String, Object?>> _days(AppStore store, DateTime now) {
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
  return [
    for (var i = 0; i < widgetDays; i++)
      if (after(i) case final day)
        () {
          final added = coming.where((e) => !e.when.isAfter(day));
          final counted = [...entries, ...added.where((e) => !e.pending)];
          final month = Period.monthOf(day);
          final budget = _budgetOf(store, day, now);
          return _day(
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
          );
        }(),
  ];
}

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
  String money(int amount) => store.hideOnWidgets
      ? formatMoney(0, store.currency).replaceFirst('0', '••••')
      : formatMoney(amount, store.currency);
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
