import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/app.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/ui/budget_card.dart';
import 'package:magpence/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

const _limit = 'Spending limit (Rs)';

Future<void> _openBudget(AppDriver app) async {
  await app.tab('Settings');
  await app.tap('Budget and templates');
}

Future<void> _openRecurring(AppDriver app) async {
  await app.tab('Settings');
  await app.tap('Recurring');
}

Finder _switchOf(String category) => find.descendant(
  of: find.ancestor(of: find.text(category), matching: find.byType(Row)).at(1),
  matching: find.byType(Switch),
);

void main() {
  group('the budget', () {
    appTest('is set from Home, for the chosen categories', (app) async {
      await app.save([record(300), record(500, category: transport)]);
      await app.tap('Set a budget');
      app.sees('December 2026');
      await app.type(_limit, '1000');
      app.sees('Rs 200 left, Rs 50 a day until 31 December');
      await app.tap(_switchOf('Transport'));
      await app.tap('Save budget');

      app.sees('December budget');
      app.sees('Rs 700 left');
      app.sees('Safe to spend Rs 175 a day for the remaining 4 days');
      app.sees('Rs 300 spent');
      app.sees('Rs 1,000 limit');
      app.doesNotSee('December spending');
      final saved = app.store.budget('2026-12')!;
      expect(saved.categories.containsKey(transport), isFalse);
      expect(saved.categories.containsKey(food), isTrue);
    });

    appTest('says today on the last day', now: DateTime(2026, 12, 31, 9), (
      app,
    ) async {
      await app.store.saveBudget(budgetOf(80));
      await app.settle();
      app.sees('Rs 80 left');
      app.sees('Safe to spend Rs 80 today');
      await app.store.setBudgetFigure('perDay');
      await app.settle();
      app.sees('Rs 80');
      app.sees('left for today');
    });

    appTest('says in red how much it is exceeded by', (app) async {
      await app.save([record(1150)]);
      await app.store.saveBudget(budgetOf(1000));
      await app.settle();
      app.sees('Exceeded by');
      final p = app.tester.element(find.text('Exceeded by')).colors;
      final amount = find.descendant(
        of: find.byType(BudgetCard),
        matching: find.text('Rs 150'),
      );
      expect(app.tester.widget<Text>(amount).style!.color, p.expense);
    });

    appTest('says when it runs low, until it is exceeded', (app) async {
      await app.store.saveBudget(budgetOf(3100));
      await app.settle();
      app.doesNotSee('Running low');
      // An even share is 100 a day, and 4 days are left.
      await app.save([record(2790)]);
      app.doesNotSee('Running low');
      await app.save([record(30)]);
      app.sees('Running low');
      await app.save([record(281)]);
      app.sees('Exceeded by');
      app.doesNotSee('Running low');
    });

    appTest('has a bar for each day', (app) async {
      await app.store.saveBudget(budgetOf(3100));
      DateTime on(int day) => DateTime(2026, 12, day, 12);
      await app.save([
        record(50, when: on(1)),
        record(60, when: on(2)),
        record(40, category: transport, when: on(2)),
        record(101, when: on(3)),
        record(1500, when: on(4)),
        record(999, category: other, when: on(5)),
        record(200, when: on(28)),
      ]);
      app.sees('Dashed line: Rs 100 a day, an even share');
      app.sees('Today');
      final p = app.tester.element(find.byType(BudgetCard)).colors;
      (double, Color) bar(int day) {
        final box = find.byKey(ValueKey('day $day'));
        final look = app.tester.widget<Container>(box).decoration;
        return (
          app.tester.getSize(box).height,
          (look! as BoxDecoration).color!,
        );
      }

      final (share, even) = bar(2);
      expect(even, p.lit);
      expect(bar(1), (share / 2, p.lit));
      expect(bar(3).$2, overBar(p));
      expect(bar(3).$1, closeTo(share * 1.01, 0.01));
      // One large bill stops at the top.
      expect(bar(4), (share * 2.5, overBar(p)));
      // Not in the budget.
      expect(bar(5).$1, 4);
      expect(bar(28), (share * 2, p.gold));
      expect(find.byKey(const ValueKey('day 31')), findsOneWidget);
      expect(find.byKey(const ValueKey('day 32')), findsNothing);
      expect(
        find.bySemanticsLabel(
          '63% of the budget used, day 28 of 31. '
          '3 days went over an even share.',
        ),
        findsOneWidget,
      );
    });

    for (final day in [1, 5, 16, 28, 31]) {
      appTest(
        'marks today on day $day',
        now: DateTime(2026, 12, day, 9),
        size: const Size(320, 568),
        (app) async {
          await app.store.saveBudget(budgetOf(3100));
          await app.settle();
          final today = app.tester.getRect(find.text('Today'));
          final bar = app.tester.getRect(find.byKey(ValueKey('day $day')));
          expect(today.left, lessThan(bar.right));
          expect(today.right, greaterThan(bar.left));
          for (final end in ['1', '31']) {
            final label = find.text(end);
            if (label.evaluate().isEmpty) continue;
            expect(app.tester.getRect(label).overlaps(today), isFalse);
          }
        },
      );
    }

    appTest('sets aside bills to come', (app) async {
      await app.store.saveRecurring(
        bill(200, note: 'Water', start: DateTime(2026, 12, 30)),
      );
      await app.store.saveBudget(budgetOf(1000));
      await app.settle();
      app.sees('Safe to spend Rs 250 a day for the remaining 4 days');
      await app.tap('Edit');
      await app.tap('Set aside bills to come');
      app.sees('Rs 1,000 left, Rs 200 a day until 31 December');
      await app.tap('Save budget');
      app.sees('after Rs 200 for bills to come');
      app.sees('Rs 1,000 left');
      app.sees('Safe to spend Rs 200 a day for the remaining 4 days');
    });

    appTest('card can be customised, and stays that way', (app) async {
      await app.store.saveBudget(budgetOf(3100));
      await app.save([record(1550)]);
      await _openBudget(app);
      await app.type(_limit, '3200');
      await app.tap('Customise the card');
      app.sees('This is how the card on Home looks.');
      app.doesNotSee('Edit');
      app.sees('Rs 1,550 left');

      app.sees('Safe to spend Rs 387.50 a day for the remaining 4 days');
      await app.tap('Daily spending');
      app.sees('Rs 387.50');
      app.sees('a day for the next 4 days, Rs 1,550 left');

      expect(find.byKey(const ValueKey('day 1')), findsOneWidget);
      await app.tap('One bar');
      app.sees('50% used, 90% of the month gone');
      final used = find.byKey(const ValueKey('used'));
      expect(
        app.tester.widget<FractionallySizedBox>(used).widthFactor,
        closeTo(0.5, 0.001),
      );
      expect(find.byKey(const ValueKey('day 1')), findsNothing);
      await app.tap('10 bars');
      app.sees('50% of the budget used');

      // Going back keeps what was typed on the budget screen.
      await app.back();
      expect(
        app.tester.widget<TextField>(app.field(_limit)).controller!.text,
        '3200',
      );
      await app.tap('Save budget');
      await app.tab('Home');
      app.sees('Rs 412.50');
      app.sees('a day for the next 4 days, Rs 1,650 left');
      app.sees('48% of the budget used');
    });

    appTest('blocks light up by tenths, all of them only at the limit', (
      app,
    ) async {
      await app.store.saveBudget(budgetOf(1000));
      await app.store.setBudgetBars('blocks');
      await app.settle();
      final p = app.tester.element(find.byType(BudgetCard)).colors;
      List<Color> lit() => [
        for (var i = 1; i <= 10; i++)
          ((app.tester
                      .widget<Container>(find.byKey(ValueKey('block $i')))
                      .decoration!)
                  as BoxDecoration)
              .color!,
      ].where((c) => {p.lit, p.gold, overBar(p)}.contains(c)).toList();
      expect(lit(), isEmpty);
      await app.save([record(1)]);
      expect(lit(), [p.lit]);
      await app.save([record(398)]);
      expect(lit(), List.filled(4, p.lit));
      await app.save([record(600)]);
      expect(lit(), List.filled(9, p.gold));
      await app.save([record(2)]);
      expect(lit(), List.filled(10, overBar(p)));
    });

    appTest('card shows a sample before there is a budget', (app) async {
      await _openBudget(app);
      await app.tap('Customise the card');
      expect(find.textContaining('made-up amounts'), findsOneWidget);
      expect(find.byType(BudgetCard), findsOneWidget);
      expect(app.store.budget('2026-12'), isNull);
      expect(app.store.entries, isEmpty);
    });

    appTest('needs a limit and a category', (app) async {
      await _openBudget(app);
      // Says so in sight, even from the end of the list.
      await app.scrollTo(find.text('Save as a template'));
      await app.tap('Save budget');
      app.sees('Enter a limit above zero');
      await app.type(_limit, '0');
      app.doesNotSee('Enter a limit above zero');
      await app.tap('Save budget');
      app.sees('Enter a limit above zero');
      await app.type(_limit, '10');
      for (final c in app.store.activeCategories(EntryType.expense)) {
        await app.tap(_switchOf(c.name));
      }
      await app.tap('Save budget');
      app.sees('Choose at least one category');
      expect(app.store.budget('2026-12'), isNull);
    });

    appTest('gives a category a limit of its own', (app) async {
      await app.save([record(60)]);
      await _openBudget(app);
      await app.type(_limit, '1000');
      app.sees('Rs 60 spent');
      await app.tap('Food');
      app.sees('Food limit');
      await app.tap('Set limit');
      app.sees('Enter a limit above zero');
      await app.type('Limit (Rs)', '50');
      await app.tap('Set limit');
      final text = app.tester.widget<Text>(find.text('Rs 60 of Rs 50'));
      expect(
        text.style!.color,
        app.tester.element(find.text('Food')).colors.expense,
      );
      await app.tap('Save budget');
      expect(app.store.budget('2026-12')!.categories[food], 50000);
      // The message at the bottom goes away.
      await app.tester.pump(const Duration(seconds: 6));
      await app.settle();

      await app.tap('Budget and templates');
      await app.tap('Food');
      await app.tap('No limit of its own');
      app.sees('Rs 60 spent');
      await app.tap('Save budget');
      expect(app.store.budget('2026-12')!.categories[food], isNull);
    });

    appTest('keeps an amount the currency cannot show', (app) async {
      await app.store.saveBudget(budgetOf(10.755, categories: {food: 5123}));
      await app.settle();
      await _openBudget(app);
      await app.tap('Food');
      await app.tap('Set limit');
      await app.tap('Save budget');
      final b = app.store.budget('2026-12')!;
      expect(b.limit, 10755);
      expect(b.categories, {food: 5123});
    });

    appTest('asks before changes are lost', (app) async {
      await _openBudget(app);
      await app.type(_limit, '1000');
      await app.back();
      app.sees('Leave without saving?');
      await app.tap('Cancel');
      await app.button('Later');
      await app.tap('Cancel');
      app.sees('December 2026');
      await app.button('Later');
      await app.tap('Leave');
      app.sees('January 2027');
      await app.back();
      app.sees('No budget this month');
      expect(app.store.budget('2026-12'), isNull);
    });

    appTest('can be set for another month, and removed', (app) async {
      await _openBudget(app);
      await app.button('Later');
      await app.type(_limit, '500');
      app.sees('Rs 500 left, Rs 16.13 a day until 31 January');
      await app.tap('Save budget');
      expect(app.store.budget('2027-01')!.limit, 500000);
      app.sees('No budget this month');
      await app.tap('Budget and templates');
      app.doesNotSee('Remove the December budget');
      await app.button('Later');
      await app.tap('Remove the January budget');
      await app.tap('Remove');
      expect(app.store.budget('2027-01'), isNull);
      await app.tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await app.settle();
      expect(
        app.tester.widget<TextField>(app.field(_limit)).controller!.text,
        '',
      );
    });

    appTest('is saved as a template and used again', (app) async {
      await _openBudget(app);
      await app.type(_limit, '700');
      await app.tap('Save as a template');
      await app.tap('Save template');
      app.sees('Give the template a name');
      await app.type('Name', 'Normal');
      await app.tap('Save template');
      await app.tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await app.settle();
      await app.tap('Save budget');

      await app.tap('Budget and templates');
      await app.button('Later');
      await app.tap('Use');
      app.sees('Normal is now the January budget');
      expect(app.store.budget('2027-01')!.limit, 700000);
      await app.tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await app.settle();
      expect(
        app.tester.widget<TextField>(app.field(_limit)).controller!.text,
        '700',
      );
      await app.tap('Undo');
      expect(app.store.budget('2027-01'), isNull);

      await app.tap('Normal');
      await app.type('Name', 'Usual');
      await app.tap('Use it every month');
      await app.tap('Save template');
      app.sees('Usual');
      expect(app.store.templates.single.automatic, isTrue);
      await app.tap('Usual');
      await app.tap('Remove template');
      app.doesNotSee('Usual');
      expect(app.store.templates, isEmpty);
    });

    appTest('a template with the same name is replaced, not doubled', (
      app,
    ) async {
      await app.store.saveBudget(budgetOf(1, id: 'a', name: 'Normal'));
      await app.store.saveBudget(budgetOf(2, id: 'b', name: 'Travel'));
      await app.store.saveBudget(budgetOf(900));
      await app.settle();
      await _openBudget(app);
      await app.tap('Save as a template');
      await app.type('Name', 'normal');
      await app.tap('Save template');
      expect(app.store.templates.map((t) => t.limit), [900000, 2000]);
      await app.tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await app.settle();
      await app.tap('Travel');
      await app.type('Name', 'Normal');
      await app.tap('Save template');
      app.sees('You already have this template');
    });

    appTest('warns once at 80% and once over the limit', (app) async {
      await app.store.saveBudget(budgetOf(1000));
      Future<void> spend(String amount) async {
        await app.add();
        await app.keys(amount);
        await app.tap('Save');
      }

      await spend('799');
      app.sees('Saved Rs 799');
      await spend('10');
      app.sees('Saved Rs 10. You have used 80% of your December budget.');
      await spend('20');
      app.sees('Saved Rs 20');
      await spend('200');
      app.sees('Saved Rs 200. You are Rs 29 over your December budget.');
      await spend('5');
      app.sees('Saved Rs 5');
    });
  });

  group('recurring', () {
    appTest('income is added with every detail', (app) async {
      await app.store.addTag('work');
      final bank = await app.addAccount('Bank');
      await _openRecurring(app);
      app.sees('Nothing repeats yet');
      await app.tap('Add a recurring transaction');
      await app.tap('Save');
      app.sees('Enter an amount above zero');
      await app.tap('Income');
      await app.type('Amount (Rs)', '90000');
      await app.type('Name, like Rent', 'Pay');
      await app.tap('Cash');
      await app.tap('Bank');
      await app.tap('Tags');
      await app.tap('#work');
      await app.tap('Done');
      await app.tap('Week');
      await app.button('More');
      app.sees('Every 2 weeks');
      app.sees(
        'Every 2 weeks on Monday. Adds 1 record now. Next on Mon 11 Jan 2027.',
      );
      await app.tap('Ask me first');
      await app.tap('Save');

      final r = app.store.recurring.single;
      expect(r.type, EntryType.income);
      expect(r.amount, 90000000);
      expect(r.note, 'Pay');
      expect(r.categoryId, salary);
      expect(r.accountId, bank);
      expect(r.tagIds, [app.store.tags.single.id]);
      expect(r.start, DateTime(2026, 12, 28));
      expect(r.repeat, Repeat.week);
      expect(r.every, 2);
      expect(r.end, isNull);
      expect(r.asks, isTrue);
      app.sees('Every 2 weeks on Monday');
      app.sees('Mon 11 Jan 2027');
      app.sees('+90,000');
      expect(app.store.pending, hasLength(1));
    });

    appTest('gets a first and a last date', (app) async {
      await _openRecurring(app);
      await app.tap('Add a recurring transaction');
      await app.type('Amount (Rs)', '10');
      await app.tap('First date');
      await app.tap('20');
      await app.tap('OK');
      await app.tap('Day');
      await app.tap('Ends');
      await app.tap('22');
      await app.tap('OK');
      app.sees(
        'Every day. Adds 3 records now, for the dates so far. '
        'It does not come again after that.',
      );
      await app.tap('Save');
      expect(app.store.entries.map((e) => e.when.day), [22, 21, 20]);
      app.sees('Every day');
      app.sees('Ended');

      await app.tap('Food');
      await app.button('No end date');
      app.sees('Never');
      await app.tap('Save changes');
      expect(app.store.recurring.single.end, isNull);
      expect(app.store.recurring.single.start, DateTime(2026, 12, 20));
    });

    appTest('is changed, paused, resumed, removed and put back', (app) async {
      await app.store.saveRecurring(bill(650, note: 'Rent'));
      await app.settle();
      await _openRecurring(app);
      await app.tap('Rent');
      await app.type('Amount (Rs)', '700');
      await app.tap('Category');
      await app.tap('Transport');
      await app.tap('Save changes');
      final r = app.store.recurring.single;
      expect(r.amount, 700000);
      expect(r.categoryId, transport);
      expect(app.store.entries.single.amount, 650000);

      app.sees('Monthly on the 28th');
      app.sees('Thu 28 Jan 2027');

      await app.tap('Rent');
      await app.tap('Paused');
      app.sees('Monthly on the 28th. Paused for now.');
      await app.tap('Save changes');
      app.sees('Paused');
      expect(app.store.recurring.single.paused, isTrue);
      await app.tap('Rent');
      await app.tap('Paused');
      await app.tap('Save changes');
      app.sees('Thu 28 Jan 2027');

      await app.tap('Rent');
      await app.button('Remove recurring');
      app.sees('Remove Rent?');
      await app.tap('Cancel');
      expect(app.store.recurring, hasLength(1));
      await app.button('Remove recurring');
      await app.tap('Remove');
      app.sees('Nothing repeats yet');
      expect(app.store.entries, hasLength(1));
      await app.tap('Undo');
      app.sees('Rent');
      expect(app.store.entries, hasLength(1));
    });

    appTest('is saved once when Save is pressed twice', (app) async {
      await _openRecurring(app);
      await app.tap('Add a recurring transaction');
      await app.type('Amount (Rs)', '10');
      await app.doubleTap('Save');
      expect(app.store.recurring, hasLength(1));
      app.sees('Recurring');
    });

    appTest('keeps an amount the currency cannot show', (app) async {
      await app.store.saveRecurring(bill(10.755));
      await app.settle();
      await _openRecurring(app);
      await app.tap('Food');
      await app.tap('Save changes');
      expect(app.store.recurring.single.amount, 10755);
    });

    appTest('shows on Home for the next seven days', (app) async {
      await app.store.saveRecurring(
        bill(5, note: 'In time', start: DateTime(2027, 1, 4)),
      );
      await app.store.saveRecurring(
        bill(5, note: 'Too late', start: DateTime(2027, 1, 5)),
      );
      await app.store.saveRecurring(
        bill(5, note: 'Stopped', start: DateTime(2026, 12, 30), paused: true),
      );
      await app.settle();
      await app.seesIn('Next 7 days', 'In time');
      app.doesNotSee('Too late');
      app.doesNotSee('Stopped');
    });
  });

  group('a record that waits', () {
    appTest('is approved or skipped on Home, with a way back', (app) async {
      await app.store.saveBudget(budgetOf(100));
      await app.store.saveRecurring(bill(90, note: 'Gym', asks: true));
      await app.settle();
      app.sees('Waiting for approval');
      app.sees('Rs 0 spent');
      await app.button('Approve');
      app.sees('Approved. You have used 90% of your December budget.');
      app.sees('Rs 90 spent');
      app.doesNotSee('Waiting for approval');
      await app.tap('Undo');
      app.sees('Rs 0 spent');
      await app.button('Skip');
      app.doesNotSee('Waiting for approval');
      expect(app.store.trash, hasLength(1));
      await app.tap('Undo');
      app.sees('Waiting for approval');
    });

    appTest('can be changed before it is approved', (app) async {
      await app.store.saveRecurring(bill(9, note: 'Power', asks: true));
      await app.settle();
      await app.tap('Power');
      app.sees('Check transaction');
      await app.keys('5');
      await app.tap('Approve');
      expect(app.store.pending, isEmpty);
      final e = app.store.entries.single;
      expect(e.amount, 95000);
      expect(e.source, 'recurring');
      app.sees('Approved');
      await app.tap('Undo');
      expect(app.store.pending.single.amount, 9000);
    });
  });

  // The clock is read when the app is opened again, so this one moves.
  testWidgets('opening the app again adds what is due since', (tester) async {
    var now = testNow;
    await withClock(Clock(() => now), () async {
      final store = await newStore();
      await store.setCurrency('LKR');
      await tester.pumpWidget(MagpenceApp(store: store));
      await store.saveRecurring(bill(5, repeat: Repeat.day));
      await tester.pumpAndSettle();
      expect(find.text('Monday, 28 December'), findsOneWidget);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        if (state == AppLifecycleState.paused) now = DateTime(2026, 12, 30, 7);
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pumpAndSettle();
      expect(store.entries, hasLength(3));
      expect(find.text('Wednesday, 30 December'), findsOneWidget);
    });
  });

  appTest('removing a category that only repeats asks where it goes', (
    app,
  ) async {
    await app.store.saveRecurring(bill(5, start: DateTime(2027, 2)));
    await app.settle();
    await app.tab('Settings');
    await app.tap('Categories');
    await app.tap('Food');
    await app.tap('Remove category');
    app.sees('0 records and 1 recurring use it. What should happen to them?');
  });
}
