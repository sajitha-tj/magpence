import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/entry_filter.dart';

import '../support/app.dart';

void main() {
  final pay = record(500, type: EntryType.income);
  final lunch = record(200, note: 'Lunch', tags: ['work']);
  final taxi = record(50, category: transport, note: 'Taxi', account: 'card');
  final move = record(1000, type: EntryType.transfer, to: 'bank');
  final all = [pay, lunch, taxi, move];

  test('income, expenses and transfers change a balance', () {
    expect(pay.effectOn(cash), 500000);
    expect(lunch.effectOn(cash), -200000);
    expect(move.effectOn(cash), -1000000);
    expect(move.effectOn('bank'), 1000000);
    expect(lunch.effectOn('bank'), 0);
  });

  test('totals leave transfers out', () {
    final totals = Totals.of(all);
    expect(totals.income, 500000);
    expect(totals.expense, 250000);
    expect(totals.net, 250000);
  });

  test('adds up each category, the largest first', () {
    final more = [...all, record(75, category: transport)];
    final sums = totalsByCategory(more, EntryType.expense);
    expect(
      {for (final s in sums) s.key: s.value},
      {food: 200000, transport: 125000},
    );
    expect(sums.first.key, food);
    expect(totalsByCategory(more, EntryType.income).single.key, salary);
  });

  group('filters', () {
    List<Entry> found(EntryFilter filter) =>
        all.where((e) => filter.matches(e, (e) => e.note)).toList();

    test('by nothing, which finds everything', () {
      expect(found(const EntryFilter()), all);
    });
    test('by words, in any mix of capitals', () {
      expect(found(const EntryFilter(text: ' LUN ')), [lunch]);
    });
    test('by type', () {
      expect(found(const EntryFilter(type: EntryType.expense)), [lunch, taxi]);
    });
    test('by account, on either side of a transfer', () {
      expect(found(const EntryFilter(accountId: 'bank')), [move]);
      expect(found(const EntryFilter(accountId: 'card')), [taxi]);
    });
    test('by category', () {
      expect(found(const EntryFilter(categoryId: transport)), [taxi]);
    });
    test('by tag', () {
      expect(found(const EntryFilter(tagId: 'work')), [lunch]);
    });
    test('by amount, both ends included', () {
      expect(found(const EntryFilter(minAmount: 200000, maxAmount: 500000)), [
        pay,
        lunch,
      ]);
    });
    test('by several things at once', () {
      const filter = EntryFilter(type: EntryType.expense, accountId: cash);
      expect(found(filter), [lunch]);
    });
    test('and keeps the rest when the words or the type change', () {
      const filter = EntryFilter(categoryId: food, minAmount: 1);
      final changed = filter.withText('x').withType(EntryType.expense);
      expect(changed.categoryId, food);
      expect(changed.minAmount, 1);
      expect(changed.text, 'x');
      expect(changed.type, EntryType.expense);
      expect(changed.sheetCount, 2);
    });
  });

  test('adds up the spending of each day of a month', () {
    final days = spendingByDay([
      record(10, when: DateTime(2026, 2, 1)),
      record(5, when: DateTime(2026, 2, 28, 23, 59)),
      record(7, when: DateTime(2026, 2, 28)),
      record(99, when: DateTime(2026, 2, 3), type: EntryType.income),
      record(99, when: DateTime(2026, 2, 4), type: EntryType.transfer),
      record(99, when: DateTime(2026, 3, 1)),
      record(99, when: DateTime(2025, 2, 1)),
    ], DateTime(2026, 2, 14));
    expect(days, hasLength(28));
    expect(days.first, 10000);
    expect(days.last, 12000);
    expect(days.reduce((a, b) => a + b), 22000);
  });
}
