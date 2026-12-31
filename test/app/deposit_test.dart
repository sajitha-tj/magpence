import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/interest.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/lock.dart';
import 'widgets_test.dart' show tapWidget;

final _start = DateTime(2026, 9, 15), _end = DateTime(2027, 9, 15);
final _maturity = DateTime(2027, 9, 15, 9);

/// Fixed gets $50 from Bank on the 15th of each month, from September on.
Future<void> _deposit(
  AppStore store, {
  int days = 365,
  bool separate = false,
}) async {
  await withClock(Clock.fixed(_start), () async {
    await store.setCurrency('USD');
    await store.saveAccount(
      name: 'Bank',
      icon: 'bank',
      openingBalance: 5000000,
    );
    final bank = store.accounts.last.id;
    await store.saveAccount(
      name: 'Fixed',
      icon: 'coins',
      openingBalance: 0,
      separate: separate,
    );
    final id = store.accounts.last.id;
    await store.saveInterest(
      id,
      Interest(rate: 5000, since: _start, term: (start: _start, end: _end)),
    );
    await store.saveRecurring(
      Recurring(
        id: 'monthly',
        type: EntryType.transfer,
        amount: 50000,
        accountId: bank,
        toAccountId: id,
        categoryId: other,
        start: _start,
        end: DateTime(2027, 8, 15),
        remind: false,
      ),
    );
  });
  await store.catchUp();
}

/// The same with all of its interest approved.
Future<void> _approved(AppStore store) async {
  await _deposit(store);
  while (store.pending.isNotEmpty) {
    final all = store.pending.toList()
      ..sort((a, b) => a.when.compareTo(b.when));
    await store.approve(all.first.id);
  }
}

String _fixed(AppStore store) => store.accounts.last.id;

Future<void> _openRecurring(AppDriver app) async {
  await app.tab('Settings');
  await app.tap('Recurring');
}

Future<void> _openInterest(AppDriver app, [String account = 'Fixed']) async {
  await app.accounts();
  await app.tap(account);
  await app.tap('Interest');
}

