import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/ui/icons.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/files.dart';

/// Opens every screen and form with long names and very large amounts. Anything
/// that runs off the edge of the screen fails the test.
void main() {
  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('large text', const Size(360, 740), 1.6),
    ('a small phone with the largest text', const Size(320, 568), 2.0),
    ('a tall phone', const Size(491, 1009), 1.0),
    ('a phone on its side', const Size(844, 390), 1.0),
  ]) {
    for (final brightness in Brightness.values) {
      appTest(
        'the welcome screens fit on $name, ${brightness.name}',
        size: size,
        textScale: scale,
        currency: null,
        (app) async {
          app.tester.platformDispatcher.platformBrightnessTestValue =
              brightness;
          app.tester.view
            ..padding = const FakeViewPadding(top: 30, bottom: 24)
            ..viewPadding = const FakeViewPadding(top: 30, bottom: 24);
          await app.settle();
          double headline(String text) =>
              app.tester.getSize(find.text(text)).height;
          final lines = headline('Know what’s\nsafe to spend.');
          for (var page = 0; page < 4; page++) {
            // The end of the text can be reached, clear of the button.
            final text = find.textContaining(
              const [
                'Magpence shows',
                'Your spending',
                'Rent, subscriptions',
                'No sign-up',
              ][page],
            );
            final words = find.ancestor(
              of: text,
              matching: find.byType(SingleChildScrollView),
            );
            await app.tester.drag(words, const Offset(0, -3000));
            await app.settle();
            final room = app.tester.getRect(words);
            expect(
              app.tester.getRect(text).bottom,
              lessThanOrEqualTo(room.bottom),
            );
            expect(
              room.overlaps(app.tester.getRect(find.byTooltip('Next page'))),
              isFalse,
            );
            await app.button('Next page');
          }
          // Two lines each, however narrow the screen is.
          expect(lines, headline('Ready when\nyou are.'));
          final button = find.text('Start using Magpence');
          expect(app.tester.getRect(button).left, greaterThan(24));
          expect(app.tester.getRect(button).right, lessThan(size.width - 24));
          await app.tap(button);

          await app.type('Search currencies', 'dollar');
          app.tester.view.viewInsets = FakeViewPadding(
            bottom: size.height * 0.45,
          );
          await app.settle();
          await app.type('Search currencies', 'nothing like this');
          // In sight above the keyboard, not squeezed out by the button.
          final note = app.tester.getRect(
            find
                .text('No currency matches that. Try its three-letter code.')
                .hitTestable(at: Alignment.topCenter),
          );
          expect(note.top, lessThan(size.height * 0.55));
          app.tester.view.viewInsets = FakeViewPadding.zero;
          await app.type('Search currencies', '');
          await app.tap('Confirm Sri Lankan rupee');
          app.sees('Nothing recorded yet');
          final page = find.byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          );
          await app.tab('Transactions');
          await app.tester.scrollUntilVisible(
            find.text('Nothing recorded yet'),
            100,
            scrollable: page.first,
          );
          await app.tab('Analytics');
          app.sees('Nothing to show yet');
          // Below the edge of a low screen, where it can be scrolled to.
          await app.tester.scrollUntilVisible(
            find.text('Import a file'),
            100,
            scrollable: page.first,
          );
        },
      );
    }

    appTest('the forms fit on $name', size: size, textScale: scale, (
      app,
    ) async {
      const long = 'A name as long as they can be';
      final account = await app.addAccount(long, opening: -123456789.99);
      await app.save([record(1, account: account)]);
      await app.store.addTag('a tag with quite a long name');

      // Opens a form, scrolls it to the end and shows its longest error.
      Future<void> form(String title, {String? error}) async {
        app.sees(title);
        if (error != null) {
          await app.tester.enterText(
            find
                .descendant(
                  of: find.byType(Dialog),
                  matching: find.byType(TextField),
                )
                .first,
            '',
          );
          await app.settle();
          await app.tap('Save');
          app.sees(error);
        }
        await app.tap(find.byTooltip('Close').last);
        app.doesNotSee(title);
      }

      await app.accounts();
      await app.tap('Add an account');
      await form('New account', error: 'Give the account a name');
      await app.tap(long);
      await app.scrollTo(find.text('Archive and keep its records'));
      await form('Edit account', error: 'Give the account a name');
      await app.back();

      await app.tab('Settings');
      await app.tap('Categories');
      await app.tap('Add a category');
      await form('New category', error: 'Give the category a name');
      await app.tester.drag(find.byType(ListView).last, const Offset(0, 3000));
      await app.settle();
      await app.tap('Food');
      await app.scrollTo(find.text('Remove category'));
      await app.tap('Remove category');
      app.sees('Remove Food?');
      await app.tester.tapAt(const Offset(5, 5));
      await app.settle();
      await form('Edit category', error: 'Give the category a name');
      await app.back();

      await app.tap('Tags');
      await app.tap('#a tag with quite a long name');
      await app.button('Rename tag');
      // This form opens with the phone's keyboard.
      app.tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.45);
      await app.settle();
      await form('Rename tag', error: 'Give the tag a name');
      app.tester.view.viewInsets = FakeViewPadding.zero;
      await app.settle();
      await app.back();
      await app.back();

      await app.add();
      await app.tap('Tags');
      app.tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.45);
      await app.settle();
      await app.type('New tag', 'another');
      await app.tap('Add');
      app.tester.view.viewInsets = FakeViewPadding.zero;
      await app.settle();
      app.sees('Done');
      await form('Choose tags');
    });

    appTest('the icons can be reached on $name', size: size, textScale: scale, (
      app,
    ) async {
      await app.tab('Settings');
      await app.tap('Categories');
      await app.tap('Food');
      Finder icon(String name) => find.bySemanticsLabel('$name icon');
      expect(icon('food').hitTestable(), findsOneWidget);

      Future<void> dragTo(Finder what, double by) async {
        final form = find
            .descendant(
              of: find.byType(Dialog),
              matching: find.byType(SingleChildScrollView),
            )
            .first;
        for (var i = 0; i < 60 && what.hitTestable().evaluate().isEmpty; i++) {
          // On the icons where they show, as a finger would.
          await app.tester.dragFrom(
            app.tester.getRect(form).center,
            Offset(0, by),
          );
          await app.settle();
        }
        expect(what.hitTestable(), findsOneWidget);
      }

      for (final keyboard in [false, true]) {
        final field = app.field('Name');
        if (keyboard) {
          await app.tester.ensureVisible(field);
          await app.tester.showKeyboard(field);
          app.tester.view.viewInsets = FakeViewPadding(
            bottom: size.height * 0.45,
          );
          await app.settle();
          // The change of room doesn't close the keyboard.
          expect(app.tester.testTextInput.isVisible, isTrue);
        }
        await dragTo(icon('dots'), -60);
        await dragTo(find.text('Save'), -60);
        await dragTo(find.text('Remove category'), -60);
        await dragTo(icon('food'), 60);
        await dragTo(find.bySemanticsLabel('Colour 1'), 60);
        await dragTo(field, 60);
      }
    });

    appTest('every screen fits on $name', size: size, textScale: scale, (
      app,
    ) async {
      await app.store.saveAccount(
        name: 'Savings account at the bank',
        icon: 'bank',
        openingBalance: -123456789990,
      );
      final bank = app.store.accounts.last.id;
      final tag = await app.store.addTag('a tag with quite a long name');
      await app.save([
        for (final type in EntryType.values)
          for (final note in ['', 'A rather long note about what this was'])
            record(
              98765432.1,
              id: '${type.name}$note',
              type: type,
              to: type == EntryType.transfer ? bank : null,
              note: note,
              tags: [tag],
            ),
      ]);
      await app.store.moveToTrash('expense');
      await app.settle();

      Future<void> scrollThrough() async {
        for (var i = 0; i < 6; i++) {
          await app.tester.drag(app.page, const Offset(0, -250));
          await app.settle();
        }
      }

      await scrollThrough();
      await app.add();
      await app.keys('123456789×98765');
      await app.tap('Category');
      await app.tap(find.byTooltip('Close').last);
      await app.tap('Transfer');
      await app.tap(find.byTooltip('Close').last);
      for (final tab in ['Transactions', 'Analytics', 'Settings']) {
        await app.tab(tab);
        await scrollThrough();
      }
      await app.tab('Analytics');
      for (final period in ['Year', 'All']) {
        await app.tester.drag(
          find.byType(ListView).last,
          const Offset(0, 5000),
        );
        await app.settle();
        await app.tap(period);
        await scrollThrough();
      }
      await app.tab('Transactions');
      await app.button('Filter');
      await app.tap(find.byTooltip('Close').last);
      await app.tab('Settings');
      for (final screen in [
        'Accounts',
        'Categories',
        'Tags',
        'Currency',
        'Appearance',
        'Trash',
        'About Magpence',
      ]) {
        await app.tester.drag(
          find.byType(ListView).last,
          const Offset(0, 2000),
        );
        await app.settle();
        await app.tap(screen);
        if (screen == 'Tags') {
          await app.tap('#a tag with quite a long name');
          await scrollThrough();
          await app.back();
        }
        if (screen.startsWith('A')) await scrollThrough();
        await app.back();
      }
    });

    appTest(
      'separate accounts and rates fit on $name',
      size: size,
      textScale: scale,
      fetch: (address) async => address.host == 'rates.bank.lk'
          ? '{"USD":{"buyingRate":12345330.25,"sellingRate":12345337.5}}'
          : null,
      (app) async {
        final usd = await app.addDollars(opening: 98765432.1);
        await app.store.setOwnRate('USD', 12345678.9);
        await app.save([
          for (final note in ['', 'A rather long note about what this was'])
            record(
              98765432.1,
              type: EntryType.transfer,
              account: usd,
              to: cash,
              received: 9876543210.12,
              category: salary,
              note: note,
            ),
          record(98765432.1, type: EntryType.income, account: usd),
        ]);
        await app.store.setLiveRates(true);
        Future<void> scrollThrough() async {
          for (var i = 0; i < 5; i++) {
            await app.tester.drag(app.page, const Offset(0, -250));
            await app.settle();
          }
          await app.tester.drag(app.page, const Offset(0, 5000));
          await app.settle();
        }

        await app.accounts();
        await scrollThrough();
        await app.tap('USD savings');
        await scrollThrough();
        await app.button('Edit account');
        await app.tap(find.byTooltip('Close').last);
        await app.tap('Move money');
        await app.type(r'Sent ($)', '98765432.1');
        await app.type('Received (Rs)', '987654321012.12');
        await scrollThrough();
        await app.tap('Save');
        await app.tap('Add record');
        await app.button('Close');
        await app.back();
        await app.back();
        await app.tab('Settings');
        await app.tap('Currency');
        await scrollThrough();
        await app.tap('US dollar');
        await scrollThrough();
        await app.tap('My bank');
        await app.type(
          'Address for US dollar',
          'https://rates.bank.lk/api/${'long' * 20}',
        );
        await app.tap('Agree and look up rates');
        await app.tap('USD, selling rate');
        await scrollThrough();
        await app.tap('Use this rate');
        await scrollThrough();
        await app.back();
        await scrollThrough();
        await app.tap('Live exchange rates');
        await app.tap('Live exchange rates');
      },
    );

    appTest(
      'backup, export and import fit on $name',
      size: size,
      textScale: scale,
      (app) async {
        final files = FakeFiles(app.tester);
        await app.save([
          record(98765432.1, note: 'Lunch'),
          record(987654321.99, type: EntryType.income),
        ]);
        await app.tab('Settings');
        Future<void> scrollThrough() async {
          for (var i = 0; i < 12; i++) {
            await app.tester.drag(
              find.byType(ListView).last,
              const Offset(0, -250),
            );
            await app.settle();
          }
        }

        await app.tap('Backup');
        await app.tap('Save a backup');
        await app.tap('Restore a backup');
        await scrollThrough();
        await app.tap('Replace everything');
        await scrollThrough();
        await app.back();
        await app.tap('Export and import');
        await app.tap('Export records');
        for (final span in ['Month', 'Year', 'Dates']) {
          await app.tap(span);
          await scrollThrough();
          await app.tester.drag(
            find.byType(ListView).last,
            const Offset(0, 5000),
          );
          await app.settle();
        }
        await app.back();
        files.hold(
          'a file with a rather long name of the kind that banks make.csv',
          'Date of the transaction,Amount in the currency,Currency,Category,'
              'Account,Labels\n'
              '03/04/2026,987654321.99,USD,A category with quite a long name,'
              'A bank account with quite a long name,work trip and more\n'
              '03/04/2026,-987654321.99,USD,Another category with a long name,'
              'Another account with quite a long name,\n'
              '28/12/2026,-98765432.10,USD,Food,,\n'
              'a date that nobody could ever read,5,USD,Food,,\n',
        );
        await app.tap('Import records');
        await app.tap('Tags');
        await app.tap(find.text('Not in the file').last);
        await scrollThrough();
        await app.tap('Next');
        await scrollThrough();
      },
    );

    for (final exceeded in [false, true]) {
      appTest(
        'budgets and recurring fit on $name${exceeded ? ', exceeded' : ''}',
        size: size,
        textScale: scale,
        (app) async {
          const long = 'A name as long as they can be';
          const huge = 987654321.99;
          await app.store.saveBudget(
            budgetOf(
              exceeded ? 1 : huge * 9,
              setAside: true,
              categories: {food: 987654321990, transport: null},
            ),
          );
          await app.store.saveBudget(
            budgetOf(huge, id: 't', name: long, automatic: true),
          );
          for (final asks in [false, true]) {
            await app.store.saveRecurring(
              bill(
                huge,
                note: 'A rather long note about what this was',
                repeat: Repeat.week,
                start: DateTime(2026, 12, 31),
                every: 12,
                asks: asks,
              ),
            );
            await app.store.saveRecurring(bill(huge, note: long, asks: asks));
          }
          await app.settle();

          Future<void> scrollThrough() async {
            for (var i = 0; i < 12; i++) {
              await app.tester.drag(
                find.byType(ListView).last,
                const Offset(0, -250),
              );
              await app.settle();
            }
          }

          Future<void> top() async {
            await app.tester.drag(
              find.byType(ListView).last,
              const Offset(0, 9000),
            );
            await app.settle();
          }

          await scrollThrough();
          await app.tab('Settings');
          await top();
          await app.tap('Arrange Home');
          for (final distance in const [-300.0, -900.0]) {
            await app.tester.drag(
              find.byType(CustomScrollView).last,
              Offset(0, distance),
            );
            await app.settle();
          }
          await app.back();
          await top();
          await app.tap('Budget and templates');
          await top();
          await app.tap('Customise the card');
          for (final look in [
            'Daily spending',
            'One bar',
            'Blocks',
            'Bar per day',
            'Money left',
          ]) {
            await app.tap(look);
          }
          await app.back();
          await scrollThrough();
          await app.tap('Save as a template');
          app.tester.view.viewInsets = FakeViewPadding(
            bottom: size.height * 0.45,
          );
          await app.settle();
          await app.type('Name', '');
          await app.tap('Save template');
          app.sees('Give the template a name');
          app.tester.view.viewInsets = FakeViewPadding.zero;
          await app.settle();
          await app.tap(find.byTooltip('Close').last);
          await top();
          await app.tap(long);
          await app.scrollTo(find.text('Remove template'));
          await app.tap(find.byTooltip('Close').last);
          await app.tap('Food');
          await app.scrollTo(find.text('No limit of its own'));
          await app.tap(find.byTooltip('Close').last);
          await app.back();
          await app.tap('Recurring');
          await scrollThrough();
          await app.tap('Add a recurring transaction');
          await app.tap('Save');
          app.sees('Enter an amount above zero');
          await scrollThrough();
        },
      );
    }
  }

  for (final (name, size, scale) in [
    ('a small phone with the largest text', const Size(320, 568), 2.0),
    ('a phone on its side', const Size(844, 390), 1.0),
  ]) {
    appTest('a kept file fits on $name', size: size, textScale: scale, (
      app,
    ) async {
      FakeFiles(app.tester).kept.add({
        'id': 'a',
        'name': 'Magpence backup 2026-12-29 with a long name (1).json',
        'savedAt': DateTime(2026, 12, 20, 9).millisecondsSinceEpoch,
      });
      await app.tab('Settings');
      await app.tap('Backup');
      await app.scrollTo(find.byTooltip('Delete this copy'));
    });

    appTest('archived accounts fit on $name', size: size, textScale: scale, (
      app,
    ) async {
      const long = 'An account with a very long n';
      final id = await app.addAccount(long, opening: 9999999999);
      await app.save([record(1, note: 'Tea', account: id)]);
      await app.store.saveRecurring(bill(7, account: id, asks: true));
      await app.accounts();
      await app.tap(long);
      await app.tap('Archive and keep its records');
      await app.tap('Stop them');
      await app.tap(long);
      await app.scrollTo(find.text('Use this account again'));
      await app.button('Close');
      await app.back();
      await app.tab('Transactions');
      await app.tap('Tea');
      await app.tap('Use $long again');
      await app.scrollTo(find.widgetWithText(FilledButton, 'Edit'));
    });
  }

  appTest('the cross of a panel ends where what is below it does', (app) async {
    await app.accounts();
    await app.tap('Add an account');
    final button = find.byTooltip('Close');
    expect(app.tester.getSize(button).shortestSide, greaterThanOrEqualTo(48));
    final icon = app.tester.getRect(
      find.descendant(of: button, matching: find.byType(MagIcon)),
    );
    // The lines of the cross stop a little before the edge of the icon.
    final cross = icon.right - icon.width * (6 - 0.9) / 24;
    final save = find.widgetWithText(FilledButton, 'Save');
    expect(cross, closeTo(app.tester.getRect(save).right, 0.5));
  });
}
