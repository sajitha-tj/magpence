import 'dart:math';

import 'analytics.dart';
import 'entry.dart';
import 'period.dart';

/// Numbers every month there is, with January of year 0 as 0.
int _monthOf(DateTime d) => d.year * 12 + d.month - 1;

/// The day of the first record, or today when none is older.
DateTime firstDay(Iterable<Entry> entries, DateTime now) {
  var first = now;
  for (final e in entries) {
    if (e.when.isBefore(first)) first = e.when;
  }
  return DateTime(first.year, first.month, first.day);
}

/// All the money there was, from before the first record until now.
class MoneyOverTime {
  /// [have] is what there is now. The rest is worked out back from it, so the
  /// line always ends at the total that the accounts show.
  factory MoneyOverTime(
    Iterable<Entry> entries, {
    required int have,
    required DateTime now,
  }) {
    final first = firstDay(entries, now);
    final months = _monthOf(now) - _monthOf(first);
    // Two months or less are drawn by day.
    final byDay = months < 2;
    int at(DateTime d) => byDay
        ? DateTime.utc(
            d.year,
            d.month,
            d.day,
          ).difference(DateTime.utc(first.year, first.month, first.day)).inDays
        : _monthOf(d) - _monthOf(first);
    final changes = List.filled(at(now) + 1, 0);
    for (final e in entries) {
      if (e.type == EntryType.transfer) continue;
      // The accounts already count records that are dated ahead.
      final i = min(at(e.when), changes.length - 1);
      changes[i] += e.type == EntryType.income ? e.amount : -e.amount;
    }
    final amounts = List.filled(changes.length + 1, have);
    for (var i = changes.length - 1; i >= 0; i--) {
      amounts[i] = amounts[i + 1] - changes[i];
    }
    return MoneyOverTime._(amounts, first, now, byDay: byDay);
  }

  MoneyOverTime._(this.amounts, this.first, this.last, {required this.byDay});

  /// What there was at the start, and after each day or month.
  final List<int> amounts;
  final DateTime first, last;
  final bool byDay;

  int get change => amounts.last - amounts.first;

  /// What the bottom and the top of a chart stand for. Zero is always between
  /// them, and they are never the same.
  int get low => min(0, amounts.reduce(min));
  int get high => max(max(1, low + 1), amounts.reduce(max));

  /// What to write below the line: the place in [amounts], and the text.
  List<(int, String)> get marks {
    final januaries = [
      if (!byDay)
        for (var year = first.year + 1; year <= last.year; year++)
          (year * 12 - _monthOf(first), '$year'),
    ];
    if (januaries.isNotEmpty) return [(0, '${first.year}'), ...januaries];
    String name(DateTime d) {
      final month = monthNames[d.month - 1].substring(0, 3);
      return byDay ? '${d.day} $month' : '$month ${d.year}';
    }

    return [
      if (!sameDay(first, last)) (0, name(first)),
      (amounts.length - 1, name(last)),
    ];
  }
}

/// What each month from January to December usually costs, as an average over
/// the years.
class UsualMonths {
  UsualMonths(
    Iterable<Entry> entries, {
    required DateTime now,
    String? categoryId,
  }) {
    final first = _monthOf(firstDay(entries, now));
    final current = _monthOf(now);
    final spent = List.filled(current - first + 1, 0);
    for (final e in entries) {
      final i = _monthOf(e.when) - first;
      if (e.type == EntryType.expense &&
          i < spent.length &&
          (categoryId == null || e.categoryId == categoryId)) {
        spent[i] += e.amount;
      }
    }
    for (var i = 0; i < spent.length; i++) {
      final month = (first + i) % 12;
      // This month isn't over, so it only counts where there is no other.
      if (first + i == current && years[month] > 0) continue;
      averages[month] += spent[i];
      years[month]++;
    }
    for (var i = 0; i < 12; i++) {
      if (years[i] > 1) averages[i] ~/= years[i];
    }
  }

  /// The average of each month. Zero where there is nothing to go by.
  final List<int> averages = List.filled(12, 0);

  /// How many years each average is made of.
  final List<int> years = List.filled(12, 0);

  int get known => years.where((n) => n > 0).length;

  /// The months with spending, most expensive first.
  List<int> get _ranked => [
    for (var i = 0; i < 12; i++)
      if (averages[i] > 0) i,
  ]..sort((a, b) => averages[b].compareTo(averages[a]));

  /// The most expensive month, from 0, or null when nothing was spent.
  int? get highest => _ranked.firstOrNull;

  /// `You usually spend the most in December and April`
  String get summary {
    final ranked = _ranked;
    if (known == 1) {
      return 'Only ${monthNames[years.indexWhere((n) => n > 0)]} has records '
          'so far. This gets useful after a few months.';
    }
    if (ranked.isEmpty) return 'Nothing spent on this so far';
    final names = [
      // Two of only a few months would say little.
      for (final i in ranked.take(ranked.length < 6 ? 1 : 2)) monthNames[i],
    ].join(' and ');
    return years.any((n) => n > 1)
        ? 'You usually spend the most in $names'
        : 'You spent the most in $names';
  }

  /// `An average of 2 to 3 years for each month`, or null when no month has
  /// more than one year.
  String? get basis {
    final counts = years.where((n) => n > 0);
    final (low, high) = (counts.reduce(min), counts.reduce(max));
    if (high == 1) return null;
    return 'An average of ${low == high ? '$low' : '$low to $high'} years for '
        'each month';
  }
}

/// The months that stand out among all of them.
class Highlights {
  Highlights._(this.expensive, this.best, this.usual, this.months);

  /// Null until there are three whole months to choose from.
  static Highlights? of(Iterable<Entry> entries, DateTime now) {
    final first = _monthOf(firstDay(entries, now));
    final months = _monthOf(now) - first;
    if (months < 3) return null;
    final income = List.filled(months + 1, 0);
    final expense = List.filled(months + 1, 0);
    for (final e in entries) {
      final i = _monthOf(e.when) - first;
      if (i > months) continue;
      if (e.type == EntryType.income) income[i] += e.amount;
      if (e.type == EntryType.expense) expense[i] += e.amount;
    }
    // This month can already be the most expensive one. What it saves is only
    // known when it is over.
    var expensive = 0, best = 0;
    for (var i = 1; i <= months; i++) {
      if (expense[i] > expense[expensive]) expensive = i;
      if (i < months && income[i] - expense[i] > income[best] - expense[best]) {
        best = i;
      }
    }
    (String, int) at(int i, int amount) =>
        ('${monthNames[(first + i) % 12]} ${(first + i) ~/ 12}', amount);
    final saved = income[best] - expense[best];
    final whole = expense.take(months).fold(0, (sum, e) => sum + e);
    return Highlights._(
      expense[expensive] > 0 ? at(expensive, expense[expensive]) : null,
      saved > 0 ? at(best, saved) : null,
      roundAverage(whole ~/ months),
      months,
    );
  }

  /// The month that cost the most and the one that saved the most, with their
  /// amounts.
  final (String, int)? expensive, best;

  /// What an average month costs, and how many whole [months] it is made of.
  final int usual, months;
}
