import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

const _bankText =
    '[{"currencyCode":"USD","buyingRate":330.25,"sellingRate":337.5,"displayOrder":11}]';

void main() {
  Future<void> openDollars(AppDriver app) async {
    await app.accounts();
    await app.tap('USD savings');
  }

  appTest('an account in dollars is added with its rate', (app) async {
    await app.store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
    await app.accounts();
    await app.tap('Add an account');
    await app.type('Name', 'USD savings');
    await app.tap('Currency');
    await app.type('Search currencies', 'USD');
    await app.tap('US dollar');
    app.sees('Always on for an account in another currency.');
    await app.type(r'Opening balance ($)', '1605');
    await app.type(r'Your rate for $1 (Rs)', 'abc');
    await app.tap('Save');
    app.sees('Enter a rate, like 329.15');
    await app.type(r'Your rate for $1 (Rs)', '330');
    await app.tap('Save');
    expect(find.text('Kept separate'), findsNWidgets(2));
    app.sees(r'$1,605');
    // Next to the account, and twice in the card as nothing else is there.
    expect(find.text('≈ Rs 529,650'), findsNWidgets(3));
    app.sees(r'$1 = Rs 330, your rate of 28 Dec');
    // The total leaves it out.
    await app.seesIn('Total balance', 'Rs 0');
    await app.back();
    await app.tab('Home');
    app.doesNotSee('USD savings');
    await app.tab('Analytics');
    app.doesNotSee('USD savings');
  });

  appTest('the total says what is kept separate', (app) async {
    await app.save([record(1000.5, type: EntryType.income)]);
    await app.accounts();
    app.doesNotSee('All together');
    await app.back();
    // In the same currency there is nothing to guess.
    await app.store.saveAccount(
      name: 'Rainy days',
      icon: 'bank',
      openingBalance: 500000,
      separate: true,
    );
    await app.accounts();
    await app.seesIn('Total balance', 'Rs 1,000.50');
    await app.seesIn('Total balance', 'All together');
    await app.seesIn('Total balance', 'Rs 500');
    await app.seesIn('Total balance', 'Rs 1,500.50');
    await app.addDollars(opening: 1000);
    await app.seesIn('Total balance', '≈ Rs 330,500');
    await app.seesIn('Total balance', '≈ Rs 331,501');
    // Without a rate, money is named as it is.
    await app.store.saveAccount(
      name: 'Euro',
      icon: 'bank',
      openingBalance: 200000,
      currency: 'EUR',
      separate: true,
    );
    await app.settle();
    await app.seesIn('Total balance', '≈ Rs 330,500\n+ €200');
    await app.seesIn('Total balance', '≈ Rs 331,501\n+ €200');
  });

  appTest('money is moved out, and counts as income', (app) async {
    await app.addDollars();
    await openDollars(app);
    await app.tap('Move money');
    app.sees('From');
    await app.type(r'Sent ($)', '365');
    // Filled in from the rate until it is typed.
    expect(find.text('120450'), findsOneWidget);
    await app.type('Received (Rs)', '120139');
    app.sees(r'You get Rs 329.15 for $1. This becomes your rate.');
    app.sees(
      'Rs 120,139 counts as income in December, in Cash. '
      'What is in USD savings doesn’t count.',
    );
    await app.tap('Counts as income in');
    await app.tap('Freelance');
    await app.type('Note', 'For rent');
    await app.tap('Save');
    app.sees(r'$1,240');
    app.sees('For rent');
    app.sees('To Cash, Rs 120,139 received');
    app.sees(r'−$365');

    await app.tap('For rent');
    app.sees('Received');
    app.sees('Income in');
    await app.tap(find.widgetWithText(FilledButton, 'Edit'));
    app.sees('Edit move');
    await app.type('Received (Rs)', '120000');
    await app.tap('Save changes');
    expect(app.store.entries.single.amount, 120000000);

    await app.back();
    await app.back();
    await app.tab('Transactions');
    app.sees('For rent');
    app.sees('Freelance, USD savings to Cash');
    expect(find.text('+120,000'), findsWidgets);
    await app.tap('For rent');
    app.sees('USD savings to Cash');
    await app.tap(find.widgetWithText(FilledButton, 'Edit'));
    app.sees('Edit move');
    // The choice is remembered.
    expect(
      app.store.category(app.store.movedCategory(EntryType.income))!.name,
      'Freelance',
    );
  });

  appTest('money is moved in, and counts as spending', (app) async {
    await app.addDollars();
    await openDollars(app);
    await app.tap('Move money');
    await app.tap('To');
    // Picking the account it comes from swaps the two.
    await app.tap(
      find.descendant(
        of: find.byType(Dialog),
        matching: find.text('USD savings'),
      ),
    );
    await app.type('Sent (Rs)', '33100');
    await app.type(r'Received ($)', '100');
    app.sees(r'You pay Rs 331 for $1. This becomes your rate.');
    app.sees('Counts as spending in');
    await app.tap('Save');
    app.sees(r'+$100');
    app.sees('From Cash');
    app.sees('Rs 33,100 sent');
    expect(app.store.entries.single.type, EntryType.expense);
  });

  appTest('a move needs its amounts', (app) async {
    await app.addDollars(rate: null);
    await openDollars(app);
    app.sees(r'No rate for $1 yet. Tap to add one.');
    await app.tap('Move money');
    await app.type(r'Sent ($)', '0');
    await app.tap('Save');
    app.sees('Enter an amount above zero');
    app.sees('Enter an amount, like 1250.50');
    expect(app.store.records, isEmpty);
  });

  appTest('pay in dollars is only in its account', (app) async {
    await app.addDollars();
    await openDollars(app);
    await app.tap('Add record');
    app.sees('Add to USD savings');
    app.doesNotSee('Transfer');
    app.doesNotSee('Account');
    await app.tap('Income');
    await app.keys('800');
    app.sees(r'$800');
    await app.tap('Save');
    app.sees(r'Saved $800');
    app.sees(r'$2,405');
    app.sees(r'+$800');
    expect(app.store.entries, isEmpty);
    expect(app.store.defaultAccount.id, cash);
  });

  appTest('a transfer to a separate account asks for both amounts', (
    app,
  ) async {
    await app.store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
    await app.addDollars();
    await app.add();
    // An expense can't be put there.
    await app.tap('Account');
    app.doesNotSee('USD savings');
    await app.tap(find.byTooltip('Close').last);
    await app.keys('3300');
    await app.tap('Transfer');
    await app.tap('To account (not counted as spending)');
    await app.tap('USD savings');
    app.sees('Move money');
    expect(find.text('3300'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
    await app.tap('Save');
    expect(app.store.records.single.toAmount, 10000);
  });

  appTest('a record that becomes such a transfer stays one record', (
    app,
  ) async {
    await app.addDollars();
    await app.save([record(3300, id: 'a', note: 'Oops')]);
    await app.tab('Transactions');
    await app.edit('Oops');
    await app.tap('Transfer');
    await app.tap('To account (not counted as spending)');
    await app.tap('USD savings');
    app.sees('Edit move');
    await app.tap('Save changes');
    final saved = app.store.records.single;
    expect((saved.id, saved.note), ('a', 'Oops'));
    expect((saved.amount, saved.toAmount), (3300000, 10000));
    await app.tap('Undo');
    expect(app.store.records.single.type, EntryType.expense);
    expect(app.store.records.single.toAmount, isNull);
  });

  appTest('an account in rupees can be kept separate too', (app) async {
    final id = await app.addAccount('Savings', opening: 500);
    await app.save([record(20, account: id)]);
    await app.accounts();
    await app.tap('Savings');
    await app.tap('Keep separate');
    app.sees(
      'Its 1 record will no longer count, also in past months. Money moved '
      'in or out of it will.',
    );
    await app.tap('Save');
    expect(find.text('Kept separate'), findsNWidgets(2));
    expect(app.store.entries, isEmpty);
    // The only one that counts has to stay.
    await app.tap('Cash');
    app.sees('Not possible for the only account that counts.');
    app.doesNotSee('Remove account');
    await app.button('Close');

    await app.tap('Savings');
    await app.tap('Move money');
    app.doesNotSee('Received (Rs)');
    await app.type('Amount (Rs)', '100');
    app.sees(
      'Rs 100 counts as income in December, in Cash. '
      'What is in Savings doesn’t count.',
    );
    await app.tap('Save');
    await app.button('Edit account');
    await app.tap('Keep separate');
    await app.tap('Save');
    app.sees('Total balance');
    expect(app.store.isSeparate(id), isFalse);
  });

  appTest('an unused account in dollars can be removed', (app) async {
    await app.addDollars();
    await openDollars(app);
    await app.button('Edit account');
    await app.tap('Remove account');
    app.sees('Total balance');
    app.doesNotSee('USD savings');
  });

  group('live rates', () {
    final opened = <Uri>[];
    var offline = false;
    String? bankText;
    Future<String?> fetch(Uri address) async {
      opened.add(address);
      if (offline) throw const SocketException('');
      return address.host == 'rates.bank.lk'
          ? bankText
          : '[{"date":"2026-12-28","base":"USD","quote":"LKR","rate":333.75}]';
    }

    setUp(() {
      opened.clear();
      offline = false;
      bankText = _bankText;
    });

    appTest('ask first, and open nothing before the answer', fetch: fetch, (
      app,
    ) async {
      await app.addDollars();
      await app.tab('Settings');
      await app.tap('Currency');
      app.sees('Off. The app doesn’t use the internet.');
      await app.tap('Live exchange rates');
      app.sees('Use the internet for rates?');
      expect(opened, isEmpty);
      await app.tap('Not now');
      expect((opened.isEmpty, app.store.liveRates), (true, false));
      await app.tap('Live exchange rates');
      await app.tap('Turn on live rates');
      app.sees('On. Looked up at frankfurter.dev, at most once a day.');
      expect(opened, hasLength(1));
      app.sees('Rs 333.75');
      app.sees('Frankfurter, 28 Dec');
      await app.tap('Live exchange rates');
      app.sees('Off. The app doesn’t use the internet.');
      app.doesNotSee('Rs 333.75');
    });

    appTest('can come from the address of a bank', fetch: fetch, (app) async {
      await app.addDollars();
      await app.store.setLiveRates(true);
      await app.tab('Settings');
      await app.tap('Currency');
      await app.tap('US dollar');
      await app.tap('My bank');
      await app.type('Address for US dollar', 'http://rates.bank.lk/api');
      opened.clear();
      final look = find.widgetWithText(FilledButton, 'Agree and look up rates');
      expect(app.tester.widget<FilledButton>(look).onPressed, isNull);
      await app.type('Address for US dollar', 'https://rates.bank.lk/api');
      app.sees(
        'Magpence will contact rates.bank.lk at most once a day. Your '
        'amounts and records stay on your phone.',
      );
      expect(opened, isEmpty);

      bankText = '<html>';
      await app.tap(look);
      expect(
        find.textContaining('can’t find a rate for USD there'),
        findsOneWidget,
      );
      // This site has been agreed to now.
      final again = find.widgetWithText(FilledButton, 'Look up rates');
      offline = true;
      await app.tap(again);
      expect(find.textContaining('can’t be reached'), findsOneWidget);
      offline = false;
      bankText = _bankText;
      await app.tap(again);
      app.sees(r'Which one is $1 in LKR?');
      // The position in the list is no rate.
      app.doesNotSee('USD, display order');
      await app.tap('USD, buying rate');
      app.doesNotSee(r'$1 is Rs 330.25.');
      await app.tap('Use this rate');
      app.sees('rates.bank.lk, 28 December 2026');
      await app.back();
      app.sees('On. Looked up at rates.bank.lk, at most once a day.');
      app.sees('rates.bank.lk, 28 Dec');
      // Turning it off and on again names the bank as well.
      await app.tap('Live exchange rates');
      await app.tap('Live exchange rates');
      expect(
        find.textContaining('at frankfurter.dev and rates.bank.lk, at most'),
        findsOneWidget,
      );
      await app.tap('Turn on live rates');
      app.sees('Rs 330.25');

      bankText = '{}';
      await withClock(
        Clock.fixed(testNow.add(const Duration(days: 1))),
        app.store.refreshRates,
      );
      await app.settle();
      app.sees(
        'US dollar: Couldn’t read your bank’s rate. Using your own rate from '
        '28 December.',
      );
      await app.tap('US dollar');
      await app.tap('Frankfurter');
      app.sees('Rs 333.75');
    });

    appTest('are looked up while adding an account', fetch: fetch, (app) async {
      await app.accounts();
      Future<void> pickDollars(String name) async {
        await app.tap('Add an account');
        await app.type('Name', name);
        await app.tap('Currency');
        await app.type('Search currencies', 'USD');
        await app.tap('US dollar');
      }

      await pickDollars('USD savings');
      expect(opened, isEmpty, reason: 'Live rates are off');
      await app.tap('Or look up live rates');
      expect(opened, isEmpty);
      offline = true;
      await app.tap('Turn on live rates');
      expect(opened, hasLength(1));
      expect(find.textContaining('Couldn’t look up'), findsOneWidget);
      app.sees(r'Your rate for $1 (Rs)');
      await app.tester.binding.handlePopRoute();
      await app.settle();

      offline = false;
      await pickDollars('USD savings');
      expect(opened, hasLength(2));
      expect(find.textContaining('333.75'), findsNothing);
      app.doesNotSee(r'Your rate for $1 (Rs)');
      await app.type(r'Opening balance ($)', '100');
      await app.tap('Save');
      expect(find.text('≈ Rs 33,375'), findsWidgets);
      expect(opened, hasLength(2));
      expect(app.store.ownRate('USD'), isNull);
    });

    appTest('are not needed for a currency', fetch: fetch, (app) async {
      await app.addDollars(rate: null);
      await app.store.saveAccount(
        name: 'Euro savings',
        icon: 'bank',
        openingBalance: 0,
        currency: 'EUR',
        separate: true,
      );
      await app.store.setOwnRate('EUR', 350);
      await app.tab('Settings');
      await app.tap('Currency');
      app.sees('No rate yet');
      // With live rates off, a source on the internet asks first.
      await app.tap('US dollar');
      app.sees('Used when there is no internet, or when live rates are off.');
      await app.tap('Frankfurter');
      app.sees('Use the internet for rates?');
      expect(opened, isEmpty);
      await app.tap('Turn on live rates');
      app.sees('Rs 333.75');
      // Without a rate of your own yet, it asks for one.
      await app.tap('My own rate');
      app.sees(r'Your rate for $1');
      await app.type(r'$1 in LKR', '320');
      await app.tap('Save');
      app.sees('Your own rate, 28 December 2026');
      await app.back();
      app.sees('Rs 320');
      // The other currency keeps its own source.
      expect(app.store.usesOwnRate('EUR'), isFalse);
      opened.clear();
      await withClock(
        Clock.fixed(testNow.add(const Duration(days: 1))),
        app.store.refreshRates,
      );
      expect(opened.single.query, contains('EUR'));
    });

    appTest('from a bank are checked and converted', fetch: fetch, (app) async {
      await app.addDollars();
      await app.store.saveAccount(
        name: 'Yen',
        icon: 'bank',
        openingBalance: 0,
        currency: 'JPY',
        separate: true,
      );
      await app.store.setOwnRate('JPY', 2.1);
      await app.store.setLiveRates(true);
      bankText = '{"USD":{"buy":330.25,"wrong":900},"JPY":{"buy":"202,4"}}';
      await app.tab('Settings');
      await app.tap('Currency');
      await app.tap('US dollar');
      await app.tap('My bank');
      await app.type('Address for US dollar', 'https://rates.bank.lk/api');
      await app.tap('Agree and look up rates');
      await app.tap('USD, wrong');
      await app.tap('Use this rate');
      app.sees(r'Is $1 really Rs 900?');
      await app.tap('Cancel');
      expect(app.store.bankAddress('USD'), isNull);
      await app.tap('USD, buy');
      await app.tap('Use this rate');
      await app.back();

      // The next currency starts with the same address.
      await app.tap('Japanese yen');
      await app.tap('My bank');
      app.sees('https://rates.bank.lk/api');
      await app.tap('Look up rates');
      await app.tap('JPY, buy');
      app.sees('¥100');
      app.sees('¥1 is Rs 2.024.');
      await app.tap('The bank’s number is for');
      await app.tap('The other way round');
      app.doesNotSee('¥1 is Rs 2.024.');
      await app.tap('The bank’s number is for');
      await app.tap('¥100');
      await app.tap('Use this rate');
      expect(app.store.rateOf('JPY')!.value, closeTo(2.024, 1e-9));
      expect(app.store.rateOf('USD')!.value, 330.25);
    });
  });
}
