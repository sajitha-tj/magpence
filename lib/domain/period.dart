const monthNames = [
  'January', 'February', 'March', 'April', 'May', 'June', 'July', //
  'August', 'September', 'October', 'November', 'December',
];
const _dayNames = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', //
  'Sunday',
];

/// `Monday, 28 December`
String longDate(DateTime d) =>
    '${_dayNames[d.weekday - 1]}, ${d.day} ${monthNames[d.month - 1]}';

/// `Mon 28 Dec`, with the year when it is not the year of [now].
String shortDate(DateTime d, DateTime now) {
  final base =
      '${_dayNames[d.weekday - 1].substring(0, 3)} ${d.day} '
      '${monthNames[d.month - 1].substring(0, 3)}';
  return d.year == now.year ? base : '$base ${d.year}';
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
