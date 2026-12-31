import 'dart:math';

import 'entry.dart';
import 'period.dart';

/// Whether there are two months from the first record to the last, with both of
/// those days: 1 November to 31 December, or 10 November to 9 January.
bool _coverTwoMonths(List<Entry> entries) {
  if (entries.isEmpty) return false;
  final days = [for (final e in entries) e.when]..sort();
  final (first, last) = (days.first, days.last);
  final after = DateTime(last.year, last.month, last.day + 1);
  // Two months after 31 December is the end of February, not 3 March.
  final end = DateTime(first.year, first.month + 3, 0).day;
  final goal = DateTime(first.year, first.month + 2, min(first.day, end));
  return !after.isBefore(goal);
}

/// The numbers behind the Analytics screen for one month or year, next to the
/// month or year before it. All time has nothing before it.
///
/// A period that isn't over is compared with the same days of the one before,
/// so that half a month is never held against a whole one.
class Analysis {
  Analysis(this.period, {required this.now, required Iterable<Entry> entries})
    : entries = [
        for (final e in entries)
          if (e.type != EntryType.transfer && period.contains(e.when)) e,
      ],
      before = [
        for (final e in entries)
          if (period.mode != PeriodMode.all &&
              e.type != EntryType.transfer &&
              period.step(-1).contains(e.when) &&
              (!_isPartial(period, now) || _isBySameDay(period, now, e.when)))
            e,
      ];

  final Period period;
  final DateTime now;

  /// The income and expenses of the period.
  final List<Entry> entries;

  /// The ones that they are compared with.
  final List<Entry> before;

  late final Totals totals = Totals.of(entries);
  late final Totals totalsBefore = Totals.of(before);

  /// Whether to warn that more was spent than earned. A month that is still
  /// going on may get its income later, and a few weeks say little about a year
  /// or about all time, so those don't count yet.
  bool get isOverspentForSure {
    if (totals.net >= 0) return false;
    if (period.mode == PeriodMode.month) return !period.contains(now);
    return _coverTwoMonths(entries);
  }

  bool get isEmpty => entries.isEmpty;
  bool get canCompare => before.isNotEmpty;

  /// Whether only a part of the period before is compared with.
  bool get isPartial => _isPartial(period, now);

  /// `December`, or `2026`.
  String get name => period.mode == PeriodMode.year
      ? '${period.year}'
      : monthNames[period.month - 1];

  /// `in December`, `in 2026` or `so far`, to end a sentence with.
  String get inPeriod => period.mode == PeriodMode.all ? 'so far' : 'in $name';

  /// The period before, with the year where it is another one.
  String get nameBefore {
    final last = period.step(-1);
    if (period.mode == PeriodMode.year) return '${last.year}';
    final month = monthNames[last.month - 1];
    return last.year == period.year ? month : '$month ${last.year}';
  }

  /// `Compared with 1 to 29 November`, or null with nothing to compare with.
  String? get comparedWith {
    if (!canCompare) return null;
    if (!isPartial) return 'Compared with $nameBefore';
    if (period.mode == PeriodMode.year) {
      return 'Compared with $nameBefore, up to '
          '${now.day} ${monthNames[now.month - 1]}';
    }
    return now.day == 1
        ? 'Compared with 1 $nameBefore'
        : 'Compared with 1 to ${now.day} $nameBefore';
  }

  /// `by 29 November` or `in November`, to end a sentence with.
  String get timeBefore => !isPartial
      ? 'in $nameBefore'
      : period.mode == PeriodMode.year
      ? 'by ${now.day} ${monthNames[now.month - 1]} $nameBefore'
      : 'by ${now.day} $nameBefore';

  static bool _isPartial(Period p, DateTime now) {
    if (p.mode == PeriodMode.all || !p.contains(now)) return false;
    final last = p.step(-1);
    return p.mode == PeriodMode.year
        ? now.month < 12 || now.day < 31
        : now.day < DateTime(last.year, last.month + 1, 0).day;
  }

