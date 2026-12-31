import 'dart:math';

import 'currencies.dart';
import 'money.dart';
import 'period.dart';

/// Percentages are whole numbers of thousandths, so 7.25% is 7250.
const percentScale = 1000;
const maxInterestRate = 100 * percentScale;
const maxInterestTax = 100 * percentScale - 1;

/// What each choice of [Interest.months] is called.
const interestMonths = {1: 'Month', 3: '3 months', 12: 'Year'};

/// The same for a fixed deposit, where 0 is once, on the day it matures.
const depositMonths = {...interestMonths, 0: 'At the end'};

/// The longest a deposit can run, which is 50 years.
const maxDepositMonths = 600;

/// More missed periods than this are never asked about, as when the clock of
/// the phone was set far ahead.
const mostMissedPeriods = 36;

/// Days have no time here. Both ends of a period are part of it.
typedef InterestPeriod = ({DateTime from, DateTime to});

/// When a fixed deposit starts, and the day on which it matures. That day isn't
/// a part of it any more.
typedef Term = ({DateTime start, DateTime end});

/// Whole months, and the days on top of them.
typedef TermLength = ({int months, int days});

bool isTerm(DateTime start, DateTime end) =>
    end.isAfter(start) && !end.isAfter(monthsAfter(start, maxDepositMonths));

TermLength lengthOf(Term term) {
  final (:start, :end) = term;
  var months = (end.year - start.year) * 12 + end.month - start.month;
  if (monthsAfter(start, months).isAfter(end)) months--;
  return (months: months, days: _daysBetween(monthsAfter(start, months), end));
}

DateTime endOf(DateTime start, TermLength length) {
  final end = monthsAfter(start, length.months);
  return DateTime(end.year, end.month, end.day + length.days);
}

/// `12 months, 5 days`
String describeLength(TermLength length) {
  String counted(int n, String what) => '$n $what${n == 1 ? '' : 's'}';
  return [
    if (length.months > 0) counted(length.months, 'month'),
    if (length.days > 0) counted(length.days, 'day'),
  ].join(', ');
}

/// How the interest of an account is worked out, and when it is added.
///
/// That of savings is added at the end of the last day of a period. A fixed
/// deposit has a [term], and its interest is added on the day after, so that
/// money that arrives on that day is a part of the next period.
class Interest {
  const Interest({
    required this.rate,
    this.tax = 0,
    this.months = 1,
    this.day,
    this.month = DateTime.december,
    this.lowest = false,
    required this.since,
    this.doneUntil,
    this.term,
  });

  /// A year, and what the bank keeps of it. See [percentScale].
  final int rate, tax;

  /// Added every 1, 3 or 12 months. See [depositMonths] for a deposit, where it
  /// is counted from the start, and [day] and [month] mean nothing.
  final int months;

  /// The day of the month, up to the 28th, or null for the last one.
  final int? day;

  /// One of the months that it is added in, when that isn't every month.
  final int month;

  /// Whether only the lowest balance of the period counts, and not the one of
  /// each day.
  final bool lowest;

  /// The day on which it was turned on.
  final DateTime since;

  /// Every day up to and including this one has been dealt with. Null until a
  /// first period has ended.
  final DateTime? doneUntil;

  /// Set for a fixed deposit.
  final Term? term;

  /// Whether a deposit is over, and earns nothing until the person says what
  /// happened to it.
  bool hasMatured(DateTime today) => !(term?.end.isAfter(today) ?? true);

  /// The last day of each period of a deposit is the day before one of these.
  DateTime _termDate(Term term, int n) {
    final date = months == 0 ? term.end : monthsAfter(term.start, n * months);
    return n == 0
        ? term.start
        : date.isAfter(term.end)
        ? term.end
        : date;
  }

  /// How many of those dates there have been, at most one too many.
  int _termDatesBy(Term term, DateTime day) => months == 0
      ? 1
      : max(
          0,
          ((day.year - term.start.year) * 12 + day.month - term.start.month) ~/
                  months +
              1,
        );

