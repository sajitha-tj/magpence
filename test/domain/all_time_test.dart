import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/all_time.dart';
import 'package:magpence/domain/entry.dart';

import '../support/app.dart';

void main() {
  final now = DateTime(2026, 12, 28, 13);
  Entry spent(num rupees, int year, int month, [int day = 5]) =>
      record(rupees, when: DateTime(year, month, day));
  Entry earned(num rupees, int year, int month) =>
      record(rupees, type: EntryType.income, when: DateTime(year, month, 5));

  group('money over time', () {
    MoneyOverTime money(List<Entry> entries, num have) =>
        MoneyOverTime(entries, have: (have * 1000).round(), now: now);

    test('goes by day at first, and ends at what there is now', () {
      final m = money([
        spent(10, 2026, 12, 26),
        spent(5, 2026, 12, 28),
        record(99, type: EntryType.transfer, to: 'x'),
      ], 85);
      expect(m.byDay, isTrue);
      expect(m.amounts, [100000, 90000, 90000, 85000]);
      expect(m.change, -15000);
      expect(m.marks, [(0, '26 Dec'), (3, '28 Dec')]);
    });

    test('goes by month later, and marks the years', () {
      final m = money([earned(50, 2025, 11), spent(20, 2026, 2)], 30);
      expect(m.byDay, isFalse);
      expect(m.amounts, hasLength(15));
      expect(m.amounts.take(5), [0, 50000, 50000, 50000, 30000]);
      expect(m.amounts.last, 30000);
      expect(m.marks, [(0, '2025'), (2, '2026')]);
    });

    test('names the months within one year', () {
      final m = money([spent(1, 2026, 3)], 0);
      expect(m.marks, [(0, 'Mar 2026'), (10, 'Dec 2026')]);
    });

    test('counts records that are dated ahead, as the accounts do', () {
      final m = money([spent(10, 2026, 12, 27), spent(40, 2027, 3)], 50);
      expect(m.amounts, [100000, 90000, 50000]);
    });

    test('has a line on the first day too', () {
      final m = money([record(5, when: now)], 0);
      expect(m.amounts, [5000, 0]);
      expect(m.marks, [(1, '28 Dec')]);
    });
  });

  group('usual months', () {
    test('are averages over the years, and count empty months', () {
      final u = UsualMonths([
        spent(100, 2024, 4),
        spent(200, 2025, 4),
        spent(90, 2025, 6),
        earned(9999, 2025, 7),
      ], now: now);
      expect(u.averages[3], 100000);
      expect(u.averages[5], 30000);
      expect(u.averages[6], 0);
      expect((u.years[2], u.years[3], u.years[11]), (2, 3, 2));
      expect(u.highest, 3);
      expect(u.basis, 'An average of 2 to 3 years for each month');
      expect(u.summary, 'You usually spend the most in April');
    });

    test('leave out this month where there is another one', () {
      final u = UsualMonths([
        spent(500, 2025, 12),
        spent(20, 2026, 12),
      ], now: now);
      expect(u.averages[11], 500000);
      expect(u.years[11], 1);
      expect(u.basis, isNull);
      expect(u.summary, 'You spent the most in December');
    });

    test('name two months once there are enough', () {
      final u = UsualMonths([
        for (var month = 1; month <= 12; month++) spent(month, 2025, month),
        spent(40, 2026, 4),
      ], now: now);
      expect(u.summary, 'You usually spend the most in April and December');
    });

    test('of one category count from the first record of all', () {
      final u = UsualMonths(
        [
          record(80, category: transport, when: DateTime(2025, 4, 5)),
          spent(60, 2026, 4),
        ],
        now: now,
        categoryId: food,
      );
      expect(u.averages[3], 30000);
    });

    test('say so when there is only one month', () {
      final u = UsualMonths([spent(3, 2026, 12)], now: now);
      expect(u.summary, startsWith('Only December has records so far.'));
      expect(u.averages[11], 3000);
      expect(
        UsualMonths([spent(3, 2026, 10)], now: now, categoryId: 'x').summary,
        'Nothing spent on this so far',
      );
    });
  });

  group('highlights', () {
    test('need three whole months', () {
      expect(Highlights.of([spent(1, 2026, 10)], now), isNull);
      expect(Highlights.of([spent(1, 2026, 9)], now), isNotNull);
    });

    test('name the most expensive month, the best one and the average', () {
      final h = Highlights.of([
        spent(300, 2025, 12),
        earned(500, 2025, 12),
        earned(400, 2026, 2),
        spent(100, 2026, 2),
        spent(200, 2026, 12),
        earned(9000, 2026, 12),
        spent(9000, 2027, 1),
      ], now)!;
      expect(h.expensive, ('December 2025', 300000));
      // This month saved more, but it isn't over.
      expect(h.best, ('February 2026', 300000));
      expect(h.months, 12);
      expect(h.usual, 33333);
    });

    test('can name this month as the most expensive one', () {
      final h = Highlights.of([spent(1, 2026, 8), spent(9, 2026, 12)], now)!;
      expect(h.expensive, ('December 2026', 9000));
      expect(h.best, isNull);
    });
  });
}