  static bool _isBySameDay(Period p, DateTime now, DateTime when) =>
      p.mode == PeriodMode.year
      ? when.month < now.month || when.month == now.month && when.day <= now.day
      : when.day <= now.day;
}

/// How strongly each day is coloured, from 0 for nothing to 4 for the most
/// expensive days. Each step holds a quarter of the days with spending, so one
/// very expensive day doesn't make all the others look the same.
List<int> dayLevels(List<int> days) {
  final spent = days.where((d) => d > 0).toList();
  return [
    for (final d in days)
      d <= 0
          ? 0
          : (4 * spent.where((other) => other <= d).length / spent.length)
                .ceil(),
  ];
}

/// The totals of the twelve months of [year].
List<Totals> totalsByMonth(Iterable<Entry> entries, int year) {
  final months = List.generate(12, (_) => <Entry>[]);
  for (final e in entries) {
    if (e.when.year == year) months[e.when.month - 1].add(e);
  }
  return [for (final m in months) Totals.of(m)];
}

/// `You overspent in June only`, for the months of a year.
String overspentIn(List<Totals> months) {
  final names = [
    for (final (i, t) in months.indexed)
      if (t.net < 0) monthNames[i],
  ];
  return switch (names) {
    [] => 'You didn’t overspend in any month',
    [final one] => 'You overspent in $one only',
    [final one, final two] => 'You overspent in $one and $two',
    [final one, final two, final three] =>
      'You overspent in $one, $two and $three',
    _ => 'You overspent in ${names.length} months',
  };
}

/// The amount per tag for expenses, largest first.
List<MapEntry<String, int>> spendingByTag(Iterable<Entry> entries) {
  final sums = <String, int>{};
  for (final e in entries) {
    if (e.type != EntryType.expense) continue;
    for (final tag in e.tagIds) {
      sums[tag] = (sums[tag] ?? 0) + e.amount;
    }
  }
  return sums.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// What one category, or all spending, came to in each of twelve months.
class Trend {
  /// The months of a year, or the twelve that end with a month. For all time
  /// they end with this month. Without a [categoryId] all expenses count.
  Trend(
    Period period,
    String? categoryId, {
    required DateTime now,
    required Iterable<Entry> entries,
  }) : start = switch (period.mode) {
         PeriodMode.month => DateTime(period.year, period.month - 11),
         PeriodMode.year => DateTime(period.year),
         PeriodMode.all => DateTime(now.year, now.month - 11),
       } {
    int at(DateTime d) => (d.year - start.year) * 12 + d.month - start.month;
    int? first;
    for (final e in entries) {
      final i = at(e.when);
      if (first == null || i < first) first = i;
      final counts = categoryId == null
          ? e.type == EntryType.expense
          : e.categoryId == categoryId;
      if (counts && i >= 0 && i < 12) {
        amounts[i] += e.amount;
      }
    }
    from = max(0, first ?? 12);
    until = min(12, at(now) + 1);
  }

  /// The first of the twelve months.
  final DateTime start;
  final List<int> amounts = List.filled(12, 0);

  /// The months that count: from the first record in the app to this month.
  late final int from, until;

  int get count => max(0, until - from);

  int get average => count == 0
      ? 0
      : amounts.sublist(from, until).fold(0, (a, b) => a + b) ~/ count;

  /// What the top of a chart stands for. Never zero.
  int get highest => max(1, amounts.reduce(max));

  /// The month with the most, the first one of several.
  int get peak {
    var peak = from;
    for (var i = from; i < until; i++) {
      if (amounts[i] > amounts[peak]) peak = i;
    }
    return peak;
  }

  DateTime month(int i) => DateTime(start.year, start.month + i);
}

/// Leaves out cents from an average that is large enough not to need them.
int roundAverage(int amount) =>
    amount < 100000 ? amount : (amount / 1000).round() * 1000;
