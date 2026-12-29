import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

void main() {
  appTest('lists one month at a time', (app) async {
    await app.save([
      record(1, note: 'Now'),
      record(2, note: 'Last month', when: DateTime(2026, 11, 30, 23, 59)),
      record(3, note: 'Last year', when: DateTime(2025, 12, 28)),
    ]);
    await app.tab('Transactions');
    app.sees('December 2026');
    app.sees('Now');
    app.doesNotSee('Last month');
    app.doesNotSee('Last year');

    await app.button('Earlier');
    app.sees('November 2026');
    app.sees('Last month');
    app.doesNotSee('Now');
    await app.button('Later');
    app.sees('Now');
  });

  appTest('switches to a year and to all time', (app) async {
    await app.save([
      record(1, note: 'Now'),
      record(2, note: 'Spring', when: DateTime(2026, 3, 1)),
      record(3, note: 'Last year', when: DateTime(2025, 12, 28)),
    ]);
    await app.tab('Transactions');
    await app.tap('Year');
    app.sees('Now');
    app.sees('Spring');
    app.doesNotSee('Last year');
    await app.button('Earlier');
    app.sees('2025');
    app.sees('Last year');
    app.doesNotSee('Spring');
    // The other one is the filter below it.
    await app.tap(find.text('All').first);
    expect(find.textContaining('Since '), findsOneWidget);
    app.sees('Now');
    app.sees('Spring');
    app.sees('Last year');
    app.sees('Sun 28 Dec 2025');
  });

  appTest('groups by day, with the total of each day', (app) async {
    await app.save([
      record(1000, type: EntryType.income),
      record(250),
      record(70, when: DateTime(2026, 12, 27, 8)),
      record(5, when: DateTime(2026, 12, 27, 23)),
    ]);
    await app.tab('Transactions');
    await app.seesIn('Today', '+750');
    await app.seesIn('Today', '+1,000');
    await app.seesIn('Today', '−250');
    await app.seesIn('Sun 27 Dec', '−75');
    app.sees('Income Rs 1,000');
    app.sees('Expenses Rs 325');
  });

  appTest('shows one type, and totals only what it shows', (app) async {
    await app.store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
    await app.save([
      record(1000, type: EntryType.income, note: 'Pay'),
      record(250, note: 'Lunch'),
      record(
        50,
        type: EntryType.transfer,
        to: app.store.accounts.last.id,
        note: 'Move',
      ),
    ]);
    await app.tab('Transactions');
    await app.tap('Transfers');
    app.sees('Move');
    app.sees('Cash to Bank');
    app.doesNotSee('Pay');
    app.sees('Expenses Rs 0');
    await app.tap('Income');
    app.sees('Pay');
    app.doesNotSee('Lunch');
    await app.tap('Expenses');
    app.sees('Lunch');
    app.doesNotSee('Move');
    app.sees('Income Rs 0');
    await app.tap(find.text('All').last);
    app.sees('Pay');
    app.sees('Lunch');
  });

  appTest('searches notes, categories and tags', (app) async {
    final tag = await app.store.addTag('office');
    await app.save([
      record(1, note: 'Noodles'),
      record(2, note: 'Taxi', category: transport, tags: [tag]),
    ]);
    await app.tab('Transactions');
    for (final words in ['nood', 'FOOD']) {
      await app.type('Search notes and tags', words);
      app.sees('Noodles');
      app.doesNotSee('Taxi');
    }
    await app.type('Search notes and tags', 'office');
    app.sees('Taxi');
    app.doesNotSee('Noodles');
    await app.type('Search notes and tags', 'zzz');
    app.sees('Nothing matches');
  });

  appTest('filters by account, category, tag and amount', (app) async {
    await app.store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
    final bank = app.store.accounts.last.id;
    final tag = await app.store.addTag('office');
    await app.save([
      record(10, note: 'Tea'),
      record(20, note: 'Lunch', account: bank),
      record(30, note: 'Taxi', category: transport, tags: [tag]),
    ]);
    Future<void> pick(String field, String option) async {
      await app.button('Filter');
      await app.tap(field);
      await app.tap(find.text(option).last);
      await app.tap('Show results');
    }

    Future<void> clear() async {
      await app.button('Filter');
      await app.tap('Clear');
      app.sees('Tea');
      app.sees('Lunch');
      app.sees('Taxi');
    }

    await app.tab('Transactions');
    await pick('Account', 'Bank');
    app.sees('Lunch');
    app.doesNotSee('Tea');
    await clear();
    await pick('Category', 'Transport');
    app.sees('Taxi');
    app.doesNotSee('Lunch');
    await clear();
    await pick('Tag', '#office');
    app.sees('Taxi');
    app.doesNotSee('Tea');
    await clear();

    // The two ends can be typed the wrong way round.
    await app.button('Filter');
    await app.type('Lowest amount', '25');
    await app.type('Highest amount', '15');
    await app.tap('Show results');
    app.sees('Lunch');
    app.doesNotSee('Tea');
    app.doesNotSee('Taxi');
  });

  appTest('forgets a search after leaving the screen', (app) async {
    await app.save([record(10, note: 'Tea')]);
    await app.tab('Transactions');
    await app.type('Search notes and tags', 'zzz');
    app.doesNotSee('Tea');
    await app.tab('Home');
    await app.tab('Transactions');
    app.sees('Tea');
  });

  appTest('the back button goes to Home first', (app) async {
    await app.tab('Settings');
    app.doesNotSee('This month');
    await app.tester.binding.handlePopRoute();
    await app.settle();
    app.sees('This month');
  });

  appTest('goes back to this month after leaving the screen', (app) async {
    await app.tab('Transactions');
    await app.button('Earlier');
    app.sees('November 2026');
    await app.tab('Settings');
    await app.tab('Transactions');
    app.sees('December 2026');
  });

  appTest('shows the category, account and tags of a record', (app) async {
    final trip = await app.store.addTag('trip');
    final work = await app.store.addTag('work');
    await app.save([
      record(1, note: 'Tea', tags: [trip, work]),
    ]);
    await app.tab('Transactions');
    final row = find.textContaining('Food, Cash, #');
    expect(
      app.tester.widget<Text>(row).data,
      allOf(contains('#trip'), contains('#work')),
    );
  });

  appTest('counts the filters in use, and opens with them filled in', (
    app,
  ) async {
    final bank = await app.addAccount('Bank');
    final tag = await app.store.addTag('trip');
    await app.save([
      record(20, note: 'Tea', account: bank, tags: [tag]),
      record(20, note: 'Taxi', category: transport, account: bank),
    ]);
    int? count() {
      final badge = app.tester.widget<Badge>(
        find.ancestor(
          of: find.byTooltip('Filter'),
          matching: find.byType(Badge),
        ),
      );
      return badge.isLabelVisible
          ? int.parse((badge.label! as Text).data!)
          : null;
    }

    Future<void> pick(String field, String option) async {
      await app.tap(field);
      await app.tap(find.text(option).last);
    }

    await app.tab('Transactions');
    expect(count(), isNull);
    await app.button('Filter');
    await pick('Account', 'Bank');
    await pick('Category', 'Food');
    await pick('Tag', '#trip');
    await app.type('Lowest amount', '12.5');
    await app.type('Highest amount', '30');
    await app.tap('Show results');
    expect(count(), 4);
    app.sees('Tea');
    app.doesNotSee('Taxi');

    await app.button('Filter');
    final sheet = find.byType(Dialog);
    for (final text in ['Bank', 'Food', '#trip', '12.50', '30']) {
      expect(
        find.descendant(of: sheet, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    // Changing one choice keeps the others.
    await pick('Category', 'Transport');
    await app.tap('Show results');
    expect(count(), 4);
    app.sees('Nothing matches');
    await app.button('Filter');
    await pick('Tag', 'Any');
    await app.tap('Show results');
    expect(count(), 3);
    app.sees('Taxi');
    app.doesNotSee('Tea');
  });
}