  DateTime _dateIn(int year, int month) =>
      day == null ? DateTime(year, month + 1, 0) : DateTime(year, month, day!);

  bool _isIn(int month) => (month - this.month) % months == 0;

  /// The first last day of a period, from [from] on. A deposit has none from the
  /// day it matures. The days before it starts are a period too, for what is
  /// left of the savings that it was.
  DateTime nextOn(DateTime from) {
    if (term case final term?) {
      if (from.isBefore(term.start)) return _dayBefore(term.start);
      for (var n = max(1, _termDatesBy(term, from) - 1); ; n++) {
        final date = _termDate(term, n);
        if (date.isAfter(from) || date == term.end) return _dayBefore(date);
      }
    }
    for (var m = from.month; ; m++) {
      final date = _dateIn(from.year, m);
      if (_isIn(m) && !date.isBefore(from)) return date;
    }
  }

  /// The last day of the last period that ends before [before]. For a deposit
  /// that isn't one yet, it is the day before it starts.
  DateTime lastBefore(DateTime before) {
    if (term case final term?) {
      if (!before.isBefore(term.end)) return _dayBefore(term.end);
      for (var n = _termDatesBy(term, before); ; n--) {
        final date = _termDate(term, n);
        if (n == 0 || !date.isAfter(before)) return _dayBefore(date);
      }
    }
    for (var m = before.month; ; m--) {
      final date = _dateIn(before.year, m);
      if (_isIn(m) && date.isBefore(before)) return date;
    }
  }

  /// The periods that nobody was asked about yet, up to the one that [until] is
  /// in. The first can be a part of one.
  Iterable<InterestPeriod> periods(
    DateTime today, {
    required DateTime until,
  }) sync* {
    final done = doneUntil;
    var from = _dayAfter(
      done == null
          ? lastBefore(since.isAfter(today) ? today : since)
          // The clock was ahead back then, and must not stop it until that day.
          : done.isAfter(today)
          ? lastBefore(today)
          : done,
    );
    var earliest = today;
    for (var i = 0; i <= mostMissedPeriods; i++) {
      earliest = lastBefore(earliest);
    }
    final isFromStart =
        term != null && !_dayAfter(earliest).isAfter(term!.start);
    if (!isFromStart && !from.isAfter(earliest)) from = _dayAfter(earliest);
    while (!from.isAfter(until) && (term?.end.isAfter(from) ?? true)) {
      final to = nextOn(from);
      yield (from: from, to: to);
      from = _dayAfter(to);
    }
  }

  /// Whether the clock was ahead when this was saved, so that [doneUntil] has to
  /// be put right. Before [since] nobody can tell which of the two is wrong, and
  /// [periods] copes with both.
  bool isAhead(DateTime today) =>
      !since.isAfter(today) &&
      !(doneUntil?.isBefore(today) ?? true) &&
      // A deposit can start later, and nothing before that is its own.
      doneUntil != _beforeStart;

  DateTime? get _beforeStart => term == null ? null : _dayBefore(term!.start);

  /// The day to go back to after that. [first] is the first period that was
  /// asked about too early. It tells how interest was added back then, as that
  /// can have been changed since.
  DateTime doneBefore(DateTime today, InterestPeriod? first) {
    if (first == null) return lastBefore(today);
    final (:from, :to) = first;
    final before = _dayBefore(from);
    if (before.isBefore(today)) return before;
    if (term != null && nextOn(from) == to) return lastBefore(today);
    final isLastDay = from.day == 1 && _dayAfter(to).day == 1;
    final then = Interest(
      rate: rate,
      months: (to.year - before.year) * 12 + to.month - before.month,
      day: isLastDay ? null : to.day,
      month: to.month,
      since: since,
    );
    return (interestMonths.containsKey(then.months) ? then : this).lastBefore(
      today,
    );
  }

  /// The same choices with other days dealt with.
  Interest withDone(DateTime day) => Interest(
    rate: rate,
    tax: tax,
    months: months,
    day: this.day,
    month: month,
    lowest: lowest,
    since: since,
    doneUntil: day,
    term: term,
  );

