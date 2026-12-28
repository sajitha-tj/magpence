import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

void main() {
  appTest('adds an expense with everything filled in', (app) async {
    await app.add();
    app.sees('Add transaction');
    app.sees('Today');
    await app.keys('1200+350×2');
    app.sees('1200+350×2');
    app.sees('Rs 1,900');
    await app.tap('Category');
    app.doesNotSee('Salary');
    await app.tap('Groceries');
    await app.tap('Tags');
    await app.type('New tag', '#home');
    await app.tap('Add');
    await app.tap('Done');
    app.sees('#home');
    await app.type('Note', '  Weekly shop ');
    await app.tap('Save');

    app.sees('Saved Rs 1,900');
    final e = app.store.entries.single;
    expect(e.type, EntryType.expense);
    expect(e.amount, 1900000);
    expect(e.categoryId, 'expense-groceries');
    expect(e.accountId, cash);
    expect(e.note, 'Weekly shop');
    expect(e.when, testNow);
    expect(app.store.tag(e.tagIds.single)!.name, 'home');
  });

  appTest('adds income, with the income categories', (app) async {
    await app.add();
    await app.tap('Income');
    await app.keys('5000');
    await app.tap('Category');
    app.doesNotSee('Groceries');
    await app.tap('Freelance');
    await app.tap('Save');
    final e = app.store.entries.single;
    expect(e.type, EntryType.income);
    expect(e.categoryId, 'income-freelance');
    expect(app.store.balanceOf(cash), 5000000);
  });

  appTest('keeps the category when the type is switched back', (app) async {
    await app.add();
    await app.tap('Category');
    await app.tap('Transport');
    await app.tap('Income');
    app.doesNotSee('Transport');
    await app.tap('Expense');
    app.sees('Transport');
  });

  appTest('transfers between two accounts', (app) async {
    await app.store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
    final bank = app.store.accounts.last.id;
    await app.add();
    await app.tap('Transfer');
    app.doesNotSee('Category');
    await app.keys('200');
    await app.tap('Save');
    final e = app.store.entries.single;
    expect(e.type, EntryType.transfer);
    expect(e.categoryId, isNull);
    expect((e.accountId, e.toAccountId), (cash, bank));
  });

  for (final (side, name) in [
    ('From account', 'Bank'),
    ('To account (not counted as spending)', 'Cash'),
  ]) {
    appTest('swaps the accounts when "$side" gets the other one', (app) async {
      await app.store.saveAccount(
        name: 'Bank',
        icon: 'bank',
        openingBalance: 0,
      );
      final bank = app.store.accounts.last.id;
      await app.add();
      await app.tap('Transfer');
      await app.keys('200');
      await app.tap(side);
      await app.tap(find.widgetWithText(ListTile, name));
      await app.tap('Save');
      final e = app.store.entries.single;
      expect((e.accountId, e.toAccountId), (bank, cash));
    });
  }

  appTest('says a transfer needs a second account', (app) async {
    await app.add();
    await app.tap('Transfer');
    await app.keys('200');
    await app.tap('Save');
    app.sees('A transfer needs a second account. Add one in Accounts.');
    expect(app.store.entries, isEmpty);
  });

  for (final (keys, message) in [
    ('', 'Enter an amount above zero'),
    ('3-10', 'Enter an amount above zero'),
    ('5÷0', 'That divides by zero'),
    ('999999999999×9', 'That amount is too large'),
  ]) {
    appTest('will not save "$keys"', (app) async {
      await app.add();
      await app.keys(keys);
      await app.tap('Save');
      app.sees(message);
      app.sees('Add transaction');
      expect(app.store.entries, isEmpty);
    });
  }

  appTest('picks another date and time', (app) async {
    await app.add();
    await app.keys('10');
    await app.tap('Date');
    await app.tap('15');
    await app.tap('OK');
    app.sees('Tue 15 Dec');
    await app.tap('Time');
    await app.tap('AM');
    await app.tap('OK');
    await app.tap('Save');
    expect(app.store.entries.single.when, DateTime(2026, 12, 15, 1, 45));
  });

  appTest('takes back a new record with Undo', (app) async {
    await app.add();
    await app.keys('10');
    await app.tap('Save');
    expect(app.store.entries, hasLength(1));
    await app.tap('Undo');
    expect(app.store.entries, isEmpty);
    expect(app.store.trash, isEmpty);
  });

  appTest('opens a record with its details and changes only those that are '
      'edited', (app) async {
    final tag = await app.store.addTag('work');
    final when = DateTime(2026, 12, 3, 9, 5);
    await app.save([
      record(
        1250.5,
        id: 'a',
        category: transport,
        note: 'Taxi',
        tags: [tag],
        when: when,
      ),
    ]);
    await app.tab('Transactions');
    await app.tap('Taxi');
    app.sees('Edit transaction');
    app.sees('Rs 1,250.50');
    app.sees('Transport');
    app.sees('#work');
    app.sees('Thu 3 Dec');
    app.sees('9:05 AM');
    await app.keys('⌫⌫⌫⌫⌫⌫⌫800');
    await app.tap('Save changes');

    final e = app.store.entries.single;
    expect(e.id, 'a');
    expect(e.amount, 800000);
    expect(e.categoryId, transport);
    expect(e.note, 'Taxi');
    expect(e.tagIds, [tag]);
    expect(e.when, when);

    await app.tap('Undo');
    expect(app.store.entries.single.amount, 1250500);
  });

  appTest('closing without saving changes nothing', (app) async {
    await app.save([record(10, note: 'Tea')]);
    await app.tab('Transactions');
    await app.tap('Tea');
    await app.keys('99');
    await app.button('Close');
    expect(app.store.entries.single.amount, 10000);
  });

  appTest('deletes a record, and brings it back with Undo', (app) async {
    await app.save([record(10, note: 'Tea')]);
    await app.tab('Transactions');
    await app.tap('Tea');
    await app.button('Delete transaction');
    app.doesNotSee('Tea');
    expect(app.store.trash, hasLength(1));
    await app.tap('Undo');
    app.sees('Tea');
    expect(app.store.trash, isEmpty);
  });

  appTest('starts with the account that was used last', (app) async {
    await app.store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
    final bank = app.store.accounts.last.id;
    await app.save([record(10, account: bank)]);
    await app.add();
    app.sees('Bank');
    app.doesNotSee('Cash');
  });

  appTest('a currency without decimals takes none', currency: 'JPY', (
    app,
  ) async {
    await app.add();
    await app.keys('12.5');
    app.sees('¥125');
  });
}
