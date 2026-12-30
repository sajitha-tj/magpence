import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/currencies.dart';
import 'package:magpence/domain/interest.dart';
import 'package:magpence/domain/money.dart';

typedef _Change = ({DateTime when, int effect});

final _december = (from: DateTime(2026, 12), to: DateTime(2026, 12, 31));

Interest _at({
  int rate = 7000,
  int tax = 0,
  int months = 1,
  int? day,
  int month = 12,
  bool lowest = false,
  DateTime? since,
  DateTime? done,
}) => Interest(
  rate: rate,
  tax: tax,
  months: months,
  day: day,
  month: month,
  lowest: lowest,
  since: since ?? DateTime(2026, 12, 28),
  doneUntil: done,
);

InterestWork _work(
  Interest i, {
  InterestPeriod? period,
  String currency = 'LKR',
  num opening = 0,
  List<_Change> changes = const [],
}) => InterestWork(
  i,
  period ?? _december,
  currencyByCode(currency),
  opening: (opening * unitScale).round(),
  changes: changes,
);

_Change _change(DateTime when, num effect) =>
    (when: when, effect: (effect * unitScale).round());

List<String> _text(Iterable<InterestPeriod> all) => [
  for (final p in all) describePeriod(p, DateTime(2026)),
];

void main() {
  group('The amount', () {
    // 14 days at 80,000, then 17 days at 95,000.
    final deposit = [_change(DateTime(2026, 12, 15, 10), 15000)];

    test('counts each day’s closing balance', () {
      final work = _work(_at(tax: 10000), opening: 80000, changes: deposit);
      expect((work.gross, work.tax, work.net), (524520, 52450, 472070));
      expect(work.balance, 88225810);
      expect(work.closing, 95000000);
    });

    test('or only the lowest one', () {
      final work = _work(
        _at(tax: 10000, lowest: true),
        opening: 80000,
        changes: deposit,
      );
      expect((work.gross, work.balance), (475620, 80000000));
    });

    test('takes what happened before the period, and nothing after it', () {
      final work = _work(
        _at(),
        opening: 1000,
        changes: [
          _change(DateTime(2020), 79000),
          ...deposit,
          _change(DateTime(2026, 12, 31, 23, 59), 0),
          _change(DateTime(2027), 1e6),
        ],
      );
      expect(work.gross, 524520);
    });

    test('takes only the end of a day', () {
      final work = _work(
        _at(lowest: true),
        opening: 1000,
        changes: [
          _change(DateTime(2026, 12, 3, 8), -1000),
          _change(DateTime(2026, 12, 3, 9), 1000),
        ],
      );
      expect(work.balance, 1000000);
    });

    test('counts days below zero as zero', () {
      final changes = [_change(DateTime(2026, 12, 2), 36500 + 500)];
      // One day of −500, then 30 days of 36,500.
      final work = _work(_at(), opening: -500, changes: changes);
      expect(work.gross, 210000);
      expect(_work(_at(lowest: true), opening: -500, changes: changes).net, 0);
      expect(_work(_at(), opening: -500).net, 0);
    });

    test('has 365 days in a leap year too', () {
      final year = (from: DateTime(2028), to: DateTime(2028, 12, 31));
      expect(_work(_at(rate: 10000), opening: 365, period: year).gross, 36600);
    });

    test('is rounded to what the currency has', () {
      // 31 days of 1,000 at 7% are 5.945….
      expect(_work(_at(), opening: 1000).gross, 5950);
      expect(_work(_at(), opening: 1000, currency: 'JPY').gross, 6000);
      expect(_work(_at(), opening: 1000, currency: 'KWD').gross, 5945);
      final yen = _work(_at(tax: 10000), opening: 1000, currency: 'JPY');
      expect((yen.tax, yen.net), (1000, 5000));
    });

    test('stays exact and in range with the largest numbers', () {
      final long = (from: DateTime(1), to: DateTime(9999, 12, 31));
      final work = _work(
        _at(rate: maxInterestRate, tax: maxInterestTax),
        opening: maxAmount / unitScale,
        period: long,
      );
      expect(work.gross, lessThanOrEqualTo(maxAmount));
      expect(work.net, greaterThanOrEqualTo(0));
    });
  });

  group('The dates', () {
    test('end on the last day of each month', () {
      final i = _at(done: DateTime(2027, 12, 31));
      expect(_text(i.ended(DateTime(2028, 4, 30))), [
        '1 to 31 Jan 2028',
        '1 to 29 Feb 2028',
        '1 to 31 Mar 2028',
      ]);
      // 30 April is not over yet.
      expect(i.current(DateTime(2028, 4, 30)).to, DateTime(2028, 4, 30));
      expect(
        _at(done: DateTime(2027, 1, 31)).nextOn(DateTime(2027, 2)).day,
        28,
      );
    });

    test('end on a day of the month', () {
      final i = _at(day: 15, done: DateTime(2026, 9, 15));
      expect(_text(i.ended(DateTime(2026, 11, 16))), [
        '16 Sep to 15 Oct',
        '16 Oct to 15 Nov',
      ]);
    });

    test('come every 3 months, or each year', () {
      final quarter = _at(months: 3, month: 2, done: DateTime(2026, 2, 28));
      expect(_text(quarter.ended(DateTime(2026, 12))), [
        '1 Mar to 31 May',
        '1 Jun to 31 Aug',
        '1 Sep to 30 Nov',
      ]);
      final year = _at(months: 12, month: 3, done: DateTime(2026, 3, 31));
      expect(_text(year.ended(DateTime(2028, 4))), [
        '1 Apr 2026 to 31 Mar 2027',
        '1 Apr 2027 to 31 Mar 2028',
      ]);
    });

    test('start with the period that goes on when it is turned on', () {
      expect(_at().ended(DateTime(2026, 12, 28)), isEmpty);
      expect(_at().current(DateTime(2026, 12, 28)), _december);
      expect(
        _at(months: 12).current(DateTime(2026, 12, 28)).from,
        DateTime(2026),
      );
      expect(_at(day: 10).current(DateTime(2026, 12, 28)), (
        from: DateTime(2026, 12, 11),
        to: DateTime(2027, 1, 10),
      ));
    });

    test('never go back further than some periods', () {
      for (final done in [DateTime(1), DateTime(1970), DateTime(2020)]) {
        final all = _at(done: done).ended(DateTime(2026, 12, 28)).toList();
        expect(all, hasLength(mostMissedPeriods));
        expect(all.last.to, DateTime(2026, 11, 30));
      }
    });

    test('go on after a clock that was ahead', () {
      final today = DateTime(2026, 12, 28);
      for (final i in [
        _at(done: DateTime(9999, 12, 31)),
        _at(since: DateTime(9999, 12, 31)),
      ]) {
        expect(i.ended(today), isEmpty);
        expect(i.current(today), _december);
      }
      // Dealt with up to today, as after a flight to the west.
      expect(_at(done: today).current(today).from, DateTime(2026, 12, 29));
    });
  });

  group('Another choice', () {
    final today = DateTime(2026, 12, 28);

    test('keeps what was dealt with, and loses no day', () {
      final old = _at(done: DateTime(2026, 11, 30));
      final next = _at(day: 10).following(old, today, wereOn: true);
      expect(_text(next.ended(today)), ['1 to 10 Dec']);
      expect(next.current(today).from, DateTime(2026, 12, 11));
    });

    test('starts over while nobody was asked yet', () {
      final since = DateTime(2026, 12, 20);
      final year = _at(months: 12, since: since);
      final month = _at().following(year, today, wereOn: true);
      expect(month.since, since);
      expect(month.ended(today), isEmpty);
      final back = _at(months: 12).following(month, today, wereOn: true);
      expect(back.current(today).from, DateTime(2026));
    });

    test('does not ask about the time that it was off', () {
      final old = _at(done: DateTime(2026, 6, 30));
      final next = _at().following(old, today, wereOn: false);
      expect(next.current(today), _december);
      expect(next.ended(today), isEmpty);
      // But never twice for a day.
      final late = _at(day: 10)
          .following(_at(done: DateTime(2026, 12, 20)), today, wereOn: false);
      expect(late.current(today).from, DateTime(2026, 12, 21));
    });
  });

  test('percentages are read and written', () {
    for (final (text, value) in [
      ('7', 7000),
      ('7.25', 7250),
      ('.125', 125),
      ('100', 100000),
      (' 10.500 ', 10500),
      ('7.', 7000),
      ('0', 0),
    ]) {
      expect(parsePercent(text), value, reason: text);
    }
    for (final text in ['', '.', '-1', '7,5', '7.1234', 'NaN', '1e3', '1000']) {
      expect(parsePercent(text), isNull, reason: text);
    }
    expect(percentText(7000), '7%');
    expect(percentText(100000), '100%');
    expect(percentText(7250), '7.25%');
    expect(percentText(10005), '10.005%');
    expect(_at().summary, '7%, every month');
    expect(_at(months: 3).summary, '7%, every 3 months');
    expect(_at(months: 12).summary, '7%, every year');
  });

  test('a period is written short', () {
    final now = DateTime(2026, 12, 28);
    String say(DateTime from, DateTime to) =>
        describePeriod((from: from, to: to), now);
    expect(say(DateTime(2026, 12), DateTime(2026, 12, 31)), '1 to 31 Dec');
    expect(
      say(DateTime(2025, 12, 16), DateTime(2026, 1, 15)),
      '16 Dec 2025 to 15 Jan 2026',
    );
    expect(say(DateTime(2026, 12, 31), DateTime(2026, 12, 31)), '31 Dec');
    expect(say(DateTime(2025, 12), DateTime(2025, 12, 31)), '1 to 31 Dec 2025');
    final december = (from: DateTime(2026, 12), to: DateTime(2026, 12, 31));
    expect(describePeriod(december, DateTime(2027)), '1 to 31 Dec');
  });
}
