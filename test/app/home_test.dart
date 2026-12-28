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
    await app.seesIn('This month', 'Rs 700 saved');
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
    await app.seesIn('This month', 'Rs 300 lost');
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

  for (final (what, open) in <(String, Future<void> Function(AppDriver))>[
    ('the search button', (app) => app.button('Search transactions')),
    ('"See all"', (app) => app.tap('See all')),
  ]) {
    appTest('$what opens this month without filters', (app) async {
      await app.save([
        record(1, note: 'Tea'),
        record(2, note: 'Taxi', category: transport),
        record(3, note: 'Old', when: DateTime(2026, 11, 2)),
      ]);
      // Leaves a filter and another month behind first.
      await app.tab('Transactions');
      await app.type('Search notes and tags', 'taxi');
      await app.button('Earlier');
      await app.tab('Home');

      await open(app);
      app.sees('December 2026');
      app.sees('Tea');
      app.sees('Taxi');
      app.doesNotSee('Old');
    });
  }

  appTest('shows the tags of a record', (app) async {
    final tag = await app.store.addTag('trip');
    await app.save([
      record(1, note: 'Tea', tags: [tag]),
    ]);
    await app.seesIn('Recent transactions', 'Food, Cash, #trip');
  });

  appTest('shows the spending of this month, day by day', (app) async {
    app.sees('December spending');
    app.sees('Nothing spent today');
    await app.save([
      record(300),
      record(50, when: DateTime(2026, 12, 28, 8)),
      record(900, when: DateTime(2026, 12, 3)),
      record(5000, when: DateTime(2026, 11, 28)),
      record(7000, type: EntryType.income),
    ]);
    await app.seesIn('December spending', 'Rs 1,250');
    await app.seesIn('December spending', 'Rs 350 of it today');
    await app.seesIn('December spending', '31 Dec');
    expect(
      find.bySemanticsLabel(
        'Spending on each day. The highest is Rs 900 on 3 December.',
      ),
      findsOneWidget,
    );
  });

  appTest('shows the five largest categories', (app) async {
    final ids = [
      for (final c in app.store.activeCategories(EntryType.expense)) c.id,
    ];
    await app.save([
      for (var i = 0; i < 6; i++) record(100 + i, category: ids[i]),
    ]);
    await app.seesIn('Categories this month', 'Rs 105');
    await app.seesIn('Categories this month', 'Rs 101');
    app.doesNotSee('Rs 100');
  });
}
