import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/ui/icons.dart';
import 'package:magpence/ui/widget_data.dart';

import '../support/app.dart';

/// What the widgets show on each day, by its date.
Map<String, Map<String, dynamic>> days(AppStore store) => {
  for (final day in jsonDecode(widgetData(store))['days'] as List)
    day['date'] as String: day as Map<String, dynamic>,
};

void widgetTest(String name, Future<void> Function(AppStore store) body) =>
    test(
      name,
      () => withClock(Clock.fixed(testNow), () async {
        final store = await newStore();
        await store.setCurrency('LKR');
        await body(store);
      }),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  widgetTest('knows today and the days to come', (store) async {
    await store.saveBudget(budgetOf(10000));
    await store.saveEntry(record(2000));
    await store.saveEntry(record(5000, type: EntryType.income));
    final all = days(store);
    expect(all, hasLength(widgetDays));

    // Four days are left on the 28th.
    var budget = all['2026-12-28']!['budget'];
    expect(budget['title'], 'Safe to spend');
    expect(budget['amount'], 'Rs 2,000');
    expect(budget['after'], 'a day for 4 days');
    expect(budget['leftLine'], 'Rs 8,000 left');
    expect(budget['usedLine'], '20% used');
    expect(budget['today'], 27);
    budget = all['2026-12-30']!['budget'];
    expect(budget['amount'], 'Rs 4,000');
    budget = all['2026-12-31']!['budget'];
    expect(budget['amount'], 'Rs 8,000');
    expect(budget['after'], 'for today');

    expect(all['2026-12-31']!['month'], containsPair('net', 'Rs 3,000'));
    expect(all['2026-12-31']!['month'], containsPair('word', 'saved'));
    // The next month starts empty, and has no budget yet.
    expect(all['2027-01-01']!['month'], containsPair('income', 'Rs 0'));
    expect(all['2027-01-01']!['month'], containsPair('share', -1));
    expect(all['2027-01-01']!['budget'], isNull);
  });

  widgetTest('starts a new month with the automatic template', (store) async {
    await store.saveBudget(
      budgetOf(31000, id: 't', name: 'Monthly', automatic: true),
    );
    final all = days(store);
    expect(all['2027-01-01']!['budget']['amount'], 'Rs 1,000');
  });

  widgetTest('counts recurring records from their day on', (store) async {
    await store.saveBudget(budgetOf(10000));
    await store.saveRecurring(bill(1000, start: DateTime(2026, 12, 30)));
    // One that asks first doesn't count before it is approved.
    await store.saveRecurring(
      bill(500, start: DateTime(2026, 12, 30), asks: true),
    );
    final all = days(store);
    expect(all['2026-12-29']!['budget']['leftLine'], 'Rs 10,000 left');
    expect(all['2026-12-30']!['budget']['leftLine'], 'Rs 9,000 left');
    expect(all['2026-12-30']!['month']['expense'], 'Rs 1,000');
  });

  widgetTest('agrees with the app when each day comes', (store) async {
    await store.saveBudget(budgetOf(10000, setAside: true));
    await store.saveBudget(
      budgetOf(31000, id: 't', name: 'M', automatic: true, setAside: true),
    );
    await store.saveEntry(record(700));
    await store.saveRecurring(bill(300, start: DateTime(2026, 12, 30)));
    await store.saveRecurring(
      bill(200, start: DateTime(2026, 12, 31), asks: true),
    );
    final before = days(store);
    for (final date in [
      DateTime(2026, 12, 29, 9),
      DateTime(2026, 12, 30, 9),
      DateTime(2026, 12, 31, 9),
      DateTime(2027, 1, 1, 9),
      DateTime(2027, 1, 31, 9),
    ]) {
      await withClock(Clock.fixed(date), () async {
        await store.catchUp();
        final (id, now) = days(store).entries
            .map((e) => (e.key, e.value))
            .first;
        expect(before[id], now, reason: id);
      });
    }
  });

  widgetTest('leaves out separate accounts', (store) async {
    await store.saveBudget(budgetOf(10000));
    final account = await dollars(store);
    await store.saveEntry(record(50, account: account));
    await store.saveEntry(record(70, account: account, type: EntryType.income));
    await store.saveRecurring(
      bill(10, account: account, start: DateTime(2026, 12, 29)),
    );
    final day = days(store)['2026-12-29']!;
    expect(day['budget']['leftLine'], 'Rs 10,000 left');
    expect(day['month']['income'], 'Rs 0');
    expect(day['month']['expense'], 'Rs 0');
  });

  widgetTest('says by how much the budget is exceeded', (store) async {
    await store.saveBudget(budgetOf(3100));
    await store.saveEntry(record(4100));
    final all = days(store);
    final budget = all['2026-12-28']!['budget'];
    expect(budget['over'], isTrue);
    expect(budget['title'], 'Exceeded by');
    expect(budget['amount'], 'Rs 1,000');
    expect(budget['after'], '3 days to go');
    expect(all['2026-12-30']!['budget']['after'], '1 day to go');
    // An even share is at 400, and a day that is far past it stops at the top.
    expect((budget['bars'] as List)[27], 1000);
  });

  widgetTest('writes down no amount while they are hidden', (store) async {
    await store.saveBudget(budgetOf(7654));
    await store.saveEntry(record(4321));
    await store.setHideOnWidgets(true);
    final data = widgetData(store);
    expect(data, isNot(contains('4,321')));
    expect(data, isNot(contains('7,654')));
    expect(days(store)['2026-12-28']!['budget']['amount'], 'Rs ••••');
  });

  widgetTest('has four categories, which can be changed', (store) async {
    List<String> names() => [for (final c in store.quickCategories) c.name];
    expect(names(), ['Food', 'Groceries', 'Transport', 'Shopping']);
    await store.setQuickCategory(3, 'expense-health');
    expect(names(), ['Food', 'Groceries', 'Transport', 'Health']);
    // One that is there already changes places.
    await store.setQuickCategory(0, transport);
    expect(names(), ['Transport', 'Groceries', 'Food', 'Health']);
    // Another takes the place of one that is no longer used.
    await store.setCategoryArchived(food, true);
    expect(names(), ['Transport', 'Groceries', 'Health', 'Shopping']);
  });

  test('offers every icon once, each with a drawing of its own', () {
    final offered = [for (final group in iconGroups.values) ...group];
    expect(offered, hasLength(94));
    expect(offered.toSet(), hasLength(94));
    // One without a drawing would get that of the tag.
    expect(offered.map(iconLines).toSet(), hasLength(94));
    expect(accountIcons.map(iconLines).toSet(), hasLength(8));
    expect(offered.map(spokenName).toSet(), hasLength(94));
  });

  test('turns every icon into lines that Android can draw', () {
    final part = RegExp(r'^([ML]-?[\d.]+,-?[\d.]+|C(-?[\d.]+,){5}-?[\d.]+|Z)$');
    for (final icon in iconGroups.values.expand((g) => g)) {
      final parts = iconLines(icon).split(' ');
      expect(parts.first, startsWith('M'), reason: icon);
      expect(parts, everyElement(matches(part)), reason: icon);
    }
  });
}
