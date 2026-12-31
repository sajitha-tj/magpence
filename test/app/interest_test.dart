import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/interest.dart';
import 'package:magpence/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/lock.dart';
import 'widgets_test.dart' show tapWidget;

final _january = DateTime(2027, 1, 1, 9);

/// Savings holds 80,000, and 95,000 from 15 December on.
Future<String> _savings(AppStore store, {bool earns = true}) async {
  await store.saveAccount(
    name: 'Savings',
    icon: 'bank',
    openingBalance: 80000000,
  );
  final id = store.accounts.last.id;
  await store.saveEntry(
    record(
      15000,
      id: 'deposit',
      type: EntryType.income,
      account: id,
      when: DateTime(2026, 12, 15, 10),
    ),
  );
  if (earns) await store.saveInterest(id, _seven);
  return id;
}

final _seven = Interest(rate: 7000, tax: 10000, since: testNow);

/// Sets it up in December, before the app is opened.
Future<void> _inDecember(AppStore store) async {
  await withClock(Clock.fixed(testNow), () => _savings(store));
  await store.catchUp();
}

void main() {
  Finder dialog(String text) =>
      find.descendant(of: find.byType(Dialog), matching: find.text(text));

  group('The page', () {
    appTest(
      'is reached from the account, and turns interest on',
      before: (store) async {
        await _savings(store, earns: false);
      },
      (app) async {
        await app.accounts();
        await app.tap('Add an account');
        app.doesNotSee('Interest');
        await app.tap(find.byTooltip('Close'));
        await app.tap('Savings');
        app.sees('None');
        await app.tap('Interest');
        app
          ..sees('Interest on Savings')
          ..doesNotSee('Rate a year');
        await app.tap('Earns interest');
        app.sees('The last day of the month');
        expect(find.textContaining('About Rs'), findsNothing);
        await app.type('Rate a year', '7');
        await app.type('Tax the bank keeps', '10');
        await app.scrollTo(find.textContaining('About Rs'));
        app.sees(
          'About Rs 472 after tax on 31 December, if the balance stays '
          'Rs 95,000.',
        );
        await app.tap('Save');
        app.sees('7%, every month');
        final i = app.store.interestOf(app.store.accounts.last.id)!;
        expect((i.rate, i.tax, i.months, i.day), (7000, 10000, 1, null));
        expect(i.lowest, isFalse);
      },
    );

    appTest('checks what is typed', before: _savings, (app) async {
      await app.accounts();
      await app.tap('Savings');
      await app.tap('Interest');
      for (final rate in ['', '0', '100.1', '7,5', '7.1234']) {
        await app.type('Rate a year', rate);
        await app.tap('Save');
        app.sees('Enter a rate above 0, up to 100');
      }
      await app.type('Rate a year', '100');
      app.doesNotSee('Enter a rate above 0, up to 100');
      await app.type('Tax the bank keeps', '100');
      await app.tap('Save');
      app.sees('Enter a number below 100');
      await app.type('Tax the bank keeps', '');
      await app.tap('Save');
      app.sees('100%, every month');
    });

    appTest('keeps the other choices, and turns it off', before: _savings, (
      app,
    ) async {
      await app.accounts();
      await app.tap('Savings');
      await app.tap('Interest');
      app.doesNotSee('Next in');
      await app.tap('3 months');
      app.sees('December 2026');
      await app.tap('The last day of the month');
      await app.tap('The 10th');
      // The 10th of December is over.
      app.sees('March 2027');
      await app.tap('Next in');
      await app.tap('February 2027');
      await app.tap('The lowest balance');
      await app.tap('Save');
      app.sees('7%, every 3 months');
      final id = app.store.accounts.last.id;
      final i = app.store.interestOf(id)!;
      expect((i.months, i.day, i.month, i.lowest), (3, 10, 2, true));

      await app.tap('Interest');
      app
        ..sees('The 10th')
        ..sees('February 2027');
      await app.tap('Earns interest');
      app.doesNotSee('Rate a year');
      await app.tap('Save');
      app.sees('None');
      expect(app.store.interestOf(id), isNull);
      expect(app.store.savedInterest(id)!.rate, 7000);
    });

    appTest('is not there for an archived account', (app) async {
      await app.store.archiveAccount(await _savings(app.store));
      await app.accounts();
      expect(find.textContaining('this month'), findsNothing);
      await app.tap('Savings');
      app
        ..sees('Use this account again')
        ..doesNotSee('Interest');
    });
  });

  group('Waiting on Home', () {
    appTest(
      'can be approved as it is, or skipped',
      before: _inDecember,
      now: _january,
      (app) async {
        app
          ..sees('Interest')
          ..sees('+472.07, Thu 31 Dec, Savings');
        await app.button('Skip');
        app
          ..sees('Skipped')
          ..doesNotSee('Interest');
        await app.tap('Undo');
        await app.button('Approve');
        app.sees('Approved');
        expect(app.store.records.first.amount, 472070);
        // New records still start with the usual account.
        final usual = app.store.defaultAccount.id;
        await app.tap('Undo');
        expect(app.store.pending.single.amount, 472070);
        expect(app.store.defaultAccount.id, usual);
      },
    );

    appTest(
      'opens a panel that explains it',
      before: _inDecember,
      now: _january,
      (app) async {
        await app.tap('Interest');
        for (final text in [
          'Interest on Savings',
          'For',
          '1 to 31 Dec',
          'Average balance',
          'Rs 88,225.81',
          '7% a year',
          'Rs 524.52',
          'Tax the bank keeps, 10%',
          '−Rs 52.45',
          'Thu 31 Dec',
        ]) {
          expect(dialog(text), findsOneWidget, reason: text);
        }
        await app.type('Amount (Rs)', '');
        await app.tap(dialog('Approve'));
        app.sees('Enter an amount above zero');
        await app.type('Amount (Rs)', '470.5');
        await app.tap(dialog('Category'));
        await app.tap(dialog('Freelance'));
        final usual = app.store.defaultAccount.id;
        await app.tap(dialog('Approve'));
        expect(find.byType(Dialog), findsNothing);
        app.sees('Approved');
        final e = app.store.records.first;
        expect((e.amount, e.categoryId), (470500, 'income-freelance'));
        expect(
          (e.source, e.when),
          ('interest', DateTime(2026, 12, 31, 23, 59)),
        );
        expect(app.store.defaultAccount.id, usual);
        await app.tap('Undo');
        expect(app.store.pending.single.amount, 472070);
      },
    );

    appTest(
      'can be skipped from the panel',
      before: _inDecember,
      now: _january,
      (app) async {
        await app.tap('Interest');
        await app.tap('Skip this time');
        expect(find.byType(Dialog), findsNothing);
        app.sees('Skipped');
        expect(app.store.trash.single.isInterest, isTrue);
        await app.tap('Undo');
        expect(app.store.pending, hasLength(1));
      },
    );

    appTest(
      'does not explain an amount that no longer adds up',
      before: _inDecember,
      now: _january,
      (app) async {
        await app.store.saveInterest(app.store.accounts.last.id, null);
        await app.store.moveToTrash('deposit');
        await app.settle();
        await app.tap('Interest');
        expect(dialog('For'), findsOneWidget);
        expect(dialog('Average balance'), findsNothing);
        await app.tap(dialog('Approve'));
        expect(app.store.records.single.amount, 472070);
      },
    );
  });

  group('A tap on its reminder', () {
    String link(AppStore store) =>
        'interest:interest-${store.accounts.last.id}-2026-12-01:2026-12-31';

    appTest('makes the record and only opens it, once', before: _savings, (
      app,
    ) async {
      await withClock(Clock.fixed(_january), () async {
        await tapWidget(app, link(app.store));
        await tapWidget(app, link(app.store));
        expect(find.byType(Dialog), findsOneWidget);
        expect(app.store.pending, hasLength(1));
        await app.tap(dialog('Approve'));
        expect(app.store.pending, isEmpty);
        await tapWidget(app, link(app.store));
        expect(find.byType(Dialog), findsNothing);
        app.sees('Interest was approved already');
      });
    });

    late FakeLock phone;
    appTest(
      'waits for the lock',
      before: (store) async {
        phone = FakeLock();
        await _inDecember(store);
        await store.setAppLock(true);
      },
      now: _january,
      (app) async {
        await tapWidget(app, link(app.store));
        app.sees('Magpence is locked');
        expect(find.text('Interest on Savings'), findsNothing);
        phone.answer = 'passed';
        await app.tap('Unlock');
        app.sees('Interest on Savings');
        expect(app.store.pending, hasLength(1));
      },
    );
  });

  group('The Accounts page', () {
    appTest('says what was earned so far', before: _savings, (app) async {
      final id = app.store.accounts.last.id;
      await app.accounts();
      app.sees('+406.48 this month');
      // In the total and next to the account.
      expect(find.text('Rs 95,000'), findsNWidgets(2));
      final text = app.tester.widget<Text>(find.text('+406.48 this month'));
      final context = app.tester.element(find.text('+406.48 this month'));
      expect(
        (text.textSpan! as TextSpan).children!.first.style!.color,
        context.colors.income,
      );
      await app.seesIn('Total balance', 'Rs 95,000');
      await app.store.saveInterest(
        id,
        Interest(rate: 7250, day: 27, since: testNow),
      );
      await app.settle();
      app.sees('7.25% a year');
      await app.store.saveInterest(
        id,
        Interest(rate: 7000, months: 12, since: testNow),
      );
      await app.settle();
      expect(find.textContaining(' so far'), findsOneWidget);
    });

    appTest('uses the currency of a separate account', (app) async {
      final id = await app.addDollars(opening: 1000);
      await app.store.saveInterest(id, Interest(rate: 1352, since: testNow));
      await app.accounts();
      app.sees(r'Kept separate, +$1');
      await app.store.saveInterest(id, null);
      await app.settle();
      expect(find.text('Kept separate'), findsNWidgets(2));
    });
  });

  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('a small phone with the largest text', const Size(320, 568), 2.0),
    ('a phone on its side', const Size(844, 390), 1.0),
  ]) {
    for (final brightness in ['light', 'dark']) {
      appTest(
        'fits on $name, $brightness',
        size: size,
        textScale: scale,
        now: _january,
        before: (store) async {
          await store.setBrightness(brightness);
          await _inDecember(store);
        },
        (app) async {
          final id = app.store.accounts.last.id;
          await app.store.saveAccount(
            id: id,
            name: 'A name as long as they can be',
            icon: 'bank',
            openingBalance: 123456789990,
          );
          await app.settle();
          await app.tap('Interest');
          await app.scrollTo(find.text('Skip this time'));
          await app.tap(find.byTooltip('Close'));
          await app.store.saveInterest(
            id,
            Interest(rate: 12345, tax: 12345, months: 12, since: _january),
          );
          await app.accounts();
          await app.tap('A name as long as they can be');
          await app.tap('Interest');
          await app.scrollTo(app.field('Rate a year'));
          await app.type('Rate a year', '0');
          await app.scrollTo(app.field('Tax the bank keeps'));
          await app.type('Tax the bank keeps', '100');
          await app.tap('Save');
          await app.scrollTo(find.text('Enter a number below 100'));
          await app.type('Rate a year', '12.345');
          await app.type('Tax the bank keeps', '');
          await app.scrollTo(find.textContaining('if the balance stays'));
        },
      );
    }
  }
}
