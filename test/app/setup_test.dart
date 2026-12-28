import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

/// Accounts, categories, tags, the currency, the themes and the trash.
void main() {
  group('first opening', () {
    appTest('offers the currency of the phone region', currency: null, (
      app,
    ) async {
      app.sees('Welcome to Magpence');
      expect(app.store.isSetUp, isFalse);
      await app.tap('Continue with Sri Lankan rupee');
      expect(app.store.currency.code, 'LKR');
      await app.seesIn('This month', 'Rs 0');
    });

    appTest('finds another currency', currency: null, (app) async {
      await app.type('Search currencies', 'yen');
      app.doesNotSee('Euro');
      await app.tap('Japanese yen');
      await app.tap('Continue with Japanese yen');
      expect(app.store.currency.code, 'JPY');
    });
  });

  group('accounts', () {
    appTest('are added with an opening balance', (app) async {
      await app.tab('Accounts');
      await app.tap('Add an account');
      await app.type('Name', ' Bank ');
      await app.type('Opening balance (Rs)', '-1,000.50');
      await app.tap('Save');
      final bank = app.store.accounts.last;
      expect(bank.name, 'Bank');
      expect(bank.openingBalance, -1000500);
      expect(find.text('−Rs 1,000.50'), findsNWidgets(2));
    });

    appTest('need a name of their own and a real number', (app) async {
      await app.tab('Accounts');
      await app.tap('Add an account');
      await app.type('Opening balance (Rs)', '12x');
      await app.tap('Save');
      app.sees('Give the account a name');
      app.sees('Enter a number, like 1250.50');
      await app.type('Name', 'cash');
      await app.tap('Save');
      app.sees('You already have an account with this name');
      expect(app.store.accounts, hasLength(1));
    });

    appTest('are removed when unused, and archived when used', (app) async {
      await app.store.saveAccount(
        name: 'Unused',
        icon: 'bank',
        openingBalance: 0,
      );
      await app.store.saveAccount(
        name: 'Used',
        icon: 'bank',
        openingBalance: 0,
      );
      final used = app.store.accounts.last.id;
      await app.save([record(10, account: used)]);
      await app.tab('Accounts');

      await app.tap('Unused');
      app.doesNotSee('Archive and keep its records');
      await app.tap('Remove account');
      app.doesNotSee('Unused');

      await app.tap('Used');
      app.doesNotSee('Remove account');
      await app.tap('Archive and keep its records');
      app.sees('Archived');
      expect(app.store.account(used)!.archived, isTrue);
      expect(app.store.entries, hasLength(1));

      await app.tap('Used');
      await app.tap('Use this account again');
      expect(app.store.account(used)!.archived, isFalse);
    });

    appTest('the last one cannot be removed', (app) async {
      await app.tab('Accounts');
      await app.tap('Cash');
      app.sees('Edit account');
      app.doesNotSee('Remove account');
      app.doesNotSee('Archive and keep its records');
    });
  });

  group('categories', () {
    Future<void> open(AppDriver app) async {
      await app.tab('Settings');
      await app.tap('Categories');
    }

    appTest('are added to the list that is open', (app) async {
      await open(app);
      await app.tap('Income');
      await app.tap('Add a category');
      await app.type('Name', 'Rent');
      await app.tap('Save');
      app.sees('Rent');
      expect(app.store.activeCategories(EntryType.income).last.name, 'Rent');
    });

    appTest('are renamed and recoloured, and records follow', (app) async {
      await app.save([record(10)]);
      await open(app);
      await app.tap('Food');
      await app.type('Name', 'Meals');
      await app.tap(find.bySemanticsLabel('Colour 5'));
      await app.tap('Save');
      final meals = app.store.category(app.store.entries.single.categoryId)!;
      expect(meals.name, 'Meals');
      expect(meals.color, 0xFF257DE0);
    });

    appTest('need a name of their own', (app) async {
      await open(app);
      await app.tap('Add a category');
      await app.tap('Save');
      app.sees('Give the category a name');
      await app.type('Name', 'food');
      await app.tap('Save');
      app.sees('You already have a category with this name');
      expect(app.store.categories, hasLength(15));
    });

    appTest('go without a question when no record uses them', (app) async {
      await open(app);
      await app.tap('Food');
      await app.tap('Remove category');
      app.doesNotSee('Food');
      expect(app.store.category(food), isNull);
    });

    appTest('move their records to the one that is picked', (app) async {
      await app.save([record(10)]);
      await open(app);
      await app.tap('Food');
      await app.tap('Remove category');
      app.sees('1 record uses it. What should happen to that record?');
      await app.tap('Move to Transport');
      expect(app.store.entries.single.categoryId, transport);
      expect(app.store.category(food), isNull);
    });

    appTest('can be archived, and used again', (app) async {
      await app.save([record(10)]);
      await open(app);
      await app.tap('Food');
      await app.tap('Remove category');
      await app.tap('Keep them under Food, and archive it');
      expect(app.store.entries.single.categoryId, food);
      expect(app.store.category(food)!.archived, isTrue);
      await app.tap('Food');
      await app.tap('Use this category again');
      expect(app.store.category(food)!.archived, isFalse);
    });

    appTest('are dragged into another order', (app) async {
      await open(app);
      final handle = find.byWidgetPredicate(
        (w) => w is Icon && w.semanticLabel == 'Reorder Food',
      );
      final drag = await app.tester.startGesture(app.tester.getCenter(handle));
      await app.tester.pump(const Duration(milliseconds: 200));
      final row = app.tester.getSize(find.widgetWithText(ListTile, 'Food'));
      for (var i = 0; i < 4; i++) {
        await drag.moveBy(Offset(0, row.height * 0.6));
        await app.tester.pump(const Duration(milliseconds: 100));
      }
      await drag.up();
      await app.settle();
      expect(
        app.store
            .activeCategories(EntryType.expense)
            .take(4)
            .map((c) => c.name),
        ['Groceries', 'Transport', 'Food', 'Housing'],
      );
    });
  });

  group('tags', () {
    Future<void> open(AppDriver app) async {
      await app.tab('Settings');
      await app.tap('Tags');
    }

    appTest('are added and renamed', (app) async {
      await open(app);
      app.sees('No tags yet');
      await app.type('New tag', '#trip');
      await app.tap('Add');
      app.sees('#trip');
      app.sees('0 records');
      await app.tap('#trip');
      await app.tester.enterText(find.byType(TextField).last, 'holiday');
      await app.tap('Save');
      app.sees('#holiday');
      expect(app.store.tags.single.name, 'holiday');
    });

    appTest('ask before they come off records', (app) async {
      final tag = await app.store.addTag('trip');
      await app.save([
        record(10, tags: [tag]),
      ]);
      await open(app);
      app.sees('1 record');
      await app.button('Remove tag trip');
      await app.tap('Cancel');
      expect(app.store.tags, hasLength(1));
      await app.button('Remove tag trip');
      await app.tap('Remove');
      expect(app.store.tags, isEmpty);
      expect(app.store.entries.single.tagIds, isEmpty);
    });
  });

  appTest('changing the currency asks first and converts nothing', (app) async {
    await app.save([record(100)]);
    await app.tab('Settings');
    await app.tap('Currency');
    await app.type('Search currencies', 'euro');
    await app.tap('Euro');
    app.sees(
      'Your amounts keep their numbers and are not converted. '
      '100 LKR becomes 100 EUR.',
    );
    await app.tap('Cancel');
    expect(app.store.currency.code, 'LKR');
    await app.tap('Euro');
    await app.tap('Change');
    expect(app.store.currency.code, 'EUR');
    await app.tab('Home');
    await app.seesIn('This month', '€100');
  });

  appTest('changes the colours and the brightness', (app) async {
    ThemeData theme() =>
        Theme.of(app.tester.element(find.byType(BottomAppBar)));
    await app.tab('Settings');
    expect(theme().extension<Palette>()!.main, palettes['magpie']!.$1.main);
    await app.tap('Plum');
    expect(theme().extension<Palette>()!.main, palettes['plum']!.$1.main);
    await app.tap('Dark');
    expect(theme().brightness, Brightness.dark);
    expect(theme().extension<Palette>()!.main, palettes['plum']!.$2.main);
    await app.tap('Light');
    expect(theme().brightness, Brightness.light);
  });

  appTest('the trash restores a record or deletes it for good', (app) async {
    await app.save([record(10, id: 'a', note: 'Tea')]);
    await app.store.moveToTrash('a');
    await app.tab('Settings');
    await app.tap('Trash');
    app.sees('Tea');
    await app.button('Restore');
    app.sees('The trash is empty');
    expect(app.store.entries.single.id, 'a');

    await app.store.moveToTrash('a');
    await app.settle();
    await app.button('Delete for good');
    await app.tap('Cancel');
    expect(app.store.trash, hasLength(1));
    await app.button('Delete for good');
    await app.tap('Delete');
    expect(app.store.trash, isEmpty);
    expect(app.store.entries, isEmpty);
  });
}
