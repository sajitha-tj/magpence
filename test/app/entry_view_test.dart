import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

final _edit = find.widgetWithText(FilledButton, 'Edit');

void main() {
  appTest('a record opens to be read, with all it holds', (app) async {
    final tag = await app.store.addTag('work');
    await app.save([
      record(
        1250.5,
        category: transport,
        note: 'Taxi',
        tags: [tag],
        when: DateTime(2026, 12, 3, 9, 5),
      ),
    ]);
    await app.tab('Transactions');
    await app.tap('Taxi');
    final view = find.byType(BottomSheet);
    for (final text in [
      'Transport',
      'Expense',
      '−Rs 1,250.50',
      'Thursday, 3 December 2026, 9:05 AM',
      'Cash',
      'Taxi',
      '#work',
    ]) {
      expect(
        find.descendant(of: view, matching: find.text(text)),
        findsOneWidget,
        reason: text,
      );
    }
    app.doesNotSee('Edit transaction');
    expect(find.byType(TextField).hitTestable(), findsNothing);

    // Tapping above it closes it and changes nothing.
    await app.tester.tapAt(const Offset(195, 40));
    await app.settle();
    expect(view, findsNothing);
    app.sees('Taxi');
    expect(app.store.entries.single.amount, 1250500);
  });

  appTest('a view leaves out a note and tags that are not there', (app) async {
    await app.save([record(10, type: EntryType.income)]);
    await app.tab('Transactions');
    await app.tap('Salary');
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Income'),
      ),
      findsOneWidget,
    );
    app.sees('+Rs 10');
    app.sees('Account');
    app.doesNotSee('Note');
    app.doesNotSee('Tags');
  });

  appTest('an open view follows a switch to dark', (app) async {
    await app.save([record(10, note: 'Tea')]);
    await app.tab('Transactions');
    await app.tap('Tea');
    await app.store.setBrightness('dark');
    await app.settle();
    final panel = find.descendant(
      of: find.byType(BottomSheet),
      matching: find.byType(Material),
    );
    final card = app.tester.element(_edit).colors.card;
    expect(card.computeLuminance(), lessThan(0.1));
    expect(app.tester.widget<Material>(panel.first).color, card);
  });

  appTest('a transfer shows both accounts', (app) async {
    final bank = await app.addAccount('Bank');
    await app.save([record(50, type: EntryType.transfer, to: bank)]);
    await app.tab('Transactions');
    await app.tap('Transfer');
    app.sees('From');
    app.sees('To');
    app.sees('Rs 50');
    expect(
      find.descendant(
        of: find.byType(BottomSheet),
        matching: find.text('Cash to Bank'),
      ),
      findsOneWidget,
    );
  });

  appTest('Edit opens the edit screen once, and saving goes to the list', (
    app,
  ) async {
    await app.save([record(10, note: 'Tea')]);
    await app.tab('Transactions');
    await app.tap('Tea');
    await app.doubleTap(_edit);
    app.sees('Edit transaction');
    await app.keys('5');
    await app.tap('Save changes');
    app.sees('Changes saved');
    app.sees('December 2026');
    expect(find.byType(BottomSheet), findsNothing);
    expect(app.store.entries.single.amount, 105000);
    await app.tap('Undo');
    expect(app.store.entries.single.amount, 10000);
  });

  appTest('a view deletes after asking, and Undo brings it back', (app) async {
    await app.save([record(10, note: 'Tea')]);
    await app.tab('Transactions');
    await app.tap('Tea');
    await app.button('Delete transaction');
    await app.tap('Cancel');
    expect(app.store.trash, isEmpty);
    expect(_edit, findsOneWidget);
    await app.doubleTap(find.byTooltip('Delete transaction'));
    await app.doubleTap('Delete');
    expect(app.store.trash, hasLength(1));
    app.sees('December 2026');
    app.doesNotSee('Tea');
    await app.tap('Undo');
    app.sees('Tea');
    expect(app.store.trash, isEmpty);
  });

  appTest('a record that waits opens to be checked, not viewed', (app) async {
    await app.store.saveRecurring(bill(650, note: 'Rent', asks: true));
    await app.settle();
    await app.tap('Rent');
    app.sees('Check transaction');
  });

  for (final (name, size, scale) in [
    ('a small phone with large text', const Size(320, 568), 2.0),
    ('a phone on its side', const Size(844, 390), 1.0),
  ]) {
    appTest('a view fits on $name', size: size, textScale: scale, (app) async {
      final tags = [
        for (final t in ['holiday with family', 'work', 'to be paid back'])
          await app.store.addTag(t),
      ];
      final bank = await app.addAccount('A name as long as they can be');
      await app.save([
        record(
          987654321.99,
          type: EntryType.transfer,
          to: bank,
          note: 'A rather long note about what this was, over a few lines',
          tags: tags,
        ),
      ]);
      await app.tab('Transactions');
      await app.tap(find.textContaining('A rather long note'));
      expect(_edit.hitTestable(), findsOneWidget);
      expect(
        find.byTooltip('Delete transaction').hitTestable(),
        findsOneWidget,
      );
    });
  }
}
