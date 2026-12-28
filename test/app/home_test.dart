import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';

import '../support/app.dart';

void main() {
  appTest('says so when there is nothing yet', (app) async {
    app.sees('Monday, 28 December');
    app.sees('Nothing recorded yet');
  });

  appTest('adds up this month, this year and all time', (app) async {
    await app.save([
      record(1000, type: EntryType.income),
      record(300),
      record(40, when: DateTime(2026, 11, 30, 23, 59)),
      record(500, type: EntryType.income, when: DateTime(2025, 12, 28)),
      record(2000, when: DateTime(2025, 6, 1)),
    ]);
    app.doesNotSee('Nothing recorded yet');
    await app.seesIn('This month', 'Rs 700');
    await app.seesIn('This month', 'saved');
    await app.seesIn('This month', 'Rs 1,000');
    await app.seesIn('This month', 'Rs 300');
    await app.seesIn('2026', 'Rs 660 saved');
    await app.seesIn('2026', 'Income Rs 1,000');
    await app.seesIn('2026', 'Expenses Rs 340');
    await app.seesIn('All time', 'Rs 840 lost');
    await app.seesIn('All time', 'Income Rs 1,500');
    await app.seesIn('All time', 'Expenses Rs 2,340');
  });

  appTest('says when more went out than came in', (app) async {
    await app.save([record(300)]);
    await app.seesIn('This month', 'spent more than you earned');
  });

  appTest('shows each balance, and a total without archived accounts', (
    app,
  ) async {
    await app.store.saveAccount(
      name: 'Bank',
      icon: 'bank',
      openingBalance: 500000,
    );
    await app.store.saveAccount(
      name: 'Old card',
      icon: 'card',
      openingBalance: 9000000,
    );
    await app.store.setAccountArchived(app.store.accounts.last.id, true);
    await app.save([record(100)]);
    await app.seesIn('Accounts', 'Rs 400');
    await app.seesIn('Accounts', '−Rs 100');
    await app.seesIn('Accounts', 'Rs 500');
    app.doesNotSee('Old card');
  });

  appTest('opens a category of this month', (app) async {
    await app.save([
      record(300, note: 'Lunch'),
      record(100, category: transport, note: 'Taxi'),
      record(900, category: other, when: DateTime(2026, 11, 2)),
    ]);
    await app.seesIn('Categories this month', 'Rs 300');
    await app.seesIn('Categories this month', 'Rs 100');
    app.doesNotSee('Rs 900');
    await app.tap('Transport');
    app.sees('December 2026');
    app.sees('Taxi');
    app.doesNotSee('Lunch');
  });

  appTest('shows the five latest records, and opens one', (app) async {
    await app.save([
      for (var day = 1; day <= 6; day++)
        record(day, note: 'Day $day', when: DateTime(2026, 12, day)),
    ]);
    await app.scrollTo(find.text('Day 2'));
    app.doesNotSee('Day 1');
    await app.tap('Day 6');
    app.sees('Edit transaction');
    app.sees('Rs 6');
  });
}
