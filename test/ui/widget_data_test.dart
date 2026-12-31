import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/all_time.dart';
import 'package:magpence/domain/analytics.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/money.dart';
import 'package:magpence/domain/period.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/ui/icons.dart';
import 'package:magpence/ui/widget_data.dart';

import '../support/app.dart';

/// What the widgets show on each day, by its date.
Map<String, Map<String, dynamic>> days(AppStore store) {
  final data = jsonDecode(widgetData(store));
  return {
    for (final day in data['days'] as List)
      day['date'] as String: {
        ...day as Map<String, dynamic>,
        for (final chart in ['spending', 'money'])
          chart: data['charts'][day[chart]],
      },
  };
}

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
    await store.saveEntry(record(1, when: DateTime(2026, 11, 3)));
    await store.setHideOnWidgets(true);
    final data = widgetData(store);
    expect(data, isNot(contains('4,321')));
    expect(data, isNot(contains('7,654')));
    expect(data, isNot(contains('peakAmount')));
    final day = days(store)['2026-12-28']!;
    expect(day['budget']['amount'], 'Rs ••••');
    expect(day['spending']['line'], 'Average Rs •••• a month');
    expect(day['money']['line'], 'Rs •••• less than when you started');
  });

  widgetTest('shows the spending of the year', (store) async {
    await store.saveEntry(record(1000, when: DateTime(2026, 10, 3)));
    await store.saveEntry(record(4000, when: DateTime(2026, 11, 3)));
    await store.saveEntry(record(2000));
    await store.saveRecurring(bill(500, start: DateTime(2026, 12, 30)));
    final all = days(store);
    final now = all['2026-12-28']!['spending'];
    expect(now['title'], 'Spending in 2026');
    // 2,333.33 is rounded, as in Analytics.
    expect(now['line'], 'Average Rs 2,333 a month');
    expect(now['shortLine'], 'Rs 2,333 a month');
    expect(now['from'], 9);
    expect(now['month'], 11);
    expect(now['points'], [250, 1000, 500]);
    expect(now['average'], 583);
    expect(now['peak'], 1);
    expect(now['peakAmount'], '4,000');
    expect(all['2026-12-30']!['spending']['points'], [250, 1000, 625]);

    // The next year starts by itself, with one month.
    final january = all['2027-01-01']!['spending'];
    expect(january['title'], 'Spending in 2027');
    expect(january['line'], 'Nothing spent yet');
    expect(january['points'], [0]);
    final later = all['2027-01-30']!['spending'];
    expect(later['line'], 'Rs 500 so far');
    expect(later['points'], [1000]);
    expect(later, isNot(contains('average')));
    expect(all['2027-02-01']!['spending']['line'], 'Average Rs 250 a month');
  });

  widgetTest('shows the money over time', (store) async {
    await store.saveEntry(
      record(1000, type: EntryType.income, when: DateTime(2026, 9, 3)),
    );
    await store.saveEntry(record(400));
    await store.saveRecurring(bill(900, start: DateTime(2026, 12, 30)));
    final all = days(store);
    final now = all['2026-12-28']!['money'];
    expect(now['line'], 'Rs 600 more than when you started');
    expect(now['shortLine'], 'Rs 600 more');
    expect(now['points'], [0, 1000, 1000, 1000, 600]);
    expect(now['zero'], 0);
    expect(now['marks'], [
      {'at': 0, 'name': 'Sep 2026'},
      {'at': 4, 'name': 'Dec 2026'},
    ]);
    // Below zero from the 30th on.
    final less = all['2026-12-30']!['money'];
    expect(less['line'], 'Rs 300 less than when you started');
    expect(less['points'], [231, 1000, 1000, 1000, 0]);
    expect(less['zero'], 231);
  });

  widgetTest('has charts without any records', (store) async {
    final day = days(store)['2026-12-28']!;
    expect(day['spending']['line'], 'Nothing spent yet');
    expect(day['spending']['points'], isEmpty);
    expect(day['money']['line'], 'The same as when you started');
    expect(day['money']['points'], [0, 0]);
  });

  widgetTest('has the charts that Analytics has', (store) async {
    final account = await dollars(store);
    for (final (i, start) in [
      DateTime(2024, 5, 17),
      DateTime(2026, 11, 20),
    ].indexed) {
      for (var n = 0; n < 40; n++) {
        await store.saveEntry(
          record(
            100 + n * 37 % 50,
            type: n % 3 == 0 ? EntryType.income : EntryType.expense,
            account: n % 7 == 0 ? account : cash,
            // The last ones are dated ahead.
            when: DateTime(start.year, start.month, start.day + n * (25 - i)),
          ),
        );
      }
      await store.saveRecurring(
        bill(70, start: DateTime(2026, 12, 29), repeat: Repeat.week),
      );
      final all = days(store);
      for (final date in [
        DateTime(2026, 12, 28, 23),
        DateTime(2026, 12, 29, 9),
        DateTime(2027, 1, 1, 9),
        DateTime(2027, 2, 3, 9),
      ]) {
        await withClock(Clock.fixed(date), () async {
          await store.catchUp();
          final day = all[date.toIso8601String().substring(0, 10)]!;
          final trend = Trend(
            Period(PeriodMode.year, date.year, date.month),
            null,
            now: date,
            entries: store.entries,
          );
          expect(day['spending']['from'], trend.from);
          expect(day['spending']['points'], [
            for (var i = trend.from; i < trend.until; i++)
              (trend.amounts[i] / trend.highest * 1000).round(),
          ]);
          final have = store.ordinaryAccounts.fold(
            0,
            (sum, a) => sum + store.balanceOf(a.id),
          );
          final money = MoneyOverTime(store.entries, have: have, now: date);
          expect(day['money']['points'], [
            for (final amount in money.amounts)
              ((amount - money.low) / (money.high - money.low) * 1000).round(),
          ]);
          expect(
            day['money']['line'],
            startsWith(formatMoney(money.change.abs(), store.currency)),
          );
          expect(day['money']['marks'], [
            for (final (at, name) in money.marks) {'at': at, 'name': name},
          ]);
        });
      }
    }
  });

  widgetTest('keeps years of records small', (store) async {
    store.entries = [
      for (var n = 0; n < 20000; n++)
        record(10 + n % 90, when: DateTime(2016, 1, 1 + n % 4000)),
    ];
    final data = widgetData(store);
    // Most days have the same charts, which are there once.
    expect(jsonDecode(data)['charts'], hasLength(lessThan(8)));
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
