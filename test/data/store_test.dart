import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';

import '../support/app.dart';

void main() {
  late AppStore store;
  setUp(() async => store = await newStore());

  Future<String> addBank([int opening = 0]) async {
    await store.saveAccount(
      name: 'Bank',
      icon: 'bank',
      openingBalance: opening,
    );
    return store.accounts.last.id;
  }

  test('starts with the planned categories, one account and no tags', () {
    expect(
      [for (final c in store.activeCategories(EntryType.expense)) c.name],
      [
        'Food', 'Groceries', 'Transport', 'Rent', 'Utilities', 'Home', //
        'Health', 'Shopping', 'Entertainment', 'Subscriptions', 'Travel',
        'Education', 'Other',
      ],
    );
    expect(
      [for (final c in store.activeCategories(EntryType.income)) c.name],
      ['Salary', 'Freelance', 'Interest', 'Gifts', 'Other'],
    );
    expect(store.activeAccounts.single.name, 'Cash');
    expect(store.tags, isEmpty);
    expect(store.entries, isEmpty);
    expect(store.isSetUp, isFalse);
  });

  group('records', () {
    test('keep everything they were saved with', () async {
      final bank = await addBank();
      final tag = await store.addTag('work');
      await store.saveEntry(
        record(12.5, id: 'a', note: 'Lunch', tags: [tag], account: bank),
      );
      final e = store.entries.single;
      expect(e.type, EntryType.expense);
      expect(e.amount, 12500);
      expect(e.accountId, bank);
      expect(e.toAccountId, isNull);
      expect(e.categoryId, food);
      expect(e.when, testNow);
      expect(e.note, 'Lunch');
      expect(e.tagIds, [tag]);
      expect(e.source, 'manual');
    });

    test('are replaced when saved again under the same ID', () async {
      final tag = await store.addTag('work');
      await store.saveEntry(record(1, id: 'a', tags: [tag]));
      await store.saveEntry(record(2, id: 'a', category: transport));
      expect(store.entries.single.amount, 2000);
      expect(store.entries.single.categoryId, transport);
      expect(store.entries.single.tagIds, isEmpty);
    });

    test('are listed newest first', () async {
      await store.saveEntry(record(1, id: 'b', when: DateTime(2026, 5, 2)));
      await store.saveEntry(record(1, id: 'c', when: DateTime(2026, 5, 1)));
      await store.saveEntry(record(1, id: 'a', when: DateTime(2026, 5, 3)));
      expect([for (final e in store.entries) e.id], ['a', 'b', 'c']);
    });

    test('need an account that exists', () async {
      await expectLater(
        store.saveEntry(record(1, account: 'nobody')),
        throwsA(anything),
      );
      await store.load();
      expect(store.entries, isEmpty);
    });
  });

  group('the trash', () {
    test('takes a record out of the balance until it is restored', () async {
      final tag = await store.addTag('work');
      await store.saveEntry(record(10, id: 'a', tags: [tag]));
      expect(store.balanceOf(cash), -10000);

      await store.moveToTrash('a');
      expect(store.entries, isEmpty);
      expect(store.trash.single.id, 'a');
      expect(store.balanceOf(cash), 0);

      await store.restore('a');
      expect(store.trash, isEmpty);
      expect(store.entries.single.amount, 10000);
      expect(store.entries.single.tagIds, [tag]);
      expect(store.balanceOf(cash), -10000);
    });

    test('lists the last deleted record first', () async {
      // Neither the IDs nor the dates of the records are in this order.
      for (final (i, id) in ['b', 'c', 'a'].indexed) {
        await store.saveEntry(
          record(1, id: id, when: DateTime(2026, 5, id.codeUnitAt(0) - 90)),
        );
        await withClock(
          Clock.fixed(testNow.add(Duration(minutes: i))),
          () => store.moveToTrash(id),
        );
      }
      expect([for (final e in store.trash) e.id], ['a', 'c', 'b']);
    });

    test('can delete one record for good', () async {
      await store.saveEntry(record(1, id: 'a'));
      await store.saveEntry(record(1, id: 'b'));
      await store.deleteForever('a');
      expect(store.entries.single.id, 'b');
      expect(store.trash, isEmpty);
    });

    test('keeps a record for 30 days and not longer', () async {
      await withClock(Clock.fixed(testNow), () async {
        await store.saveEntry(record(1, id: 'a'));
        await store.saveEntry(record(1, id: 'kept'));
        await store.moveToTrash('a');
      });
      Future<void> reopenAfter(Duration time) =>
          withClock(Clock.fixed(testNow.add(time)), store.load);

      await reopenAfter(const Duration(days: 29, hours: 23));
      expect(store.trash.single.id, 'a');
      await reopenAfter(const Duration(days: 30, hours: 1));
      expect(store.trash, isEmpty);
      expect(store.entries.single.id, 'kept');
    });
  });

  group('accounts', () {
    test('start from the opening balance', () async {
      final bank = await addBank(50000);
      await store.saveEntry(record(20, account: bank));
      await store.saveEntry(record(100, account: bank, type: EntryType.income));
      expect(store.balanceOf(bank), 130000);
      expect(store.balanceOf(cash), 0);
    });

    test('a transfer moves money and leaves the total alone', () async {
      final bank = await addBank(50000);
      await store.saveEntry(
        record(20, type: EntryType.transfer, account: bank, to: cash),
      );
      expect(store.balanceOf(bank), 30000);
      expect(store.balanceOf(cash), 20000);
    });

    test('are in use when a record has them on either side', () async {
      final bank = await addBank();
      expect(store.accountInUse(bank), isFalse);
      await store.saveEntry(record(1, type: EntryType.transfer, to: bank));
      expect(store.accountInUse(bank), isTrue);
      expect(store.accountInUse(cash), isTrue);
    });

    test('are in use by a record in the trash too', () async {
      await store.saveEntry(record(1, id: 'a'));
      await store.moveToTrash('a');
      expect(store.accountInUse(cash), isTrue);
    });

    test('can be edited without moving', () async {
      final bank = await addBank();
      await store.saveAccount(
        id: cash,
        name: 'Purse',
        icon: 'coins',
        openingBalance: 7000,
      );
      expect([for (final a in store.accounts) a.id], [cash, bank]);
      expect(store.account(cash)!.name, 'Purse');
      expect(store.account(cash)!.icon, 'coins');
      expect(store.balanceOf(cash), 7000);
    });

    test('keep the order they are put in, and a new one goes last', () async {
      List<String> names() => [for (final a in store.activeAccounts) a.name];
      final bank = await addBank();
      await store.saveAccount(name: 'Card', icon: 'card', openingBalance: 0);
      final card = store.accounts.last.id;
      await store.reorderAccounts([card, cash, bank]);
      expect(names(), ['Card', 'Cash', 'Bank']);
      expect(store.ordinaryAccounts.first.id, card);
      await store.saveAccount(name: 'Purse', icon: 'coins', openingBalance: 0);
      expect(names(), ['Card', 'Cash', 'Bank', 'Purse']);
      await store.load();
      expect(names(), ['Card', 'Cash', 'Bank', 'Purse']);
    });

    test('leave an archived one in its place when they are moved', () async {
      final bank = await addBank();
      await store.saveAccount(name: 'Card', icon: 'card', openingBalance: 0);
      final card = store.accounts.last.id;
      await store.archiveAccount(bank);
      final before = store.account(bank);
      await store.reorderAccounts([card, cash]);
      expect(store.account(bank), before);
      expect([for (final a in store.accounts) a.id], [card, bank, cash]);
      expect({for (final a in store.accounts) a.position}, hasLength(3));
      await store.useAgain([bank]);
      expect([for (final a in store.activeAccounts) a.id], [card, bank, cash]);
    });

    test('the last one used is offered next, unless archived', () async {
      final bank = await addBank();
      expect(store.defaultAccount.id, cash);
      await store.saveEntry(record(1, account: bank));
      expect(store.defaultAccount.id, bank);
      await store.archiveAccount(bank);
      expect(store.defaultAccount.id, cash);
      expect(store.activeAccounts.single.id, cash);
    });
  });

  group('categories', () {
    test('can be added, and go to the end of their list', () async {
      await store.saveCategory(
        type: EntryType.income,
        name: 'Rent',
        icon: 'house',
        color: 0xFF112233,
      );
      final added = store.activeCategories(EntryType.income).last;
      expect(added.name, 'Rent');
      expect(added.icon, 'house');
      expect(added.color, 0xFF112233);
      expect(store.activeCategories(EntryType.expense).length, 13);
    });

    test('keep the order they are put in', () async {
      List<String> ids() => [
        for (final c in store.activeCategories(EntryType.expense)) c.id,
      ];
      final reversed = ids().reversed.toList();
      await store.reorderCategories(reversed);
      expect(ids(), reversed);
    });

    test('move their records when removed, the deleted ones too', () async {
      await store.saveEntry(record(1, id: 'a'));
      await store.saveEntry(record(1, id: 'b'));
      await store.saveEntry(record(1, id: 'c', category: transport));
      await store.moveToTrash('b');
      expect(store.categoryUses(food), 2);

      await store.removeCategory(food, moveTo: other);
      expect(store.category(food), isNull);
      expect(store.trash.single.categoryId, other);
      expect(
        {for (final e in store.entries) e.id: e.categoryId},
        {'a': other, 'c': transport},
      );
    });

    test('cannot be removed by accident while records use them', () async {
      await store.saveEntry(record(1));
      await expectLater(store.removeCategory(food), throwsA(anything));
      await store.load();
      expect(store.category(food), isNotNull);
      expect(store.entries.single.categoryId, food);
    });

    test('keep their name on old records when archived', () async {
      await store.saveEntry(record(1));
      await store.setCategoryArchived(food, true);
      expect(
        store.activeCategories(EntryType.expense).map((c) => c.id),
        isNot(contains(food)),
      );
      expect(store.category(store.entries.single.categoryId)!.name, 'Food');
    });
  });

  group('tags', () {
    test('are made once, whatever the capitals', () async {
      final tag = await store.addTag('Trip');
      expect(await store.addTag('trip'), tag);
      expect(store.tags.single.name, 'Trip');
    });

    test('are sorted by name', () async {
      for (final name in ['work', 'Family', 'gym']) {
        await store.addTag(name);
      }
      expect([for (final t in store.tags) t.name], ['Family', 'gym', 'work']);
    });

    test('come off their records when removed', () async {
      final trip = await store.addTag('trip');
      final work = await store.addTag('work');
      await store.saveEntry(record(1, tags: [trip, work]));
      expect(store.tagUses(trip), 1);
      await store.removeTag(trip);
      expect(store.entries.single.tagIds, [work]);
      expect(store.tag(trip), isNull);
    });
  });

  test('a search looks at the note, the category and the tags', () async {
    final tag = await store.addTag('trip');
    final e = record(1, note: 'Noodles', tags: [tag]);
    await store.saveEntry(e);
    expect(
      store.searchText(e),
      allOf(contains('Noodles'), contains('Food'), contains('trip')),
    );
  });

  test('adding, editing, archiving and removing all date the rows they '
      'change, so a later sync can find them', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    final store = AppStore(db);
    var day = 0;
    // Makes one change a day after the last, and expects that date on the row.
    // Without an ID, that is the row added last.
    Future<void> dated(
      String table,
      String? id,
      Future<void> Function() change,
    ) async {
      final now = testNow.add(Duration(days: ++day));
      await withClock(Clock.fixed(now), change);
      final row = await db
          .customSelect(
            'SELECT updated_at FROM $table '
            '${id == null ? '' : "WHERE id = '$id' "}'
            'ORDER BY rowid DESC LIMIT 1',
          )
          .getSingle();
      expect(
        row.read<DateTime>('updated_at'),
        now,
        reason: 'change $day, to $table',
      );
    }

    await withClock(Clock.fixed(testNow), store.load);
    await dated('tags', null, () => store.addTag('trip'));
    final tag = store.tags.single.id;
    await dated('tags', tag, () => store.renameTag(tag, 'holiday'));
    final e = record(1, id: 'a', tags: [tag]);
    await dated('entries', 'a', () => store.saveEntry(e));
    await dated('entries', 'a', () => store.moveToTrash('a'));
    await dated('entries', 'a', () => store.restore('a'));
    await dated('entries', 'a', () => store.removeTag(tag));
    final gym = await store.addTag('gym');
    await store.saveEntry(record(1, id: 'trashed', tags: [gym]));
    await store.moveToTrash('trashed');
    await dated('entries', 'trashed', () => store.removeTag(gym));
    expect(store.trash.single.tagIds, isEmpty);
    await dated(
      'entries',
      'a',
      () => store.removeCategory(food, moveTo: transport),
    );
    await dated(
      'categories',
      null,
      () => store.saveCategory(
        type: EntryType.income,
        name: 'Rent',
        icon: 'house',
        color: 0xFF112233,
      ),
    );
    await dated(
      'categories',
      transport,
      () => store.saveCategory(
        id: transport,
        type: EntryType.expense,
        name: 'Travel',
        icon: 'bus',
        color: 0xFF112233,
      ),
    );
    await dated('categories', other, () => store.reorderCategories([other]));
    await dated(
      'categories',
      other,
      () => store.setCategoryArchived(other, true),
    );
    await dated(
      'accounts',
      null,
      () => store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0),
    );
    await dated(
      'accounts',
      cash,
      () => store.saveAccount(
        id: cash,
        name: 'Purse',
        icon: 'coins',
        openingBalance: 0,
      ),
    );
    await dated('accounts', cash, () => store.reorderAccounts([cash]));
    await dated('accounts', cash, () => store.archiveAccount(cash));
  });

  test('tells the screens about a change', () async {
    var calls = 0;
    store.addListener(() => calls++);
    await store.saveEntry(record(1));
    expect(calls, greaterThan(0));
  });

  test('everything is still there after the app is closed', () async {
    final folder = Directory.systemTemp.createTempSync('magpence_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/records.sqlite');

    final db1 = AppDatabase(NativeDatabase(file));
    final first = AppStore(db1);
    await first.load();
    final tag = await first.addTag('work');
    await first.setCurrency('LKR');
    await first.setTheme('plum');
    await first.setBrightness('dark');
    await first.saveEntry(record(12.5, id: 'a', note: 'Tea', tags: [tag]));
    await db1.close();

    final db2 = AppDatabase(NativeDatabase(file));
    addTearDown(db2.close);
    final second = AppStore(db2);
    await second.load();
    expect(second.isSetUp, isTrue);
    expect(second.currency.code, 'LKR');
    expect(second.theme, 'plum');
    expect(second.brightness, 'dark');
    expect(second.entries.single.note, 'Tea');
    expect(second.entries.single.tagIds, [tag]);
    expect(second.balanceOf(cash), -12500);
    expect(second.categories.length, 18);
  });
}
