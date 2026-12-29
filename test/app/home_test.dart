import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/ui/home_screen.dart';
import 'package:magpence/ui/theme.dart';
import 'package:magpence/ui/widgets.dart';
import 'package:material_ui/material_ui.dart';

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
    Color? net(String text) =>
        app.tester.widget<Text>(find.text(text).first).style!.color;
    final p = app.tester.element(find.text('This month')).colors;
    expect(net('Rs 300 lost'), netColor(p, -1));
    await app.save([record(500, type: EntryType.income)]);
    expect(net('Rs 200 saved'), netColor(p, 1));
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

  appTest('shows the balance of a single account only once', (app) async {
    await app.save([record(100)]);
    final card = find.ancestor(
      of: find.text('Accounts'),
      matching: find.byType(Panel),
    );
    Finder inCard(String text) =>
        find.descendant(of: card, matching: find.text(text));
    await app.scrollTo(find.text('Accounts'));
    expect(inCard('−Rs 100'), findsOneWidget);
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
    app.sees('Sunday, 6 December 2026, 12:00 AM');
    app.sees('−Rs 6');
    await app.tap(find.widgetWithText(FilledButton, 'Edit'));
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

  appTest('puts income and expenses under their own names', (app) async {
    await app.save([record(1000, type: EntryType.income), record(300)]);
    final c = app.tester.element(find.text('This month')).colors;
    for (final (label, amount, color) in [
      ('Income', 'Rs 1,000', c.income),
      ('Expenses', 'Rs 300', c.expense),
    ]) {
      final side = find
          .ancestor(of: find.text(label), matching: find.byType(Column))
          .first;
      final text = find.descendant(of: side, matching: find.text(amount));
      expect(text, findsOneWidget, reason: label);
      expect(app.tester.widget<Text>(text).style!.color, color);
    }
  });

  appTest('draws each day as tall as its spending, with today in gold', (
    app,
  ) async {
    final bank = await app.addAccount('Bank');
    await app.save([
      record(400, when: DateTime(2026, 12, 3)),
      record(100, when: DateTime(2026, 12, 10)),
      record(200),
      // Moving money is not spending.
      record(
        9000,
        type: EntryType.transfer,
        to: bank,
        when: DateTime(2026, 12, 20),
      ),
    ]);
    await app.seesIn('December spending', 'Rs 700');
    await app.seesIn('December spending', 'Rs 200 of it today');
    final chart = find.byWidgetPredicate(
      (w) =>
          w is Semantics &&
          (w.properties.label ?? '').startsWith('Spending on each day'),
    );
    final bars = find.descendant(of: chart, matching: find.byType(Container));
    expect(bars, findsNWidgets(31));
    double height(int day) => app.tester.getSize(bars.at(day - 1)).height;
    // Every day with spending starts at 8, and the highest reaches 40.
    expect(height(3), 40);
    expect(height(10), 16);
    expect(height(28), 24);
    expect(height(20), 5);
    final gold = app.tester.element(chart).colors.gold;
    final golden = [
      for (final (i, e) in bars.evaluate().indexed)
        if (((e.widget as Container).decoration! as BoxDecoration).color ==
            gold)
          i + 1,
    ];
    expect(golden, [28]);
  });
}
