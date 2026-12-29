import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/budget.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';

import '../support/app.dart';

/// Amounts here are in whole units, like the examples in the plan.
BudgetStatus _status(
  num limit, {
  List<Entry> entries = const [],
  List<Entry> pending = const [],
  List<Recurring> recurring = const [],
  bool setAside = false,
  DateTime? now,
  int year = 2026,
  int month = 12,
}) => BudgetStatus(
  Budget(
    id: 'x',
    limit: (limit * 1000).round(),
    categories: const {food: null, transport: null},
    setAside: setAside,
  ),
  year: year,
  month: month,
  now: now ?? testNow,
  entries: entries,
  pending: pending,
  recurring: recurring,
);

Recurring _bill(
  num amount,
  DateTime start, {
  String category = food,
  EntryType type = EntryType.expense,
  bool paused = false,
}) => Recurring(
  id: 'r',
  type: type,
  amount: (amount * 1000).round(),
  accountId: cash,
  categoryId: category,
  start: start,
  paused: paused,
);

void main() {
  test('shares what is left over the days left, counting today', () {
    // The example in the plan: 8 days are left on 24 December.
    final s = _status(
      1000,
      entries: [record(802)],
      now: DateTime(2026, 12, 24),
    );
    expect(s.daysLeft, 8);
    expect(s.left, 198000);
    expect(s.perDay, 24750);
    expect(s.exceeded, isFalse);
  });

  test('counts expenses in its categories and its month only', () {
    final s = _status(
      1000,
      entries: [
        record(10),
        record(20, category: transport),
        record(40, category: other),
        record(80, when: DateTime(2026, 11, 30, 23, 59)),
        record(160, when: DateTime(2027, 1, 1)),
        record(320, when: DateTime(2025, 12, 5)),
        record(640, type: EntryType.income, category: food),
        record(1280, type: EntryType.transfer),
      ],
    );
    expect(s.spent, 30000);
    expect(s.byCategory, {food: 10000, transport: 20000});
    expect(s.byDay, hasLength(31));
    expect(s.byDay[27], 30000);
    expect(s.byDay.fold(0, (a, b) => a + b), 30000);
    expect(s.evenShare, 1000000 ~/ 31);
  });

  test('is exceeded above the limit, not at it', () {
    final at = _status(1000, entries: [record(1000)]);
    expect(at.exceeded, isFalse);
    expect(at.perDay, 0);
    final over = _status(1000, entries: [record(1150)]);
    expect(over.exceeded, isTrue);
    expect(over.left, -150000);
    expect(over.perDay, 0);
  });

  test('knows the days left in every month', () {
    int days(int year, int month) =>
        _status(1, year: year, month: month).daysLeft;
    expect(days(2026, 12), 4);
    expect(days(2026, 11), 0);
    expect(days(2025, 12), 0);
    expect(days(2027, 1), 31);
    expect(days(2028, 2), 29);
    expect(_status(1, now: DateTime(2026, 12, 31, 23)).daysLeft, 1);
  });

  test('sets aside the bills that are still to come', () {
    final recurring = [
      _bill(100, DateTime(2026, 11, 30)),
      _bill(1, DateTime(2026, 12, 28)),
      _bill(2, DateTime(2026, 12, 1)),
      _bill(4, DateTime(2027, 1, 1)),
      _bill(8, DateTime(2026, 12, 30), category: other),
      _bill(16, DateTime(2026, 12, 30), type: EntryType.income),
      _bill(32, DateTime(2026, 12, 30), paused: true),
    ];
    final pending = [record(50), record(3, category: other)];
    final s = _status(
      1000,
      setAside: true,
      pending: pending,
      recurring: recurring,
    );
    expect(s.bills, 150000);
    expect(s.perDay, 850000 ~/ 4);
    expect(s.left, 1000000);
    final off = _status(1000, pending: pending, recurring: recurring);
    expect(off.bills, 0);
    expect(off.perDay, 250000);
    // Bills larger than what is left leave nothing, but exceed nothing yet.
    final none = _status(
      120,
      setAside: true,
      pending: pending,
      recurring: recurring,
    );
    expect(none.perDay, 0);
    expect(none.exceeded, isFalse);
  });

  test('sets aside every bill of a month still to come', () {
    final s = _status(
      1000,
      month: 1,
      year: 2027,
      setAside: true,
      recurring: [_bill(100, DateTime(2026, 12, 1))],
    );
    expect(s.bills, 100000);
  });

  test('strains from three quarters of an even share down to one quarter', () {
    // 31 a day would be even, with 4 days left.
    double at(double share) =>
        _status(31 * 31, entries: [record(31 * 31 - 4 * 31 * share)]).strain;
    expect(at(1), 0);
    expect(at(0.76), 0);
    expect(at(0.5), closeTo(0.5, 0.01));
    expect(at(0.25), closeTo(1, 0.01));
    expect(at(0), 1);
    expect(_status(100, entries: [record(100)], month: 11).strain, 0);
  });

  test('reaches a step at 80% and at 100%', () {
    int at(num spent) => _status(1000, entries: [record(spent)]).step;
    expect(at(799.99), 0);
    expect(at(800), 80);
    expect(at(999.99), 80);
    expect(at(1000), 100);
    expect(at(5000), 100);
  });

  test('a template makes a plain budget for a month', () {
    const template = Budget(
      id: 't',
      name: 'Normal',
      limit: 5,
      categories: {food: 3},
      setAside: true,
      automatic: true,
    );
    final b = template.forMonth('2026-12');
    expect(b.id, '2026-12');
    expect(b.isTemplate, isFalse);
    expect(b.automatic, isFalse);
    expect(b.limit, 5);
    expect(b.categories, {food: 3});
    expect(b.setAside, isTrue);
    expect(budgetId(DateTime(2027, 1, 31)), '2027-01');
  });
}