void main() {
  Finder dialog(String text) =>
      find.descendant(of: find.byType(Dialog), matching: find.text(text));

  group('A recurring transfer', () {
    appTest('is added, shown and changed', (app) async {
      await app.addAccount('Bank');
      await _openRecurring(app);
      await app.tap('Add a recurring transaction');
      await app.tap('Transfer');
      app
        ..sees('From')
        ..sees('To')
        ..doesNotSee('Category')
        ..doesNotSee('Remind me')
        ..doesNotSee('Counts as spending in');
      await app.type('Amount (Rs)', '100');
      await app.tap('Save');
      final r = app.store.recurring.single;
      expect((r.type, r.amount), (EntryType.transfer, 100000));
      expect((r.accountId, r.toAccountId), (cash, app.store.accounts.last.id));
      expect(r.asks, isFalse);
      app
        ..sees('Transfer to Bank')
        ..sees('Monthly on the 28th, Cash to Bank');
      await app.tap('Transfer to Bank');
      // Picking the other one swaps them.
      await app.tap('Cash');
      await app.tap(find.text('Bank').last);
      await app.tap('Save changes');
      expect(app.store.recurring.single.toAccountId, cash);
      expect(app.store.records.single.toAccountId, isNot(cash));
    });

    appTest('needs a second account', (app) async {
      await _openRecurring(app);
      await app.tap('Add a recurring transaction');
      await app.tap('Transfer');
      await app.type('Amount (Rs)', '100');
      await app.tap('Save');
      app.sees('A transfer needs a second account. Add one in Accounts.');
      expect(app.store.recurring, isEmpty);
    });

    appTest('to dollars asks first, unless told otherwise', (app) async {
      await app.addDollars();
      await _openRecurring(app);
      await app.tap('Add a recurring transaction');
      await app.tap('Transfer');
      app
        ..sees('Counts as spending in')
        ..sees(
          'What leaves Cash is worked out on each date, with your rate then.',
        );
      await app.type(r'Arrives ($)', '10');
      await app.tap('Save');
      final r = app.store.recurring.single;
      expect((r.amount, r.asks), (10000, true));
      expect(app.store.pending.single.amount, 3300000);
      app.sees(r'$10');
      await app.back();
      await app.tab('Home');
      await app.tap(find.byTooltip('Approve'));
      expect(app.store.pending, isEmpty);
      expect(app.store.records.single.toAmount, 10000);
    });

    appTest('without a rate is opened by the tick', (app) async {
      final usd = await app.addDollars(rate: null);
      await app.store.saveRecurring(
        Recurring(
          id: 'move',
          type: EntryType.transfer,
          amount: 10000,
          accountId: cash,
          toAccountId: usd,
          categoryId: food,
          start: DateTime(2026, 12, 28),
          remind: false,
        ),
      );
      await app.settle();
      await app.tap(find.byTooltip('Approve'));
      app.sees('Check move');
      await app.tap('Approve');
      expect(app.store.pending, hasLength(1));
      await app.type('Sent (Rs)', '3400');
      await app.tap('Approve');
      final e = app.store.records.single;
      expect((e.amount, e.toAmount), (3400000, 10000));
      app.sees('Approved');
      await app.tap('Undo');
      expect(app.store.pending.single.amount, 0);
    });

    appTest('stops with its account, which says so', (app) async {
      final bank = await app.addAccount('Bank');
      await app.store.saveRecurring(
        Recurring(
          id: 'move',
          type: EntryType.transfer,
          amount: 10000,
          accountId: cash,
          toAccountId: bank,
          categoryId: food,
          start: DateTime(2027, 1, 5),
        ),
      );
      await app.store.archiveAccount(bank);
      await app.settle();
      app.doesNotSee('Transfer to Bank');
      await _openRecurring(app);
      app.sees('Transfer to Bank');
      expect(find.textContaining('5 Jan'), findsNothing);
    });
  });

  group('The interest page', () {
    appTest(
      'sets up a deposit',
      now: DateTime(2026, 9, 15, 9),
      before: (store) async {
        await store.setCurrency('USD');
        await store.saveAccount(
          name: 'Fixed',
          icon: 'coins',
          openingBalance: 50000,
        );
      },
      (app) async {
        await _openInterest(app);
        await app.tap('Earns interest');
        await app.type('Rate a year', '5');
        await app.tap('Fixed deposit');
        app
          ..sees('The deposit')
          ..sees('15 Sep 2026')
          ..sees('12 months')
          ..sees('15 September 2027')
          ..doesNotSee('Worked out on');
        await app.scrollTo(find.textContaining('interest still to come'));
        app.sees(
          r'About $52.57 on 15 September 2027. That includes $2.57 interest '
          'still to come.',
        );
        await app.tap('12 months');
        await app.tap('6 months');
        app.sees('15 March 2027');
        await app.tap('6 months');
        await app.tap('Another number');
        await app.type('Months', '0');
        await app.tap('Use this');
        app.sees('Enter 1 to 600 months');
        await app.type('Months', '7');
        await app.tap('Use this');
        app.sees('15 April 2027');
        await app.tap('15 April 2027');
        await app.tap(find.text('20').last);
        await app.tap('OK');
        app.sees('7 months, 5 days');
        await app.tap('At the end');
        await app.tap('Save');
        app.sees('5%, at the end, on 20 Apr 2027');
        final i = app.store.interestOf(_fixed(app.store))!;
        expect(i.months, 0);
        expect(i.term!.end, DateTime(2027, 4, 20));
        // It can go back to savings.
        await app.tap('Interest');
        await app.tap('Savings');
        app
          ..sees('Worked out on')
          ..doesNotSee('The deposit');
        await app.tap('Save');
        app.sees('5%, every month');
        expect(app.store.interestOf(_fixed(app.store))!.term, isNull);
      },
    );

    appTest(
      'adds the monthly transfer',
      before: (store) async {
        await _deposit(store);
        await store.removeRecurring('monthly');
      },
      (app) async {
        await _openInterest(app);
        await app.tap('Add a monthly transfer');
        app
          ..sees('From')
          ..sees('Fixed')
          ..sees('Fri 15 Jan 2027')
          ..sees('Sun 15 Aug 2027');
        await app.type(r'Amount ($)', '50');
        await app.tap('Save');
        final r = app.store.recurring.single;
        expect(
          (r.type, r.toAccountId),
          (EntryType.transfer, _fixed(app.store)),
        );
        expect(
          (r.start, r.end),
          (DateTime(2027, 1, 15), DateTime(2027, 8, 15)),
        );
        expect(app.store.recurring.single.addedUntil, isNotNull);
        app
          ..sees('Added every month, from Recurring')
          ..sees(r'$50 from Cash');
        await app.tap('Added every month, from Recurring');
        app.sees('Edit recurring');
      },
    );

    appTest('counts what is still to come', before: _deposit, (app) async {
      await _openInterest(app);
      app.sees(r'$50 from Bank');
      await app.scrollTo(find.textContaining('interest still to come'));
      app.sees(
        r'About $616.53 on 15 September 2027. That includes $16.53 interest '
        'still to come.',
      );
    });
  });

  appTest('Approving names the days of a deposit', before: _deposit, (
    app,
  ) async {
    final first = app.store.pending.reduce(
      (a, b) => a.when.isBefore(b.when) ? a : b,
    );
    expect(first.when, DateTime(2026, 10, 15));
    await tapWidget(
      app,
      'interest:interest-${_fixed(app.store)}-2026-09-15:2026-10-14',
    );
    expect(dialog('15 Sep to 14 Oct, 30 days'), findsOneWidget);
    expect(dialog(r'$0.21'), findsOneWidget);
    expect(dialog('Thu 15 Oct'), findsOneWidget);
  });

  group('The Accounts page', () {
    appTest('says when it matures', before: _approved, (app) async {
      await app.accounts();
      app.sees(r'+0.36, matures Sep 2027');
    });

    appTest('says that it has matured', before: _approved, now: _maturity, (
      app,
    ) async {
      await app.accounts();
      app.sees('Matured 15 Sep 2027');
      final text = find.text('Matured 15 Sep 2027');
      final span = app.tester.widget<Text>(text).textSpan! as TextSpan;
      expect(span.style!.color, app.tester.element(text).colors.goldText);
    });
  });

  group('Once it has matured', () {
    appTest(
      'Home asks, and nothing changes until then',
      before: _approved,
      now: _maturity,
      (app) async {
        await app.seesIn('Waiting for approval', 'Fixed has matured');
        app.sees(r'Say what happens to the $616.53');
        await app.tap('Fixed has matured');
        expect(dialog(r'It should hold about $616.53 now.'), findsOneWidget);
        expect(dialog('For another 12 months'), findsOneWidget);
        await app.tap('Ask me later');
        expect(find.byType(Dialog), findsNothing);
        app.sees('Fixed has matured');
      },
    );

    appTest(
      'it starts again once that is saved',
      before: _approved,
      now: _maturity,
      (app) async {
        await app.tap('Fixed has matured');
        await app.tap('It started again');
        app
          ..sees('Interest on Fixed')
          ..sees('15 Sep 2027')
          ..sees('12 months')
          ..sees('15 September 2028');
        await app.button('Close');
        app.sees('Fixed has matured');
        await app.tap('Fixed has matured');
        await app.tap('It started again');
        await app.tap('Save');
        app.doesNotSee('Fixed has matured');
        final i = app.store.interestOf(_fixed(app.store))!;
        expect(i.term, (start: _end, end: DateTime(2028, 9, 15)));
      },
    );

    appTest(
      'its money is moved, with Undo',
      before: _approved,
      now: _maturity,
      (app) async {
        await app.tap('Fixed has matured');
        await app.tap('I moved the money');
        app.sees('Move money');
        expect(find.widgetWithText(TextField, '616.53'), findsOneWidget);
        await app.button('Close');
        app.sees('Fixed has matured');
        await app.tap('Fixed has matured');
        await app.tap('I moved the money');
        await app.tap('Save');
        expect(app.store.balanceOf(_fixed(app.store)), 0);
        app.doesNotSee('Fixed has matured');
        await app.tap('Undo');
        expect(app.store.balanceOf(_fixed(app.store)), 616530);
        app.sees('Fixed has matured');
      },
    );

    for (final cross in [true, false]) {
      appTest(
        'it stays, with Undo${cross ? ', from the cross' : ''}',
        before: _approved,
        now: _maturity,
        (app) async {
          if (cross) {
            await app.button('It stays where it is');
          } else {
            await app.tap('Fixed has matured');
            await app.tap('It stays where it is');
          }
          app
            ..sees('No more interest on Fixed')
            ..doesNotSee('Fixed has matured');
          expect(app.store.interestOf(_fixed(app.store)), isNull);
          await app.tap('Undo');
          app.sees('Fixed has matured');
        },
      );
    }

    appTest(
      'the last interest comes first',
      before: (store) async {
        await _approved(store);
        final last = store.records.where((e) => e.isInterest).first;
        await store.unapprove(last.id);
      },
      now: _maturity,
      (app) async {
        await app.tap('Fixed has matured');
        expect(dialog(r'It should hold about $616.53 now.'), findsOneWidget);
        await app.tap(dialog(r'Interest of $2.61 still waits'));
        await app.tap(find.text('Approve').last);
        expect(app.store.pending, isEmpty);
        expect(dialog(r'Interest of $2.61 still waits'), findsNothing);
        expect(dialog('It started again'), findsOneWidget);
      },
    );

    appTest(
      'what waits is offered first, and can be left',
      before: (store) async {
        await _deposit(store);
        for (final n in [7, 8]) {
          await store.unapprove('monthly-2027-0$n-15');
        }
      },
      now: _maturity,
      (app) async {
        await app.tap('Fixed has matured');
        expect(dialog(r'It should hold about $616.53 now.'), findsOneWidget);
        await app.tap(dialog('2 records still wait'));
        expect(dialog('2 records still wait'), findsNothing);
        expect(app.store.waitingIn(_fixed(app.store)), isEmpty);
        await app.store.unapprove('monthly-2027-08-15');
        await app.settle();
        expect(dialog(r'$50 still waits'), findsOneWidget);
        await app.tap('It stays where it is');
        app.sees('No more interest on Fixed');
        expect(app.store.waitingIn(_fixed(app.store)), hasLength(1));
      },
    );

    appTest(
      'the last interest is there when the app was open past midnight',
      before: (store) async {
        await withClock(
          Clock.fixed(DateTime(2027, 9, 14, 23, 59)),
          () => _approved(store),
        );
      },
      now: _maturity,
      (app) async {
        await tapWidget(app, 'matured:${_fixed(app.store)}');
        expect(dialog(r'Interest of $2.61 still waits'), findsOneWidget);
      },
    );

    late FakeLock phone;
    appTest(
      'a tap on its reminder waits for the lock',
      before: (store) async {
        phone = FakeLock();
        await _approved(store);
        await store.setAppLock(true);
      },
      now: _maturity,
      (app) async {
        final link = 'matured:${_fixed(app.store)}';
        await tapWidget(app, link);
        app.sees('Magpence is locked');
        expect(find.byType(Dialog), findsNothing);
        phone.answer = 'passed';
        await app.tap('Unlock');
        expect(dialog('Fixed has matured'), findsOneWidget);
        await app.tap(dialog('It stays where it is'));
        await tapWidget(app, link);
        expect(find.byType(Dialog), findsNothing);
        app.sees('That deposit isn’t waiting any more');
        await tapWidget(app, 'matured:nobody');
        expect(find.byType(Dialog), findsNothing);
      },
    );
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
        now: _maturity,
        before: (store) async {
          await store.setBrightness(brightness);
          await _deposit(store);
          final id = _fixed(store);
          await store.saveAccount(
            id: id,
            name: 'A name as long as they can be',
            icon: 'coins',
            openingBalance: 123456789990,
          );
          await dollars(store, rate: null);
        },
        (app) async {
          const long = 'A name as long as they can be';
          await app.tap('$long has matured');
          await app.scrollTo(find.text('Ask me later'));
          await app.tap('It started again');

          await app.tap('12 months');
          await app.tap('Another number');
          await app.type('Months', '');
          await app.tap('Use this');
          await app.type('Months', '599');
          await app.tap('Use this');
          await app.tap('Add a monthly transfer');
          await app.scrollTo(find.text('Ask me first'));
          await app.button('Close');
          await app.scrollTo(find.text('At the end'));
          await app.scrollTo(find.textContaining('interest still to come'));
          await app.button('Close');
          await app.accounts();
          await app.scrollTo(find.text('Matured 15 Sep 2027'));
          await app.back();
          await app.tap('Recurring');
          await app.scrollTo(find.text('Transfer to $long'));
        },
      );
    }
  }
}
