import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/ui/balance_check_screen.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

void main() {
  final title = balanceCheckTitle(2026);
  final january = DateTime(2027, 1, 5, 9);

  Finder fieldOf(String id) => find.descendant(
    of: find.byKey(ValueKey(id)),
    matching: find.byType(TextField),
  );

  bool ready(AppDriver app) =>
      app.tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'))
          .onPressed !=
      null;

  appTest('the balances are checked and the records added', now: january, (
    app,
  ) async {
    await app.save([record(1000, type: EntryType.income)]);
    final bank = await app.addAccount('Bank', opening: 200);
    final old = await app.addAccount('Old one', opening: 5);
    await app.store.archiveAccount(old);
    await app.addDollars();
    await app.seesIn('Waiting for approval', title);
    app.sees('Check your balances and add what’s missing');
    await app.tap(title);
    app.doesNotSee('Old one');
    app.doesNotSee('USD savings');
    expect(ready(app), isFalse);

    Future<void> type(String id, String text) async {
      await app.tester.enterText(fieldOf(id), text);
      await app.settle();
    }

    await type(cash, '1,00x');
    app.sees('Enter a number, like 1250.50');
    expect(ready(app), isFalse);
    await type(cash, '1000');
    app.sees('Matches');
    await type(cash, '1002.50');
    app.sees('2.50 not recorded');
    app.doesNotSee('That is a lot. Look for a missed record first.');
    await type(bank, '130');
    app.sees('70 too much in Magpence');
    app.sees('That is a lot. Look for a missed record first.');

    // Closing the summary saves nothing.
    await app.tap('Continue');
    app.sees('Add 2 records?');
    await app.button('Close');
    expect(app.store.entries, hasLength(1));
    await app.tap('Continue');
    expect(find.text('Unrecorded amounts in 2026'), findsNWidgets(2));
    app.sees('+2.50');
    app.sees('−70');
    await app.doubleTap('Add records');
    app.sees('2 records added');
    app.doesNotSee(title);
    expect(app.store.entries, hasLength(3));
    expect(app.store.balanceOf(cash), 1002500);
    expect(app.store.balanceOf(bank), 130000);
    // January stays as it was.
    await app.seesIn('This month', 'Rs 0 saved');
  });

  appTest('balances that match end the check', now: january, (app) async {
    await app.save([record(1000, type: EntryType.income)]);
    await app.button('Check balances');
    await app.tester.enterText(fieldOf(cash), '1000');
    await app.settle();
    await app.tap('Continue');
    app.sees('Your balances match');
    app.doesNotSee(title);
    expect(app.store.entries, hasLength(1));
  });

  appTest('it can wait, or be skipped with a way back', now: january, (
    app,
  ) async {
    await app.save([record(5)]);
    await app.tap(title);
    await app.back();
    app.sees(title);
    await app.button('Skip this year');
    app.doesNotSee(title);
    app.doesNotSee('Waiting for approval');
    await app.tap('Undo');
    await app.tap(title);
    await app.tap('Don’t ask this year');
    app.sees('Skipped for this year');
    app.doesNotSee(title);
  });

  appTest('records that wait are named first', now: january, (app) async {
    await app.save([record(5)]);
    await app.store.saveRecurring(bill(9, start: january, asks: true));
    await app.settle();
    await app.tap(title);
    expect(
      find.textContaining('1 record is waiting for approval on Home'),
      findsOneWidget,
    );
  });

  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('large text', const Size(360, 740), 1.6),
    ('a small phone with the largest text', const Size(320, 568), 2.0),
    ('a phone on its side', const Size(844, 390), 1.0),
  ]) {
    appTest('it fits on $name', now: january, size: size, textScale: scale, (
      app,
    ) async {
      final long = await app.addAccount(
        'A name as long as they can be',
        opening: -123456789.99,
      );
      await app.save([record(1, account: long)]);
      await app.tap(title);
      await app.scrollTo(fieldOf(long));
      await app.tester.enterText(fieldOf(long), '98765432.10');
      app.tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.4);
      await app.settle();
      app.tester.view.viewInsets = FakeViewPadding.zero;
      await app.settle();
      await app.tap('Continue');
      app.sees('Add 1 record?');
      await app.tap('Add records');
      app.sees('1 record added');
    });
  }

  appTest('an account that was archived meanwhile is left out', now: january, (
    app,
  ) async {
    await app.save([record(1000, type: EntryType.income)]);
    final bank = await app.addAccount('Bank', opening: 200);
    await app.tap(title);
    await app.tester.enterText(fieldOf(bank), '300');
    await app.tester.enterText(fieldOf(cash), '1001');
    await app.store.archiveAccount(bank);
    await app.settle();
    app.doesNotSee('Bank');
    await app.tap('Continue');
    app.sees('Add 1 record?');
    await app.tap('Add records');
    expect(app.store.balanceOf(bank), 200000);
    expect(app.store.balanceOf(cash), 1001000);
  });
}
