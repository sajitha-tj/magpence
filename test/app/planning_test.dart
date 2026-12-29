import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/app.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/ui/budget_card.dart';
import 'package:magpence/ui/theme.dart';
import 'package:magpence/ui/widgets.dart';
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
      app.sees('Rs 175');
      app.sees('a day for the next 4 days, Rs 700 left');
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
      app.sees('left for today');
      app.sees('Rs 80');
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

    appTest('glows red bit by bit as it runs low', (app) async {
      RadialGradient? glow() =>
          app.tester
                  .widget<Panel>(
                    find.descendant(
                      of: find.byType(BudgetCard),
                      matching: find.byType(Panel),
                    ),
                  )
                  .gradient
              as RadialGradient?;
      await app.store.saveBudget(budgetOf(3100));
      await app.settle();
      final p = app.tester.element(find.byType(BudgetCard)).colors;
      expect(glow(), isNull);
      // An even share is 100 a day. This leaves 50, and then nothing.
      await app.save([record(2900)]);
      expect(glow(), glowOf(p, 0.85 * sqrt(0.5)));
      await app.save([record(200)]);
      expect(glow(), glowOf(p, 0.85));
      await app.save([record(1)]);
      expect(glow(), glowOf(p, 1));
    });

    for (final scale in [1.0, 2.0]) {
      for (final spent in [2900, 3100, 3101]) {
        appTest('is easy to read with $spent of 3100 spent, text x$scale', (
          app,
        ) async {
          await app.store.saveBudget(budgetOf(3100));
          await app.save([record(spent)]);
          for (final theme in palettes.keys) {
            for (final mode in Brightness.values) {
              await app.store.setTheme(theme);
              app.tester.platformDispatcher.platformBrightnessTestValue = mode;
              await app.settle();
              final card = find.byType(BudgetCard);
              final box = app.tester.getRect(card);
              final glow =
                  app.tester
                          .widget<Panel>(
                            find.descendant(
                              of: card,
                              matching: find.byType(Panel),
                            ),
                          )
                          .gradient!
                      as RadialGradient;
              final p = app.tester.element(card).colors;
              for (final e
                  in find
                      .descendant(of: card, matching: find.byType(Text))
                      .evaluate()) {
                final text = e.widget as Text;
                final color = text.style?.color;
                // Red words sit on a card of their own.
                if (color == null || color == p.expense) continue;
                // The end of the words, where the glow is the strongest.
                final from = app.tester.getRect(find.byWidget(text)).topRight;
                final far =
                    (from - box.topRight).distance /
                    (glow.radius * box.shortestSide);
                final behind = Color.lerp(
                  glow.colors.first,
                  glow.colors.last,
                  far.clamp(0, 1),
                )!;
                final light = [
                  color.computeLuminance(),
                  behind.computeLuminance(),
                ]..sort();
                expect(
                  (light[1] + 0.05) / (light[0] + 0.05),
                  greaterThan(4.5),
                  reason: '"${text.data}" in $theme, ${mode.name}',
                );
              }
            }
          }
        }, textScale: scale);
      }
    }

    appTest('sets aside bills to come', (app) async {
      await app.store.saveRecurring(
        bill(200, note: 'Water', start: DateTime(2026, 12, 30)),
      );
      await app.store.saveBudget(budgetOf(1000));
      await app.settle();
      app.sees('Rs 250');
      await app.tap('Edit');
      await app.tap('Set aside bills to come');
      app.sees('Rs 1,000 left, Rs 200 a day until 31 December');
      await app.tap('Save budget');
      app.sees('after Rs 200 for bills to come');
      expect(
        find.descendant(
          of: find.byType(BudgetCard),
          matching: find.text('Rs 200'),
        ),
        findsOneWidget,
      );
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
      app.sees('Every 2 weeks on Monday\nNext on Mon 11 Jan 2027');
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
      app.sees('Every day\nEnded');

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

      await app.tap('Pause');
      app.sees('Monthly on the 28th\nPaused');
      await app.tap('Resume');
      app.sees('Monthly on the 28th\nNext on Thu 28 Jan 2027');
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
