import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/files.dart';

/// Archiving an account, and what an archived one still lets a person do.
void main() {
  appTest('archiving asks what to do with what repeats', (app) async {
    final bank = await app.addAccount('Bank', opening: 500);
    await app.store.saveRecurring(
      bill(5, account: bank, note: 'Gym', repeat: Repeat.day),
    );
    await app.store.saveRecurring(
      bill(7, account: bank, note: 'Rent', repeat: Repeat.day, asks: true),
    );
    await app.settle();
    await app.scrollTo(find.text('Next 7 days'));
    await app.accounts();
    await app.tap('Bank');
    await app.tap('Archive and keep its records');
    app.sees('Archive Bank?');
    app.sees(
      '2 recurring transactions and 1 waiting for approval use it. What '
      'should happen to them?',
    );
    await app.tap('Cancel');
    expect(app.store.account(bank)!.archived, isFalse);

    await app.tap('Archive and keep its records');
    await app.tap('Stop them');
    app.sees('Archived');
    await app.tap('Bank');
    app.sees('1 record, 2 recurring');
    app.doesNotSee('Save');
    await app.button('Close');
    await app.back();
    await app.tap('Recurring');
    expect(find.text('Stopped'), findsNWidgets(2));
    await app.tap('Gym');
    await app.scrollTo(find.textContaining('Stopped, as Bank is archived.'));
    await app.button('Close');
    await app.back();
    await app.tab('Home');
    app.doesNotSee('Waiting for approval');
    app.doesNotSee('Next 7 days');

    await app.accounts();
    await app.tap('Bank');
    await app.tap('Use this account again');
    await app.back();
    await app.tab('Home');
    app.sees('Waiting for approval');
  });

  appTest('what repeats can move to another account', (app) async {
    final bank = await app.addAccount('Bank');
    await app.store.saveRecurring(
      bill(7, account: bank, note: 'Rent', asks: true),
    );
    await app.accounts();
    await app.tap('Bank');
    await app.tap('Archive and keep its records');
    await app.tap('Move them to another account');
    final panel = find.byType(Dialog).last;
    expect(
      find.descendant(of: panel, matching: find.text('Bank')),
      findsNothing,
    );
    await app.tap(find.descendant(of: panel, matching: find.text('Cash')));
    app.sees('Archived');
    expect(app.store.recurring.single.accountId, cash);
    expect(app.store.pending.single.accountId, cash);
  });

  appTest('money of another currency is not moved', (app) async {
    final usd = await app.addDollars();
    await app.store.saveRecurring(
      bill(7, account: usd, start: DateTime(2027, 1, 5)),
    );
    await app.accounts();
    await app.tap('USD savings');
    await app.button('Edit account');
    await app.tap('Archive and keep its records');
    app.sees('1 recurring transaction uses it. What should happen to it?');
    app.sees('Stop it');
    app.doesNotSee('Move it to another account');
  });

  appTest('a record of an archived account can only be read', (app) async {
    final bank = await app.addAccount('Bank');
    final card = await app.addAccount('Card');
    await app.save([
      record(10, note: 'Tea', account: bank),
      record(
        20,
        type: EntryType.transfer,
        account: bank,
        to: card,
        note: 'Pay',
      ),
    ]);
    await app.store.archiveAccount(bank);
    await app.store.archiveAccount(card);
    await app.tab('Transactions');
    await app.tap('Pay');
    app.sees('Bank and Card are archived, so this record can’t be changed.');
    app.sees('Use both again');
    await app.tester.tapAt(const Offset(195, 40));
    await app.settle();

    await app.tap('Tea');
    app.sees('Bank is archived, so this record can’t be changed.');
    app.doesNotSee('Edit');
    expect(find.byTooltip('Delete transaction'), findsNothing);
    await app.tap('Use Bank again');
    expect(app.store.account(bank)!.archived, isFalse);
    expect(app.store.account(card)!.archived, isTrue);
    await app.button('Delete transaction');
    await app.tap('Delete');
    expect(app.store.trash.single.note, 'Tea');
  });

  appTest('one comes out of the trash with its account', (app) async {
    final bank = await app.addAccount('Bank');
    await app.save([record(10, id: 'a', note: 'Tea', account: bank)]);
    await app.store.moveToTrash('a');
    await app.store.archiveAccount(bank);
    await app.tab('Settings');
    await app.tap('Trash');
    await app.button('Restore');
    app.sees('Use Bank again?');
    await app.tap('Cancel');
    expect(app.store.trash, hasLength(1));
    await app.button('Restore');
    await app.tap('Use again and restore');
    expect(app.store.trash, isEmpty);
    expect(app.store.account(bank)!.archived, isFalse);
  });

  appTest('an import says which account is archived', (app) async {
    FakeFiles(app.tester).hold(
      'bank.csv',
      'Date,Amount,Account\n2026-12-01,-5,Bank\n2026-12-02,-6,Cash\n',
    );
    final bank = await app.addAccount('Bank');
    await app.save([record(1, account: bank)]);
    await app.store.archiveAccount(bank);
    await app.tab('Settings');
    await app.tap('Export and import');
    await app.tap('Import records');
    await app.tap('Next');
    expect(find.textContaining('Bank is archived'), findsWidgets);
    await app.scrollTo(find.text('Add 1 record'));
    await app.tap('Use Bank again');
    expect(find.textContaining('Bank is archived'), findsNothing);
    await app.tap('Add 2 records');
    expect(app.store.entries, hasLength(3));
  });
}
