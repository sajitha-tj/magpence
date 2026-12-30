import 'period.dart';

/// What the app can remind of. Settings are kept under these names, so never
/// change one.
enum Reminder {
  day(20 * 60),
  bills(9 * 60),
  waiting(9 * 60),
  backup(9 * 60);

  const Reminder(this.usualTime);

  /// When it comes until another time is picked, in minutes after midnight.
  final int usualTime;
}

/// How many days before a bill is due its reminder can come.
const daysBeforeChoices = [0, 1, 2, 3, 7];

/// How old the last backup has to be, in days, for a reminder. Past that, it
/// comes back once a week.
const backupAge = 30;
const backupEvery = 7;

/// `On the day` or `2 days before`.
String describeBefore(int days) => switch (days) {
  0 => 'On the day',
  1 => '1 day before',
  _ => '$days days before',
};

/// `Every day`, `Weekdays` or `Mon, Wed`, from days where 1 is Monday.
String describeDays(Set<int> days) {
  final sorted = days.toList()..sort();
  return switch (sorted.join()) {
    '1234567' => 'Every day',
    '12345' => 'Weekdays',
    '67' => 'Weekends',
    _ => sorted.map((d) => dayNames[d - 1].substring(0, 3)).join(', '),
  };
}

/// Reads the days from a setting. All of them when there are none in it, as a
/// backup that someone changed can hold anything.
Set<int> daysFromText(String? text) {
  final days = {
    for (var d = 1; d <= 7; d++)
      if (text?.contains('$d') ?? false) d,
  };
  return days.isEmpty ? {1, 2, 3, 4, 5, 6, 7} : days;
}
