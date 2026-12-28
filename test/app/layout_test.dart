import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

/// Opens every screen and form with long names and very large amounts. Anything
/// that runs off the edge of the screen fails the test.
void main() {
  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('large text', const Size(360, 740), 1.6),
    ('a phone on its side', const Size(844, 390), 1.0),
  ]) {
    appTest(
      'the welcome screen fits on $name',
      size: size,
      textScale: scale,
      currency: null,
      (app) async {
        app.sees('Welcome to Magpence');
        for (var page = 0; page < 5; page++) {
          await app.tap('Next');
        }
        await app.type('Search currencies', 'dollar');
        await app.type('Search currencies', 'nothing like this');
        app.sees('Nothing found');
        await app.type('Search currencies', '');
        await app.tap('Continue with Sri Lankan rupee');
        app.sees('December spending');
      },
    );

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

      await app.tab('Accounts');
      await app.tap('Add an account');
      await form('New account', error: 'Give the account a name');
      await app.tap(long);
      await app.scrollTo(find.text('Archive and keep its records'));
      await form('Edit account', error: 'Give the account a name');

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
      // This form opens with the phone's keyboard.
      app.tester.view.viewInsets = FakeViewPadding(bottom: size.height * 0.45);
      await app.settle();
      await form('Rename tag', error: 'Give the tag a name');
      app.tester.view.viewInsets = FakeViewPadding.zero;
      await app.settle();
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
          await app.tester.drag(
            find.byType(ListView).last,
            const Offset(0, -250),
          );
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
      for (final tab in ['Transactions', 'Accounts', 'Settings']) {
        await app.tab(tab);
        await scrollThrough();
      }
      await app.tab('Transactions');
      await app.button('Filter');
      await app.tap(find.byTooltip('Close').last);
      await app.tab('Settings');
      for (final screen in ['Categories', 'Tags', 'Currency', 'Trash']) {
        await app.tester.drag(
          find.byType(ListView).last,
          const Offset(0, 2000),
        );
        await app.settle();
        await app.tap(screen);
        await app.back();
      }
    });
  }
}
