import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/import_plan.dart';
import 'package:magpence/data/record_files.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/domain/sheet.dart';

import '../support/app.dart';

Future<T> atNow<T>(Future<T> Function() body) =>
    withClock(Clock.fixed(testNow), body);
Future<void> after(Duration time, Future<void> Function() body) =>
    withClock(Clock.fixed(testNow.add(time)), body);

/// Archived accounts are locked: nothing changes their records.
void main() {
  late AppStore store;
  late String bank;

  setUp(() async {
    store = await atNow(newStore);
    await store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 50000);
    bank = store.accounts.last.id;
  });

  void at(String name, Future<void> Function() body) =>
      test(name, () => atNow(body));

  at('refuse every change to a record, on either side of it', () async {
    await store.saveEntry(record(1, id: 'in', account: bank));
    await store.saveEntry(
      record(2, id: 'to', type: EntryType.transfer, to: bank),
    );
    await store.saveEntry(
      record(3, id: 'from', type: EntryType.transfer, account: bank, to: cash),
    );
    await store.saveEntry(record(4, id: 'gone', account: bank));
    await store.saveEntry(record(5, id: 'free'));
    await store.moveToTrash('gone');
    await store.archiveAccount(bank);
    final before = (await store.makeBackup()).toText();

    for (final id in ['in', 'to', 'from']) {
      final e = store.records.firstWhere((e) => e.id == id);
      expect(store.isLocked(e), isTrue);
      for (final change in [
        () => store.saveEntry(record(9, id: id)),
        () => store.moveToTrash(id),
        () => store.deleteForever(id),
        () => store.unapprove(id),
      ]) {
        await expectLater(change(), throwsStateError, reason: id);
      }
    }
    for (final change in [
      () => store.restore('gone'),
      () => store.saveEntry(record(1, account: bank)),
      () => store.saveEntry(record(1, type: EntryType.transfer, to: bank)),
      () => store.saveEntry(record(5, id: 'free', account: bank)),
      () => store.saveAccount(
        id: bank,
        name: 'Bank',
        icon: 'bank',
        openingBalance: 1,
      ),
    ]) {
      await expectLater(change(), throwsStateError);
    }
    expect((await store.makeBackup()).toText(), before);

    // They still count, and the trash can be emptied.
    expect(store.entries.map((e) => e.id), containsAll(['in', 'free']));
    await store.deleteForever('gone');
    expect(store.trash, isEmpty);

    await store.useAgain([bank]);
    await store.moveToTrash('in');
    expect(store.trash.single.id, 'in');
  });

  at('stop what repeats, and go on without the missed dates', () async {
    final daily = bill(1, account: bank, repeat: Repeat.day, note: 'Daily');
    await store.saveRecurring(daily);
    await store.saveRecurring(
      bill(1, id: 'p', account: bank, repeat: Repeat.day, paused: true),
    );
    await store.saveRecurring(
      bill(2, account: bank, repeat: Repeat.day, asks: true, note: 'Ask'),
    );
    expect((store.entries.length, store.pending.length), (1, 1));
    expect(store.repeatsIn(bank), (3, 1));
    await store.archiveAccount(bank);
    expect((store.pending.length, store.waiting.length), (0, 1));

    await after(const Duration(days: 3), () async {
      await store.catchUp();
      expect((store.records.length, store.waiting.length), (1, 1));
      // Changing it doesn't start it either.
      await store.saveRecurring(
        store.recurring.firstWhere((r) => r.id == daily.id),
      );
      expect(store.records.length, 1);

      await store.useAgain([bank]);
      expect((store.records.length, store.pending.length), (2, 2));
      expect(store.records.first.when.day, 31);
      expect(store.recurring.firstWhere((r) => r.id == 'p').paused, isTrue);
    });
  });

  at('can hand what repeats to another account', () async {
    await store.saveRecurring(
      bill(2, account: bank, repeat: Repeat.day, asks: true),
    );
    await store.archiveAccount(bank, moveTo: cash);
    expect(store.pending.single.accountId, cash);
    expect(store.repeatsIn(bank), (0, 0));
    await after(const Duration(days: 1), () async {
      await store.catchUp();
      expect(store.pending.length, 2);
      await store.approve(store.pending.first.id);
    });
    expect(store.balanceOf(cash), -2000);
  });

  at('go on from now when one moves to an account in use', () async {
    final r = bill(1, account: bank, repeat: Repeat.day);
    await store.saveRecurring(r);
    await store.archiveAccount(bank);
    await after(const Duration(days: 5), () async {
      await store.saveRecurring(
        store.recurring.single.copyWith(accountId: cash),
      );
      expect(store.records.map((e) => (e.accountId, e.when.day)), [
        (cash, 2),
        (bank, 28),
      ]);
    });
  });

  at('are left out of the money set aside for bills', () async {
    await store.saveBudget(budgetOf(100, setAside: true));
    await store.saveRecurring(
      bill(2, account: bank, repeat: Repeat.day, asks: true),
    );
    expect(store.budgetStatus(testNow)!.bills, 8000);
    await store.archiveAccount(bank);
    expect(store.budgetStatus(testNow)!.bills, 0);
  });

  at('leave rows out of an import until they are used again', () async {
    await store.saveEntry(record(1, id: 'kept', account: bank, note: 'Tea'));
    await store.saveEntry(record(2, id: 'gone', account: bank));
    final file = sheetFromFile(recordsToCsv(store, store.entries));
    await store.moveToTrash('gone');
    await store.archiveAccount(bank);

    ImportPlan plan(Sheet rows) => ImportPlan.of(
      store,
      readSheet(
        rows,
        heading: 0,
        columns: ownColumns(rows.first) ?? guessColumns(rows.first),
      ),
      addLikely: true,
    );
    final own = plan(file);
    expect((own.known, own.toAdd.length), (1, 0));
    expect(own.problems.single.$2, 'Bank is archived');
    expect(own.locked.single.id, bank);

    const other = [
      ['Date', 'Amount', 'Account', 'To account', 'Note'],
      // One like a record that is there, and two new ones.
      ['2026-12-28', '-1', 'Bank', '', 'Tea'],
      ['2026-12-20', '-7', 'Bank', '', ''],
      ['2026-12-20', '-8', 'Cash', '', ''],
    ];
    final mixed = plan(other);
    expect((mixed.known, mixed.toAdd.length), (1, 1));
    expect(mixed.problems.single.$2, 'Bank is archived');
    await store.importRecords(mixed);
    expect(store.balanceOf(bank), 49000);

    // A plan from before it was archived adds nothing.
    await store.useAgain([bank]);
    final stale = plan(other);
    expect(stale.toAdd, isNotEmpty);
    await store.archiveAccount(bank);
    await expectLater(store.importRecords(stale), throwsA(isA<Exception>()));
    expect(store.balanceOf(bank), 49000);
  });

  at('come back from a backup just as locked', () async {
    await store.saveEntry(record(1, id: 'a', account: bank));
    await store.archiveAccount(bank);
    final backup = await store.makeBackup();
    final other = await newStore();
    await other.restoreBackup(
      other.readBackup(backup.toText()),
      fromFile: true,
    );
    expect(other.balanceOf(bank), 49000);
    await expectLater(other.moveToTrash('a'), throwsStateError);
  });

  at('refuse what comes in the same moment as archiving', () async {
    await store.saveEntry(record(1, id: 'a', account: bank));
    await store.saveEntry(record(2, id: 'gone', account: bank));
    await store.moveToTrash('gone');
    for (final change in [
      () => store.saveEntry(record(5, account: bank)),
      () => store.saveEntry(record(5, type: EntryType.transfer, to: bank)),
      () => store.saveEntry(record(5, id: 'a')),
      () => store.moveToTrash('a'),
      () => store.deleteForever('a'),
      () => store.unapprove('a'),
      () => store.restore('gone'),
      () => store.saveAccount(
        id: bank,
        name: 'New',
        icon: 'bank',
        openingBalance: 1,
      ),
    ]) {
      final archiving = store.archiveAccount(bank);
      // The app has not seen yet that it is archived.
      expect(store.account(bank)!.archived, isFalse);
      await expectLater(change(), throwsStateError);
      await archiving;
      expect((store.records.length, store.trash.length), (1, 1));
      expect(store.balanceOf(bank), 49000);
      await store.useAgain([bank]);
    }
  });

  at('add nothing that repeats in the same moment as archiving', () async {
    final archiving = store.archiveAccount(bank);
    await store.saveRecurring(bill(5, account: bank, repeat: Repeat.day));
    await archiving;
    expect(store.records, isEmpty);
    expect(store.hasStopped(store.recurring.single), isTrue);
    await store.useAgain([bank]);
    final archivingAgain = store.archiveAccount(bank);
    final before = store.records.length;
    await after(const Duration(days: 3), store.catchUp);
    await archivingAgain;
    expect(store.records, hasLength(before));
  });

  at('take nothing from a yearly check that was open', () async {
    await store.saveEntry(record(1, account: bank, when: DateTime(2026, 5)));
    await after(const Duration(days: 9), () async {
      final found = store.recordsForCheck(2026, {cash: 5000, bank: 0});
      expect(found, hasLength(2));
      await store.archiveAccount(bank);
      await expectLater(store.finishCheck(2026, found), throwsStateError);
      expect((store.yearToCheck, store.records.length), (2026, 1));
    });
  });

  at('let a category be removed', () async {
    await store.saveEntry(record(1, id: 'a', account: bank));
    await store.archiveAccount(bank);
    await store.removeCategory(food, moveTo: transport);
    expect(store.records.single.categoryId, transport);
  });
}
