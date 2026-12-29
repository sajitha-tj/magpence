import 'dart:math';

import 'entry.dart';
import 'period.dart';
import 'recurring.dart';

/// A spending limit and the categories that count towards it. It belongs to
/// one month, or is a template to start other months from.
class Budget {
  const Budget({
    required this.id,
    this.name,
    required this.limit,
    required this.categories,
    this.setAside = false,
    this.automatic = false,
  });

  /// The month, as `2026-12`, or any other ID for a template.
  final String id;

  /// Set for templates only.
  final String? name;
  final int limit;

  /// The IDs of the categories, each with its own limit if it has one.
  final Map<String, int?> categories;

  /// Whether recurring bills that are still to come this month are taken off
  /// before the amount per day is worked out.
  final bool setAside;

  /// Whether this template starts each new month.
  final bool automatic;

  bool get isTemplate => name != null;

  Budget copyWith({
    String? id,
    String? name,
    bool? automatic,
    Map<String, int?>? categories,
  }) => Budget(
    id: id ?? this.id,
    name: name ?? this.name,
    limit: limit,
    categories: categories ?? this.categories,
    setAside: setAside,
    automatic: automatic ?? this.automatic,
  );

  /// The budget this template makes for the month [id].
  Budget forMonth(String id) =>
      Budget(id: id, limit: limit, categories: categories, setAside: setAside);

  bool covers(Entry e) =>
      e.type == EntryType.expense && categories.containsKey(e.categoryId);
}

/// `2026-12`, the ID of the budget for the month that [d] is in.
String budgetId(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}';

/// How a month is going against its budget.
class BudgetStatus {
  BudgetStatus(
    this.budget, {
    required int year,
    required int month,
    required DateTime now,
    required Iterable<Entry> entries,
    Iterable<Entry> pending = const [],
    Iterable<Recurring> recurring = const [],
  }) : days = DateTime(year, month + 1, 0).day,
       // Counting today. All of them for a month still to come.
       daysLeft = switch ((year - now.year) * 12 + month - now.month) {
         < 0 => 0,
         0 => DateTime(year, month + 1, 0).day - now.day + 1,
         _ => DateTime(year, month + 1, 0).day,
       } {
    final period = Period(PeriodMode.month, year, month);
    var spent = 0;
    for (final e in entries) {
      if (!budget.covers(e) || !period.contains(e.when)) continue;
      spent += e.amount;
      byDay[e.when.day - 1] += e.amount;
      byCategory[e.categoryId!] = (byCategory[e.categoryId!] ?? 0) + e.amount;
    }
    this.spent = spent;
    var bills = 0;
    if (budget.setAside && daysLeft > 0) {
      for (final e in pending) {
        if (budget.covers(e) && period.contains(e.when)) bills += e.amount;
      }
      final today = DateTime(now.year, now.month, now.day);
      final before = DateTime(year, month, 0);
      for (final r in recurring) {
        if (r.paused ||
            r.type != EntryType.expense ||
            !budget.categories.containsKey(r.categoryId)) {
          continue;
        }
        bills +=
            r.amount *
            r
                .dates(
                  after: before.isAfter(today) ? before : today,
                  until: DateTime(year, month + 1, 0),
                )
                .length;
      }
    }
    this.bills = bills;
  }

  final Budget budget;

  /// How many days the month has.
  final int days;
  final int daysLeft;
  late final int spent;

  /// What is set aside for bills to come.
  late final int bills;
  final Map<String, int> byCategory = {};

  /// What was spent on each day of the month, the first day first.
  late final List<int> byDay = List.filled(days, 0);

  /// The limit shared evenly over the days of the month.
  int get evenShare => budget.limit ~/ days;

  /// Below zero when the limit is exceeded.
  int get left => budget.limit - spent;
  bool get exceeded => left < 0;

  /// What can be spent on each day that is left, today included.
  int get perDay => daysLeft == 0 ? 0 : max(0, left - bills) ~/ daysLeft;

  double get used => spent / budget.limit;

  /// From 0 while there is enough left per day to 1 when there is very little.
  /// It starts at three quarters of an even share for each day of the month,
  /// and is full at one quarter.
  double get strain {
    if (daysLeft == 0) return 0;
    final share = perDay / (budget.limit / days);
    return ((0.75 - share) / 0.5).clamp(0, 1);
  }

  /// The step of the limit that has been reached: 0, 80 or 100 percent.
  int get step => spent >= budget.limit
      ? 100
      : spent * 5 >= budget.limit * 4
      ? 80
      : 0;
}
