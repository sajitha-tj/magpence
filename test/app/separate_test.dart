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
      app.doesNotSee('Advanced');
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
      app.sees('Live, 28 December 2026');
      app.sees('Your own rate');
      await app.tap('Live exchange rates');
      app.sees('Off. The app doesn’t use the internet.');
      app.doesNotSee('Rs 333.75');
    });

    appTest('can come from the address of a bank', fetch: fetch, (app) async {
      await app.addDollars();
      await app.store.setLiveRates(true);
      await app.tab('Settings');
      await app.tap('Currency');
      await app.tap('Advanced');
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
      offline = true;
      await app.tap(look);
      expect(find.textContaining('can’t be reached'), findsOneWidget);
      offline = false;
      bankText = _bankText;
      await app.tap(look);
      app.sees(r'Which one is $1 in LKR?');
      // The position in the list is no rate.
      app.doesNotSee('USD, display order');
      await app.tap('USD, buying rate');
      await app.tap('Use this rate');
      app.sees('On. Looked up at rates.bank.lk, at most once a day.');
      app.sees('From rates.bank.lk, 28 December 2026');
      app.sees('Rs 330.25');

      bankText = '{}';
      await withClock(
        Clock.fixed(testNow.add(const Duration(days: 1))),
        app.store.refreshRates,
      );
      await app.settle();
      app.sees(
        'Couldn’t read your bank’s rate. Using your own rate from '
        '28 December.',
      );
      await app.tap('Advanced');
      await app.tap('Go back to frankfurter.dev');
      app.sees('Rs 333.75');
    });
  });
}
