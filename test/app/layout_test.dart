import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

/// Opens every screen with long names and very large amounts. Anything that
/// runs off the edge of the screen fails the test.
void main() {
  for (final (name, size, scale) in [
    ('a small phone', const Size(320, 568), 1.0),
    ('large text', const Size(360, 740), 1.6),
    ('a phone on its side', const Size(844, 390), 1.0),
  ]) {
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