  /// The ones whose last day is over.
  Iterable<InterestPeriod> ended(DateTime today) =>
      periods(today, until: today).where((p) => p.to.isBefore(today));

  /// The one that goes on now.
  InterestPeriod current(DateTime today) => currentOrNull(today)!;

  /// Null for a deposit that hasn't started, or has matured.
  InterestPeriod? currentOrNull(DateTime today) {
    if (hasMatured(today)) return null;
    final now = periods(today, until: today).lastOrNull;
    // It can be turned on again on a day that was dealt with already.
    return now ??
        (term == null
            ? periods(today, until: _dayAfter(today)).lastOrNull
            : null);
  }

  /// These choices for an account that had [old] ones, which were [wereOn] or
  /// not. The days that were dealt with are never asked about twice, and those
  /// before the period of today only when interest was on.
  Interest following(Interest? old, DateTime today, {required bool wereOn}) {
    final before = lastBefore(today);
    var done = old?.doneUntil;
    if (term case final term? when wereOn) {
      final last = _beforeStart!;
      if (old!.term case final was?) {
        // Between two deposits nothing is earned.
        if (done != null && !done.isBefore(_dayBefore(was.end))) {
          done = done.isBefore(last) ? last : done;
        }
      } else if (done == null && old.since.isBefore(term.start)) {
        // It was savings until the deposit started, which nobody was asked
        // about yet.
        final from = old.periods(today, until: today).firstOrNull?.from;
        if (from != null && from.isBefore(term.start)) done = _dayBefore(from);
      }
    }
    return Interest(
      rate: rate,
      tax: tax,
      months: months,
      day: day,
      month: month,
      lowest: lowest,
      since: wereOn ? old!.since : today,
      doneUntil: wereOn || done == null || done.isAfter(before) ? done : before,
      term: term,
    );
  }

  /// `7%, every month`, or `5%, every month until 15 Sep 2027`.
  String get summary {
    final often = months == 0
        ? 'at the end'
        : 'every ${interestMonths[months]?.toLowerCase() ?? '$months months'}';
    final until = switch (term?.end) {
      null => '',
      final end when months == 0 => ', on ${dayText(end)}',
      final end => ' until ${dayText(end)}',
    };
    return '${percentText(rate)}, $often$until';
  }
}

/// The parts of [p] that are in none of [others].
Iterable<InterestPeriod> without(
  InterestPeriod p,
  Iterable<InterestPeriod> others,
) sync* {
  var from = p.from;
  for (final o in others.toList()..sort((a, b) => a.from.compareTo(b.from))) {
    if (o.to.isBefore(from)) continue;
    if (o.from.isAfter(p.to)) break;
    if (o.from.isAfter(from)) {
      yield (from: from, to: _dayBefore(o.from));
    }
    from = _dayAfter(o.to);
  }
  if (!from.isAfter(p.to)) yield (from: from, to: p.to);
}

/// `15 Sep 2027`
String dayText(DateTime d) =>
    '${d.day} ${monthNames[d.month - 1].substring(0, 3)} ${d.year}';

DateTime _dayAfter(DateTime d) => DateTime(d.year, d.month, d.day + 1);

DateTime _dayBefore(DateTime d) => DateTime(d.year, d.month, d.day - 1);

// In UTC, where every day has 24 hours.
int _daysBetween(DateTime a, DateTime b) => DateTime.utc(
  b.year,
  b.month,
  b.day,
).difference(DateTime.utc(a.year, a.month, a.day)).inDays;

int daysIn(InterestPeriod p) => _daysBetween(p.from, p.to) + 1;

/// What an account earned in a period, and how that came about.
class InterestWork {
  const InterestWork._({
    required this.balance,
    required this.closing,
    required this.gross,
    required this.tax,
  });

  /// The average balance, or the lowest one. Never below zero.
  final int balance;

  /// What the account held at the end.
  final int closing;
  final int gross;
  final int tax;

