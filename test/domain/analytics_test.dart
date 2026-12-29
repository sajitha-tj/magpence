import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/analytics.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/period.dart';

import '../support/app.dart';

void main() {
  const december = Period(PeriodMode.month, 2026, 12);
  Analysis analyse(Period p, DateTime now, List<Entry> entries) =>
      Analysis(p, now: now, entries: entries);

  group('is overspent for sure', () {
    final now = DateTime(2026, 12, 31, 23);
    Entry spent(DateTime when) => record(10, when: when);
    bool sure(Period p, List<Entry> entries, [DateTime? at]) =>
        analyse(p, at ?? now, entries).isOverspentForSure;

    test('in a month once it is over', () {
      final entries = [spent(DateTime(2026, 12, 3))];
      expect(sure(december, entries), isFalse);
      expect(sure(december, entries, DateTime(2027)), isTrue);
      final even = [
        ...entries,
        record(10, type: EntryType.income, when: DateTime(2026, 12, 4)),
      ];
      expect(sure(december, even, DateTime(2027)), isFalse);
      expect(sure(december, [], DateTime(2027)), isFalse);
    });

    test('in a year or all time with two months of records', () {
      for (final (first, last, expected) in [
        (DateTime(2026, 11), DateTime(2026, 12, 30, 23), false),
        (DateTime(2026, 11, 1, 23), DateTime(2026, 12, 31), true),
        (DateTime(2026, 6, 10), DateTime(2026, 8, 8), false),
        (DateTime(2026, 6, 10), DateTime(2026, 8, 9), true),
        (DateTime(2026, 12, 3), DateTime(2026, 12, 3), false),
      ]) {
        for (final mode in [PeriodMode.year, PeriodMode.all]) {
          expect(
            sure(Period(mode, 2026, 12), [spent(last), spent(first)]),
            expected,
            reason: '$mode, $first to $last',
          );
        }
      }
    });

    test('counts only the records of that year', () {
      final entries = [spent(DateTime(2025, 3)), spent(DateTime(2026, 12, 3))];
      expect(sure(const Period(PeriodMode.year, 2026, 12), entries), isFalse);
      expect(sure(const Period(PeriodMode.all, 2026, 12), entries), isTrue);
    });

    test('with two months that end in a short February', () {
      const all = Period(PeriodMode.all, 2026, 12);
      final first = spent(DateTime(2025, 12, 31));
      expect(sure(all, [first, spent(DateTime(2026, 2, 26))]), isFalse);
      expect(sure(all, [first, spent(DateTime(2026, 2, 27))]), isTrue);
    });
  });

  group('a month that is not over', () {
    final now = DateTime(2026, 12, 29, 15);

    test('is compared with the same days of the month before', () {
      final a = analyse(december, now, [
        record(100, when: DateTime(2026, 12, 3)),
        record(500, type: EntryType.income, when: DateTime(2026, 12, 1)),
        record(900, type: EntryType.transfer, to: 'x', when: now),
        record(70, when: DateTime(2026, 11, 29, 23, 59)),
        record(5000, when: DateTime(2026, 11, 30)),
        record(8, when: DateTime(2025, 12, 3)),
      ]);
      expect(a.totals.expense, 100000);
      expect(a.totals.income, 500000);
      expect(a.entries, hasLength(2));
      expect(a.totalsBefore.expense, 70000);
      expect(a.comparedWith, 'Compared with 1 to 29 November');
      expect(a.timeBefore, 'by 29 November');
    });

    test('has nothing to compare with when those days are empty', () {
      final a = analyse(december, now, [
        record(1, when: now),
        record(5000, when: DateTime(2026, 11, 30)),
      ]);
      expect(a.canCompare, isFalse);
      expect(a.comparedWith, isNull);
    });

    test('is compared with all of a shorter month once that is over', () {
      final last = [record(5, when: DateTime(2026, 11, 30))];
      final a = analyse(december, DateTime(2026, 12, 30), last);
      expect(a.canCompare, isTrue);
      expect(a.comparedWith, 'Compared with November');
      expect(a.timeBefore, 'in November');
      const march = Period(PeriodMode.month, 2026, 3);
      expect(analyse(march, DateTime(2026, 3, 28), []).isPartial, isFalse);
      expect(analyse(march, DateTime(2026, 3, 27), []).isPartial, isTrue);
    });

    test('says so on its first day', () {
      final a = analyse(december, DateTime(2026, 12), [
        record(5, when: DateTime(2026, 11, 1, 20)),
      ]);
      expect(a.comparedWith, 'Compared with 1 November');
    });
  });

  test('a past month is compared with all of the one before', () {
    const january = Period(PeriodMode.month, 2026, 1);
    final a = analyse(january, DateTime(2026, 12, 3), [
      record(5, when: DateTime(2025, 12, 31)),
    ]);
    expect(a.totalsBefore.expense, 5000);
    expect(a.comparedWith, 'Compared with December 2025');
  });

  test('a year is compared up to the same date', () {
    const year = Period(PeriodMode.year, 2026, 12);
    final entries = [
      record(1, when: DateTime(2025, 6, 30)),
      record(2, when: DateTime(2025, 12, 29, 23)),
      record(4, when: DateTime(2025, 12, 30)),
    ];
    final a = analyse(year, DateTime(2026, 12, 29), entries);
    expect(a.totalsBefore.expense, 3000);
    expect(a.comparedWith, 'Compared with 2025, up to 29 December');
    expect(a.timeBefore, 'by 29 December 2025');
    final over = analyse(year, DateTime(2027), entries);
    expect(over.totalsBefore.expense, 7000);
    expect(over.comparedWith, 'Compared with 2025');
  });

  test('days are coloured by quarters', () {
    expect(dayLevels([0, 0]), [0, 0]);
    expect(dayLevels([0, 7]), [0, 4]);
    expect(dayLevels([5, 5, 5]), [4, 4, 4]);
    expect(dayLevels([10, 0, 90000, 20, 30]), [1, 0, 4, 2, 3]);
  });

  test('months are added up, and the bad ones named', () {
    final months = totalsByMonth([
      record(10, when: DateTime(2026, 6, 2)),
      record(4, type: EntryType.income, when: DateTime(2026, 6, 30)),
      record(9, when: DateTime(2025, 6, 2)),
    ], 2026);
    expect(months, hasLength(12));
    expect(months[5].net, -6000);
    expect(overspentIn(months), 'You overspent in June only');
    List<Totals> bad(int n) => [
      for (var i = 0; i < 12; i++) Totals(1, i < n ? 2 : 0),
    ];
    expect(overspentIn(bad(0)), 'You didn’t overspend in any month');
    expect(overspentIn(bad(2)), 'You overspent in January and February');
    expect(overspentIn(bad(3)), 'You overspent in January, February and March');
    expect(overspentIn(bad(4)), 'You overspent in 4 months');
  });

  test('tags add up expenses only', () {
    final sums = spendingByTag([
      record(5, tags: ['a', 'b']),
      record(9, tags: ['b']),
      record(100, type: EntryType.income, tags: ['a']),
    ]);
    expect(
      [for (final s in sums) (s.key, s.value)],
      [('b', 14000), ('a', 5000)],
    );
  });

  group('a trend', () {
    final now = DateTime(2026, 12, 29);

    test('averages from the first record to this month', () {
      final t = Trend(
        december,
        food,
        now: now,
        entries: [
          record(1, category: transport, when: DateTime(2026, 9, 9)),
          record(30, when: DateTime(2026, 10, 9)),
          record(10, when: DateTime(2026, 12, 9)),
        ],
      );
      expect(t.month(0), DateTime(2026));
      expect(t.amounts[9], 30000);
      expect((t.from, t.until), (8, 12));
      expect(t.average, 10000);
    });

    test('crosses the new year, and stops at today', () {
      final entries = [
        record(5, when: DateTime(2025, 1, 9)),
        record(7, when: DateTime(2026, 2, 9)),
      ];
      final t = Trend(
        const Period(PeriodMode.month, 2026, 3),
        food,
        now: now,
        entries: entries,
      );
      expect(t.month(0), DateTime(2025, 4));
      expect(t.amounts[10], 7000);
      expect(t.count, 12);
      final year = Trend(
        const Period(PeriodMode.year, 2026, 3),
        food,
        now: DateTime(2026, 5, 2),
        entries: entries,
      );
      expect((year.from, year.until), (0, 5));
      expect(year.average, 1400);
    });

    test('is empty without records', () {
      final t = Trend(december, food, now: now, entries: const []);
      expect((t.count, t.average), (0, 0));
    });
  });

  test('large averages lose their cents', () {
    expect(roundAverage(1616896), 1617000);
    expect(roundAverage(12340), 12340);
  });
}
