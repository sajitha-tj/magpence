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
    await app.edit('Taxi');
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
    await app.edit('Tea');
    await app.keys('99');
    await app.button('Close');
    expect(app.store.entries.single.amount, 10000);
  });

  appTest('deletes a record, and brings it back with Undo', (app) async {
    await app.save([record(10, note: 'Tea')]);
    await app.tab('Transactions');
    await app.edit('Tea');
    await app.button('Delete transaction');
    app.sees('Delete this transaction?');
    await app.tap('Cancel');
    app.sees('Edit transaction');
    expect(app.store.trash, isEmpty);
    await app.button('Delete transaction');
    await app.tap('Delete');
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

  group('an amount with more decimals than the currency shows', () {
    // Saved in rupees, then opened after changing the currency to yen.
    Future<void> edit(AppDriver app, String shown) async {
      await app.store.setCurrency('JPY');
      await app.tab('Transactions');
      await app.edit('Tea');
      app.sees(shown);
      await app.type('Note', 'Green tea');
      await app.tap('Save changes');
      expect(app.store.entries.single.note, 'Green tea');
    }

    appTest('stays when only the note is edited', (app) async {
      await app.save([record(12.5, note: 'Tea')]);
      await edit(app, '¥13');
      expect(app.store.entries.single.amount, 12500);
    });

    appTest('stays even when it shows as zero', (app) async {
      await app.save([record(0.4, note: 'Tea')]);
      await edit(app, '¥0');
      expect(app.store.entries.single.amount, 400);
    });

    appTest('follows the currency once it is typed again', (app) async {
      await app.save([record(12.5, note: 'Tea')]);
      await app.store.setCurrency('JPY');
      await app.tab('Transactions');
      await app.edit('Tea');
      await app.keys('⌫4');
      await app.tap('Save changes');
      expect(app.store.entries.single.amount, 14000);
    });
  });

  appTest('editing a transfer keeps both of its accounts', (app) async {
    // Three accounts, so that the right one cannot be picked by luck.
    await app.addAccount('Bank');
    final card = await app.addAccount('Card');
    await app.save([
      record(50, type: EntryType.transfer, to: card, note: 'Move'),
    ]);
    await app.tab('Transactions');
    await app.edit('Move');
    app.sees('Card');
    await app.type('Note', 'Pay off');
    await app.tap('Save changes');
    final e = app.store.entries.single;
    expect(e.note, 'Pay off');
    expect(e.type, EntryType.transfer);
    expect((e.accountId, e.toAccountId), (cash, card));
  });

  appTest('a transfer turned into an expense lets go of the second account', (
    app,
  ) async {
    final bank = await app.addAccount('Bank');
    await app.save([
      record(50, type: EntryType.transfer, to: bank, note: 'Move'),
    ]);
    await app.tab('Transactions');
    await app.edit('Move');
    await app.tap('Expense');
    await app.tap('Save changes');
    final e = app.store.entries.single;
    expect(e.type, EntryType.expense);
    expect(e.toAccountId, isNull);
    expect(e.categoryId, food);
  });

  appTest('editing keeps where the record came from', (app) async {
    await app.save([record(10, note: 'Tea', source: 'sms')]);
    await app.tab('Transactions');
    await app.edit('Tea');
    await app.keys('5');
    await app.tap('Save changes');
    expect(app.store.entries.single.amount, 105000);
    expect(app.store.entries.single.source, 'sms');
  });

  for (final height in [568.0, 844.0, 1009.0]) {
    appTest(
      'Save is as tall as the keys on a phone $height high',
      size: Size(390, height),
      (app) async {
        await app.add();
        final save = find.ancestor(
          of: find.text('Save'),
          matching: find.byType(FilledButton),
        );
        expect(
          app.tester.getSize(save).height,
          app.tester.getSize(find.byKey(const ValueKey('key 5'))).height,
        );
      },
    );
  }

  appTest('a double tap on Save adds one record', (app) async {
    await app.add();
    await app.keys('10');
    await app.doubleTap('Save');
    expect(app.store.entries, hasLength(1));
    app.sees('This month');
  });

  appTest('a double tap on delete goes back one screen only', (app) async {
    await app.save([record(10, note: 'Tea')]);
    await app.tab('Transactions');
    await app.edit('Tea');
    await app.doubleTap(find.byTooltip('Delete transaction'));
    await app.doubleTap('Delete');
    app.sees('December 2026');
    expect(app.store.trash, hasLength(1));
  });

  appTest('says when saving fails, and can try again', (app) async {
    await app.db.customStatement(
      'CREATE TRIGGER broken BEFORE INSERT ON entries '
      "BEGIN SELECT RAISE(ABORT, 'broken'); END",
    );
    await app.add();
    await app.keys('10');
    await app.tap('Save');
    app.sees('It could not be saved. Please try again.');
    app.sees('Add transaction');
    app.sees('Rs 10');
    expect(app.store.entries, isEmpty);

    await app.db.customStatement('DROP TRIGGER broken');
    // The message must not be in the way of the button.
    await app.tap('Save');
    expect(app.store.entries.single.amount, 10000);
  });

  appTest('takes a tag off a record', (app) async {
    final trip = await app.store.addTag('trip');
    final work = await app.store.addTag('work');
    await app.save([
      record(10, note: 'Tea', tags: [trip, work]),
    ]);
    await app.tab('Transactions');
    await app.edit('Tea');
    await app.tap('Tags');
    await app.tap(find.widgetWithText(ListTile, '#trip'));
    await app.tap('Done');
    app.sees('#work');
    await app.tap('Save changes');
    expect(app.store.entries.single.tagIds, [work]);
  });

  appTest('commas and # are left out of a new tag', (app) async {
    await app.add();
    await app.tap('Tags');
    await app.type('New tag', ' #road, trip ');
    await app.tap('Add');
    expect(app.store.tags.single.name, 'road trip');
  });

  group('archived ones', () {
    appTest('are not offered for a new record', (app) async {
      final bank = await app.addAccount('Bank');
      await app.addAccount('Card');
      await app.store.archiveAccount(bank);
      await app.store.setCategoryArchived(food, true);
      await app.settle();

      await app.add();
      app.doesNotSee('Food');
      await app.tap('Category');
      app.sees('Transport');
      app.doesNotSee('Food');
      await app.tap(find.byTooltip('Close').last);
      await app.tap('Account');
      app.sees('Card');
      app.doesNotSee('Bank');
      await app.tap(find.byTooltip('Close').last);
      await app.tap('Transfer');
      app.sees('Card');
      await app.tap('To account (not counted as spending)');
      app.doesNotSee('Bank');
    });

    appTest('stay on the old records that have them', (app) async {
      final bank = await app.addAccount('Bank');
      await app.save([record(10, note: 'Tea', account: bank)]);
      await app.store.archiveAccount(bank);
      await app.store.setCategoryArchived(food, true);
      await app.tab('Transactions');
      await app.tap('Tea');
      await app.tap('Use Bank again');
      await app.tap(find.widgetWithText(FilledButton, 'Edit'));
      app.sees('Food');
      app.sees('Bank');
      await app.tap('Category');
      expect(find.widgetWithText(ListTile, 'Food'), findsOneWidget);
      await app.tap(find.byTooltip('Close').last);
      await app.tap('Save changes');
      expect(app.store.entries.single.categoryId, food);
      expect(app.store.entries.single.accountId, bank);
    });
  });

  appTest('shows the decimal point and zeros as they are typed', (app) async {
    await app.add();
    for (final (key, shown) in [
      ('1', 'Rs 1'),
      ('2', 'Rs 12'),
      ('.', 'Rs 12.'),
      ('0', 'Rs 12.0'),
      ('5', 'Rs 12.05'),
      ('⌫', 'Rs 12.0'),
      ('⌫', 'Rs 12.'),
      ('⌫', 'Rs 12'),
    ]) {
      await app.keys(key);
      app.sees(shown);
    }
    await app.keys('⌫⌫.0');
    app.sees('Rs 0.0');
    await app.keys('7');
    await app.tap('Save');
    expect(app.store.entries.single.amount, 70);
  });

  for (final (name, size, keyHeight) in [
    ('a normal phone', const Size(390, 844), 50.0),
    ('a tall phone', const Size(491, 1102), 75.0),
  ]) {
    appTest('fills $name without a gap above the keypad', size: size, (
      app,
    ) async {
      await app.add();
      final note = app.tester.getRect(app.field('Note'));
      final keypad = app.tester.getRect(find.byKey(const ValueKey('key 7')));
      expect(keypad.top - note.bottom, inInclusiveRange(4, 24));
      expect(keypad.height, greaterThan(keyHeight));
      final button = find.widgetWithText(FilledButton, 'Save');
      expect(
        size.height - app.tester.getRect(button).bottom,
        lessThanOrEqualTo(16),
      );
    });
  }

  appTest('choices open in the middle of the screen', (app) async {
    await app.add();
    for (final (field, title) in [
      ('Category', 'Choose a category'),
      ('Account', 'Choose an account'),
      ('Tags', 'Choose tags'),
    ]) {
      await app.tap(field);
      app.sees(title);
      final panel = app.tester.getRect(
        find
            .descendant(
              of: find.byType(Dialog),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(panel.center.dy, closeTo(844 / 2, 30), reason: field);
      await app.tap(find.byTooltip('Close').last);
    }
  });

  appTest('the keypad has the operators on the left', (app) async {
    await app.add();
    Offset at(String key) =>
        app.tester.getCenter(find.byKey(ValueKey('key $key')));
    var above = 0.0;
    for (final row in ['÷789', '×456', '-123', '+.0⌫']) {
      final keys = [for (final key in row.split('')) at(key)];
      expect(keys.map((k) => k.dy).toSet(), hasLength(1), reason: row);
      expect(keys.first.dy, greaterThan(above), reason: row);
      above = keys.first.dy;
      for (var i = 1; i < keys.length; i++) {
        expect(keys[i].dx, greaterThan(keys[i - 1].dx), reason: row);
      }
    }
  });

  appTest('screen readers name the keys that are only signs', (app) async {
    await app.add();
    await app.keys('6');
    for (final (name, then, sum) in [
      ('Multiply', '3', '6×3'),
      ('Divide', '2', '6×3÷2'),
      ('Subtract', '1', '6×3÷2−1'),
      ('Add', '4', '6×3÷2−1+4'),
    ]) {
      app.tester.semantics.tap(find.semantics.byLabel(name));
      await app.keys(then);
      app.sees(sum);
    }
  });

  appTest(
    'panels do not stretch across a tablet',
    size: const Size(800, 1280),
    (app) async {
      await app.add();
      await app.tap('Category');
      final panel = find.descendant(
        of: find.byType(Dialog),
        matching: find.byType(Material),
      );
      expect(app.tester.getSize(panel.first).width, 480);
    },
  );

  appTest('leaves space between a new tag and Done', (app) async {
    await app.add();
    await app.tap('Tags');
    final field = app.tester.getRect(app.field('New tag'));
    final done = app.tester.getRect(find.widgetWithText(FilledButton, 'Done'));
    expect(done.top - field.bottom, greaterThanOrEqualTo(16));
  });
}
