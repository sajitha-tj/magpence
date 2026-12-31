import 'dart:math';

import 'entry.dart';
import 'period.dart';

enum Repeat { day, week, month, year }

/// A bill, income or a transfer that comes back, such as rent on the 1st of each
/// month.
class Recurring {
  const Recurring({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    this.toAccountId,
    required this.categoryId,
    required this.start,
    this.note = '',
    this.tagIds = const [],
    this.repeat = Repeat.month,
    this.every = 1,
    this.end,
    this.asks = false,
    this.paused = false,
    this.remind = true,
    this.addedUntil,
  });

  final String id;

  final EntryType type;

  /// For a transfer it is what arrives, in the currency of [toAccountId].
  final int amount;
  final String accountId;

  /// Set for transfers only.
  final String? toAccountId;

  /// A transfer has one too, but uses it only while it counts as income or
  /// spending.
  final String categoryId;
  final String note;
  final List<String> tagIds;

  /// The first date. The later ones are counted from it.
  final DateTime start;
  final Repeat repeat;

  /// 2 with [Repeat.week] is every second week.
  final int every;

  /// The last day it can fall on.
  final DateTime? end;

  /// Whether each record waits for approval instead of counting at once.
  final bool asks;
  final bool paused;

  /// Whether the reminders of bills are about this one too.
  final bool remind;

  /// Every date up to and including this one has had its record.
  final DateTime? addedUntil;

  /// The dates later than [after], up to and including [until].
  Iterable<DateTime> dates({DateTime? after, required DateTime until}) sync* {
    final last = end != null && end!.isBefore(until) ? end! : until;
    for (var n = after == null ? 0 : _firstNear(after); ; n++) {
      final date = _date(n);
      if (date.isAfter(last)) return;
      if (after == null || date.isAfter(after)) yield date;
    }
  }

  /// The next date later than [after], or null when it has ended.
  DateTime? nextAfter(DateTime after) =>
      dates(after: after, until: DateTime(9999)).firstOrNull;

  /// The last date up to and including [day], or null when there is none yet.
  DateTime? lastBy(DateTime day) {
    final until = end != null && end!.isBefore(day) ? end! : day;
    DateTime? last;
    for (var n = _firstNear(until); ; n++) {
      final date = _date(n);
      if (date.isAfter(until)) return last;
      last = date;
    }
  }

  /// The date after [n] repeats. The 31st becomes the last day of a shorter
  /// month, and goes back to the 31st in the next long one.
  DateTime _date(int n) {
    final by = n * every;
    switch (repeat) {
      case Repeat.day:
        return DateTime(start.year, start.month, start.day + by);
      case Repeat.week:
        return DateTime(start.year, start.month, start.day + 7 * by);
      case Repeat.month || Repeat.year:
        return monthsAfter(start, repeat == Repeat.year ? 12 * by : by);
    }
  }

  /// A repeat that is at or just before [date], so that nothing is counted
  /// from the start each time.
  int _firstNear(DateTime date) {
    final passed = switch (repeat) {
      Repeat.day => _daysTo(date),
      Repeat.week => _daysTo(date) ~/ 7,
      Repeat.month =>
        (date.year - start.year) * 12 + date.month - start.month - 1,
      Repeat.year => date.year - start.year - 1,
    };
    return max(0, passed ~/ every);
  }

  // In UTC, where every day has 24 hours.
  int _daysTo(DateTime date) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(start.year, start.month, start.day)).inDays;

  bool sameDatesAs(Recurring other) =>
      start == other.start && repeat == other.repeat && every == other.every;

  Recurring copyWith({
    String? accountId,
    String? toAccountId,
    String? categoryId,
    bool? paused,
    DateTime? addedUntil,
  }) => Recurring(
    id: id,
    type: type,
    amount: amount,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId ?? this.toAccountId,
    categoryId: categoryId ?? this.categoryId,
    note: note,
    tagIds: tagIds,
    start: start,
    repeat: repeat,
    every: every,
    end: end,
    asks: asks,
    paused: paused ?? this.paused,
    remind: remind,
    addedUntil: addedUntil ?? this.addedUntil,
  );
}

/// `Monthly on the 1st` or `Every 2 weeks on Monday`.
String describeRepeat(Repeat repeat, int every, DateTime start) {
  final often = switch ((repeat, every)) {
    (Repeat.day, 1) => 'Every day',
    (Repeat.week, 1) => 'Weekly',
    (Repeat.month, 1) => 'Monthly',
    (Repeat.year, 1) => 'Yearly',
    _ => 'Every $every ${repeat.name}s',
  };
  final day = start.day;
  return switch (repeat) {
    Repeat.day => often,
    Repeat.week => '$often on ${dayNames[start.weekday - 1]}',
    Repeat.month =>
      '$often on the ${nth(day)}${day > 28 ? ', or the last day' : ''}',
    Repeat.year => '$often on $day ${monthNames[start.month - 1]}',
  };
}

/// `1st`
String nth(int n) => switch (n) {
  1 || 21 || 31 => '${n}st',
  2 || 22 => '${n}nd',
  3 || 23 => '${n}rd',
  _ => '${n}th',
};
