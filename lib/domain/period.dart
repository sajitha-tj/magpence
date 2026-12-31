import 'dart:math';

const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];
const dayNames = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', //
  'Sunday',
];

/// `Monday, 28 December`
String longDate(DateTime d) =>
    '${dayNames[d.weekday - 1]}, ${d.day} ${monthNames[d.month - 1]}';

/// `Mon 28 Dec`, with the year when it is not the year of [now].
String shortDate(DateTime d, DateTime now) {
  final base =
      '${dayNames[d.weekday - 1].substring(0, 3)} ${d.day} '
      '${monthNames[d.month - 1].substring(0, 3)}';
  return d.year == now.year ? base : '$base ${d.year}';
}

/// Like [shortDate], but in January it doesn't add the year to a day of last
/// month, as nobody would take that for another one.
String recentDate(DateTime d, DateTime now) =>
    shortDate(d, isRecent(d, now) ? d : now);

bool isRecent(DateTime d, DateTime now) => now.difference(d).inDays.abs() < 100;

/// The same day [months] later, or the last day of a month that is too short.
DateTime monthsAfter(DateTime d, int months) {
  final lastDay = DateTime(d.year, d.month + months + 1, 0).day;
  return DateTime(d.year, d.month + months, min(d.day, lastDay));
}

bool sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

enum PeriodMode { month, year, all }

/// The span of time a list covers: one month, one year or everything.
class Period {
  const Period(this.mode, this.year, this.month);

  Period.monthOf(DateTime d) : this(PeriodMode.month, d.year, d.month);

  final PeriodMode mode;
  final int year;
  final int month;

  bool contains(DateTime d) => switch (mode) {
    PeriodMode.month => d.year == year && d.month == month,
    PeriodMode.year => d.year == year,
    PeriodMode.all => true,
  };

  String get label => switch (mode) {
    PeriodMode.month => '${monthNames[month - 1]} $year',
    PeriodMode.year => '$year',
    PeriodMode.all => 'All time',
  };

  Period withMode(PeriodMode mode) => Period(mode, year, month);

  /// Moves by [by] months or years.
  Period step(int by) {
    switch (mode) {
      case PeriodMode.month:
        final d = DateTime(year, month + by);
        return Period(mode, d.year, d.month);
      case PeriodMode.year:
        return Period(mode, year + by, month);
      case PeriodMode.all:
        return this;
    }
  }
}
