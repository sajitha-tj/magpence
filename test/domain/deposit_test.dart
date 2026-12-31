import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/currencies.dart';
import 'package:magpence/domain/interest.dart';

/// The periods and the dates of fixed deposits.
void main() {
  Interest deposit(
    DateTime start,
    DateTime end, {
    int months = 1,
    DateTime? since,
    DateTime? done,
  }) => Interest(
    rate: 5000,
    months: months,
    since: since ?? start,
    doneUntil: done,
    term: (start: start, end: end),
  );
  final year = deposit(DateTime(2026, 9, 15), DateTime(2027, 9, 15));

  List<String> ended(Interest i, DateTime today) => [
    for (final p in i.ended(today))
      '${dayText(p.from)} to ${dayText(p.to)}, ${daysIn(p)}',
  ];

  test('the length of a deposit goes both ways', () {
    for (final (start, end, months, days, text) in [
      (DateTime(2026, 9, 15), DateTime(2027, 9, 15), 12, 0, '12 months'),
      (
        DateTime(2026, 9, 15),
        DateTime(2027, 9, 20),
        12,
        5,
        '12 months, 5 days',
      ),
      (DateTime(2026, 9, 15), DateTime(2026, 9, 16), 0, 1, '1 day'),
      (DateTime(2026, 1, 31), DateTime(2026, 2, 28), 1, 0, '1 month'),
      (DateTime(2026, 1, 31), DateTime(2026, 3, 30), 1, 30, '1 month, 30 days'),
      (DateTime(2028, 2, 29), DateTime(2029, 2, 28), 12, 0, '12 months'),
      (DateTime(2027, 2, 28), DateTime(2028, 2, 29), 12, 1, '12 months, 1 day'),
    ]) {
      final length = lengthOf((start: start, end: end));
      expect(length, (months: months, days: days));
      expect(describeLength(length), text);
      expect(endOf(start, length), end);
    }
  });

  test('only dates in their order, up to 50 years apart, are a deposit', () {
    final start = DateTime(2026, 9, 15);
    expect(isTerm(start, start), isFalse);
    expect(isTerm(start, DateTime(2026, 9, 14)), isFalse);
    expect(isTerm(start, DateTime(2026, 9, 16)), isTrue);
    expect(isTerm(start, DateTime(2076, 9, 15)), isTrue);
    expect(isTerm(start, DateTime(2076, 9, 16)), isFalse);
  });

  test('a period runs up to the day before interest is added', () {
    expect(ended(year, DateTime(2026, 10, 14)), isEmpty);
    expect(ended(year, DateTime(2026, 10, 15)), [
      '15 Sep 2026 to 14 Oct 2026, 30',
    ]);
    final all = ended(year, DateTime(2027, 12, 1));
    expect(all, hasLength(12));
    expect(all.last, '15 Aug 2027 to 14 Sep 2027, 31');
    expect(year.hasMatured(DateTime(2027, 9, 14)), isFalse);
    expect(year.hasMatured(DateTime(2027, 9, 15)), isTrue);
    expect(year.currentOrNull(DateTime(2027, 9, 15)), isNull);
    expect(year.currentOrNull(DateTime(2026, 9, 14)), isNull);
  });

  test('a start on the 31st does not drift', () {
    final i = deposit(DateTime(2027, 12, 31), DateTime(2028, 5, 31));
    expect(ended(i, DateTime(2028, 6)), [
      '31 Dec 2027 to 30 Jan 2028, 31',
      '31 Jan 2028 to 28 Feb 2028, 29',
      '29 Feb 2028 to 30 Mar 2028, 31',
      '31 Mar 2028 to 29 Apr 2028, 30',
      '30 Apr 2028 to 30 May 2028, 31',
    ]);
  });

  test('the last period can be shorter, and at the end there is one', () {
    final start = DateTime(2026, 9, 15), end = DateTime(2027, 1, 20);
    expect(ended(deposit(start, end, months: 3), DateTime(2027, 2)), [
      '15 Sep 2026 to 14 Dec 2026, 91',
      '15 Dec 2026 to 19 Jan 2027, 36',
    ]);
    expect(ended(deposit(start, end, months: 0), DateTime(2027, 2)), [
      '15 Sep 2026 to 19 Jan 2027, 127',
    ]);
    expect(ended(deposit(start, end, months: 0), DateTime(2027, 1, 19)), []);
  });

  test('one that is turned on late begins with the period of that day', () {
    final i = deposit(
      DateTime(2026, 9, 15),
      DateTime(2027, 9, 15),
      since: DateTime(2026, 12, 28),
    );
    expect(ended(i, DateTime(2027, 2, 20)), [
      '15 Dec 2026 to 14 Jan 2027, 31',
      '15 Jan 2027 to 14 Feb 2027, 31',
    ]);
  });

  test('every day of a deposit is in one period, whatever its dates', () {
    for (final months in depositMonths.keys) {
      for (var n = 0; n < 60; n++) {
        final start = DateTime(2027, 12, 1 + n);
        final end = DateTime(2027, 12, 2 + n + n * 17);
        final i = deposit(start, end, months: months);
        var next = start;
        for (final p in i.ended(DateTime(end.year, end.month, end.day))) {
          expect(p.from, next);
          expect(p.to.isBefore(p.from), isFalse);
          next = DateTime(p.to.year, p.to.month, p.to.day + 1);
        }
        expect(next, end, reason: '$months months, $n');
      }
    }
  });

  group('What changes between savings and a deposit', () {
    final today = DateTime(2027, 1, 20);

    test('goes on after the last day that was dealt with', () {
      final savings = Interest(
        rate: 4000,
        since: DateTime(2026, 10, 5),
        doneUntil: DateTime(2026, 12, 31),
      );
      final now = deposit(
        DateTime(2026, 9, 15),
        DateTime(2027, 9, 15),
      ).following(savings, today, wereOn: true);
      expect(ended(now, today), ['1 Jan 2027 to 14 Jan 2027, 14']);
      final back = Interest(
        rate: 4000,
        since: today,
      ).following(now.withDone(DateTime(2027, 1, 14)), today, wereOn: true);
      expect(ended(back, DateTime(2027, 2)), [
        '15 Jan 2027 to 31 Jan 2027, 17',
      ]);
    });

    test('keeps the days of savings before the deposit starts', () {
      final savings = Interest(rate: 4000, since: DateTime(2027, 1, 5));
      final now = deposit(
        DateTime(2027, 2, 10),
        DateTime(2027, 8, 10),
      ).following(savings, today, wereOn: true);
      expect(ended(now, DateTime(2027, 3, 10)), [
        '1 Jan 2027 to 31 Jan 2027, 31',
        '1 Feb 2027 to 9 Feb 2027, 9',
        '10 Feb 2027 to 9 Mar 2027, 28',
      ]);
    });

    test('starts again without the days in between', () {
      final was = year.withDone(DateTime(2027, 9, 14));
      DateTime on(int day) => DateTime(2027, 10, day);
      final same = deposit(
        DateTime(2027, 9, 15),
        DateTime(2028, 9, 15),
      ).following(was, on(20), wereOn: true);
      expect(ended(same, on(20)), ['15 Sep 2027 to 14 Oct 2027, 30']);
      final later = deposit(
        on(1),
        DateTime(2028, 10, 1),
      ).following(was, on(20), wereOn: true);
      expect(ended(later, DateTime(2027, 11)), [
        '1 Oct 2027 to 31 Oct 2027, 31',
      ]);
    });

    test('asks for nothing from before it was turned on', () {
      final now = deposit(
        DateTime(2026, 9, 15),
        DateTime(2027, 9, 15),
      ).following(null, today, wereOn: false);
      expect(ended(now, today), isEmpty);
      expect(now.currentOrNull(today)!.from, DateTime(2027, 1, 15));
    });
  });

  group('Earlier choices', () {
    final start = DateTime(2027, 9, 15);
    final again = Interest(
      rate: 3000,
      tax: 10000,
      since: start,
      term: (start: start, end: DateTime(2028, 9, 15)),
    ).following(year.withDone(DateTime(2027, 9, 14)), start, wereOn: true);

    test('hold for the days before the new ones', () {
      expect(again.at(DateTime(2027, 9, 14)).rate, 5000);
      expect(again.at(start).rate, 3000);
      final third = Interest(rate: 1000, since: start).following(
        again.withDone(DateTime(2028, 9, 14)),
        DateTime(2028, 9, 20),
        wereOn: true,
      );
      expect(
        [
          for (final d in [DateTime(2027), start, DateTime(2028, 9, 15)])
            third.at(d).rate,
        ],
        [5000, 3000, 1000],
      );
    });

    test('stay through a correction, and through text', () {
      final fixed = Interest(
        rate: 3500,
        since: start,
        term: again.term,
      ).following(again, start, wereOn: true);
      expect(fixed.at(start).rate, 3500);
      expect(fixed.at(DateTime(2027, 9)).rate, 5000);
      final read = parseEarlier(fixed.earlierText!)!;
      expect(read.until, start);
      expect(read.terms.term, year.term);
      expect(year.earlierText, isNull);
    });

    test('are set up ahead without losing the end of the old ones', () {
      final ahead = Interest(rate: 3000, since: start, term: again.term)
          .following(
            year.withDone(DateTime(2027, 8, 14)),
            DateTime(2027, 8, 20),
            wereOn: true,
          );
      expect(ended(ahead, DateTime(2027, 10, 15)), [
        '15 Aug 2027 to 14 Sep 2027, 31',
        '15 Sep 2027 to 14 Oct 2027, 30',
      ]);
      // A clock that is put right goes on with the old ones.
      expect(ahead.lastBefore(DateTime(2027, 7, 20)), DateTime(2027, 7, 14));
      expect(ahead.lastBefore(start), DateTime(2027, 9, 14));
    });

    test('go on until a start that is corrected', () {
      for (final (day, first) in [(17, '17'), (16, '16')]) {
        final later = Interest(
          rate: 3000,
          since: start,
          term: (start: DateTime(2027, 9, day), end: DateTime(2028, 9, day)),
        ).following(again, start, wereOn: true);
        // Between the two nothing is earned.
        expect(
          ended(later, DateTime(2027, 10, day)).single,
          startsWith('$first Sep 2027 to'),
        );
        expect(later.at(DateTime(2027, 9, 14)).rate, 5000);
      }
    });

    test('never grow without end', () {
      var i = year;
      for (var n = 0; n < 200; n++) {
        final day = DateTime(2030, 1, 1 + n);
        i = Interest(
          rate: 1000 + n,
          since: day,
        ).following(i.withDone(DateTime(2029, 12, 31 + n)), day, wereOn: false);
      }
      expect(parseEarlier(i.earlierText!), isNotNull);
    });

    test('that make no sense are nothing', () {
      final text = again.earlierText!;
      for (final odd in [
        '',
        'x',
        '{}',
        '[]',
        '[1]',
        text.replaceFirst('5000', '-1'),
        text.replaceFirst('"tax":0', '"tax":null'),
        text.replaceFirst('2026-09-15', 'soon'),
        text.replaceFirst('"end":"2027-09-15"', '"end":null'),
        '[${List.filled(51, text.substring(1, text.length - 1)).join(',')}]',
      ]) {
        expect(parseEarlier(odd), isNull, reason: odd);
      }
    });
  });

  test('dates that make no sense neither fail nor take long', () {
    for (final (start, end) in [
      (DateTime(1), DateTime(2)),
      (DateTime(1), DateTime(51)),
      (DateTime(9950), DateTime(9999, 12, 31)),
    ]) {
      for (final today in [DateTime(1970), DateTime(2027), DateTime(2100)]) {
        for (final done in [null, DateTime(1), DateTime(9999, 12, 31)]) {
          for (final months in depositMonths.keys) {
            final i = deposit(start, end, months: months, done: done);
            expect(i.ended(today).length, lessThanOrEqualTo(601));
            i
              ..currentOrNull(today)
              ..following(year, today, wereOn: true)
              ..doneBefore(today, null);
          }
        }
      }
    }
  });

  test('a year of the bank, down to the cent', () {
    final usd = currencyByCode('USD');
    final changes = [
      for (var n = 0; n < 12; n++)
        (when: DateTime(2026, 9 + n, 15), effect: 50000),
    ];
    var added = 0;
    final interest = <int>[];
    for (final p in year.ended(DateTime(2027, 9, 15))) {
      final net = InterestWork(
        year,
        p,
        usd,
        opening: added,
        changes: changes,
      ).net;
      interest.add(net ~/ 10);
      added += net;
    }
    expect(interest, [21, 43, 62, 85, 107, 116, 150, 167, 194, 209, 238, 261]);
    expect(600000 + added, 616530);
  });
}