  int get net => gross - tax;

  /// Works out [period] for an account that starts with [opening]. [changes]
  /// are what each record did to it, the oldest first.
  ///
  /// It goes from change to change and not from day to day, so that no period
  /// is too long, and is exact until it is rounded.
  factory InterestWork(
    Interest interest,
    InterestPeriod period,
    Currency currency, {
    required int opening,
    required Iterable<({DateTime when, int effect})> changes,
  }) {
    var balance = opening;
    var from = period.from;
    var sum = BigInt.zero;
    int? least;

    /// Counts the days before [day], which all closed with the same balance.
    void countUntil(DateTime day) {
      final days = _daysBetween(from, day);
      if (days <= 0) return;
      // Money that is owed earns nothing.
      final counted = balance < 0 ? 0 : balance;
      sum += BigInt.from(counted) * BigInt.from(days);
      if (least == null || counted < least!) least = counted;
      from = day;
    }

    final end = _dayAfter(period.to);
    for (final c in changes) {
      if (!c.when.isBefore(end)) break;
      countUntil(DateTime(c.when.year, c.when.month, c.when.day));
      balance += c.effect;
    }
    countUntil(end);

    final days = BigInt.from(_daysBetween(period.from, end));
    if (interest.lowest) sum = BigInt.from(least ?? 0) * days;
    var unit = unitScale;
    for (var i = 0; i < currency.decimals; i++) {
      unit ~/= 10;
    }

    /// A share of [of], rounded to what the currency can show.
    int rounded(BigInt of, BigInt by) {
      final whole = by * BigInt.from(unit);
      final n = (of * BigInt.two + whole) ~/ (whole * BigInt.two);
      final most = BigInt.from(maxAmount ~/ unit);
      return (n > most ? most : n).toInt() * unit;
    }

    // A year has 365 days here, as banks count, also when it has one more.
    final gross = rounded(
      sum * BigInt.from(interest.rate),
      BigInt.from(365 * 100 * percentScale),
    );
    return InterestWork._(
      balance: interest.lowest
          ? least ?? 0
          : rounded(sum, days > BigInt.zero ? days : BigInt.one),
      closing: balance,
      gross: gross,
      tax: rounded(
        BigInt.from(gross) * BigInt.from(interest.tax),
        BigInt.from(100 * percentScale),
      ),
    );
  }
}

/// `7%` or `7.25%`
String percentText(int value) => '${percentNumber(value)}%';

/// A percentage as digits for a text field.
String percentNumber(int value) {
  final rest = '${value % percentScale}'.padLeft(3, '0');
  return '${value ~/ percentScale}.$rest'.replaceFirst(RegExp(r'\.?0+$'), '');
}

/// Reads a percentage typed by hand, with up to three decimals. Null when it
/// isn't one.
int? parsePercent(String text) {
  final m = RegExp(r'^(\d{0,3})(?:\.(\d{0,3}))?$').firstMatch(text.trim());
  final whole = m?[1] ?? '', rest = m?[2] ?? '';
  if (whole.isEmpty && rest.isEmpty) return null;
  return (int.tryParse(whole) ?? 0) * percentScale +
      int.parse(rest.padRight(3, '0'));
}

/// `1 to 31 Dec`, `16 Nov to 15 Dec` or, with the years, `1 Jan to 31 Dec 2026`.
String describePeriod(InterestPeriod p, DateTime now) {
  String text(DateTime d, {bool month = true, bool year = false}) => [
    '${d.day}',
    if (month) monthNames[d.month - 1].substring(0, 3),
    if (year) '${d.year}',
  ].join(' ');
  final sameYear = p.from.year == p.to.year;
  final to = text(
    p.to,
    year: !sameYear || p.to.year != now.year && !isRecent(p.to, now),
  );
  if (sameDay(p.from, p.to)) return to;
  final from = text(
    p.from,
    month: !sameYear || p.from.month != p.to.month,
    year: !sameYear,
  );
  return '$from to $to';
}
