import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/budget.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/domain/reminders.dart';

import '../support/app.dart';

/// People update the app and must keep their records. The files in
/// `test/fixtures` are databases as earlier versions made them. Never change
/// one: when `schemaVersion` goes up, add a new file and keep testing the old
/// ones.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final versions = [
    for (final n in [1, 2, 3, 4, 5, 6, 7])
      File('test/fixtures/database_v$n.sql').readAsStringSync(),
  ];

  Future<List<String>> layoutOf(AppDatabase db) async => [
    for (final row
        in await db
            .customSelect(
              'SELECT sql FROM sqlite_master WHERE sql IS NOT NULL '
              'ORDER BY name',
            )
            .get())
      row.read<String>('sql'),
  ];

  Future<AppStore> open(String sql) async {
    final db = AppDatabase(
      NativeDatabase.memory(setup: (raw) => raw.execute(sql)),
    );
    addTearDown(db.close);
    final store = AppStore(db);
    await withClock(Clock.fixed(testNow), store.load);
    return store;
  }

  test('a database from version 1 opens with everything in it', () async {
    final store = await open(versions[0]);
    expect(store.currency.code, 'LKR');
    expect([for (final e in store.entries) e.id], ['a', 'c', 'b']);
    final lunch = store.entries.first;
    expect(lunch.type, EntryType.expense);
    expect(lunch.amount, 1250500);
    expect(lunch.when, testNow);
    expect(lunch.note, 'Lunch');
    expect(lunch.tagIds, ['work']);
    expect(store.category(lunch.categoryId)!.name, 'Meals');
    expect(store.entries[1].toAccountId, 'bank');
    expect(store.trash.single.id, 'd');
    expect(store.balanceOf(cash), 5000000 + 90000000 - 1250500 - 2000000);
    expect(store.balanceOf('bank'), 2000000);
    expect(store.account('bank')!.archived, isTrue);
    expect(store.pending, isEmpty);
  });

  test(
    'a database from version 1 takes budgets and recurring records',
    () async {
      final store = await open(versions[0]);
      await withClock(Clock.fixed(testNow), () async {
        await store.saveBudget(
          const Budget(id: '2026-12', limit: 5000000, categories: {food: null}),
        );
        await store.saveRecurring(
          Recurring(
            id: 'r',
            type: EntryType.expense,
            amount: 1000,
            accountId: cash,
            categoryId: food,
            start: DateTime(2026, 12, 28),
            asks: true,
            tagIds: const ['work'],
          ),
        );
        expect(store.budgetStatus(testNow)!.spent, 1250500);
        expect(store.pending.single.tagIds, ['work']);
        expect(store.entries, hasLength(3));
      });
    },
  );

  test('a database from version 2 opens with everything in it', () async {
    final store = await open(versions[1]);
    expect(store.entries, hasLength(4));
    expect(store.trash.single.id, 'd');
    expect(store.pending.single.note, 'Gym');
    final budget = store.budget('2026-12')!;
    expect(budget.limit, 80000000);
    expect(budget.setAside, isTrue);
    expect(budget.categories, {food: 75000000});
    final usual = store.templates.single;
    expect(usual.name, 'Usual');
    expect(usual.automatic, isTrue);
    expect(usual.categories, {food: null});
    final [gym, rent] = store.recurring;
    expect(rent.amount, 65000000);
    expect(rent.tagIds, ['work']);
    expect(rent.start, DateTime(2026));
    expect(rent.end, DateTime(2027, 12, 1));
    expect(rent.repeat, Repeat.month);
    expect(gym.repeat, Repeat.week);
    expect(gym.every, 2);
    expect(gym.asks, isTrue);
    expect(gym.paused, isTrue);
  });

  test('a database from version 3 opens with everything in it', () async {
    final store = await open(versions[2]);
    expect(store.entries, hasLength(4));
    expect(store.keptCopies.single.records, 4);
    expect(store.keptCopies.single.beforeImport, isTrue);
  });

  test('a database from version 4 opens with everything in it', () async {
    final store = await open(versions[3]);
    expect(store.records, hasLength(5));
    expect(store.isSeparate('usd'), isTrue);
    expect(store.currencyOf('usd').code, 'USD');
    expect(store.balanceOf('usd'), 1605000 - 365000);
    final move = store.entries.firstWhere((e) => e.id == 'move');
    expect((move.type, move.amount), (EntryType.income, 120139000));
    expect(store.liveRate('USD')!.value, 330.25);
    expect(store.bankAddress('USD')!.host, 'rates.bank.lk');
    expect(store.liveRates, isFalse);
    expect(store.usesOwnRate('USD'), isFalse);
  });

  test('a database from version 5 opens with everything in it', () async {
    final store = await open(versions[4]);
    expect(store.records, hasLength(5));
    expect(store.usesOwnRate('USD'), isFalse);
    expect(store.usesOwnRate('JPY'), isTrue);
    expect(store.rateOf('JPY')!.value, 2.1);
    expect(store.liveRate('JPY')!.value, 2.02);
  });

  test('a database from version 6 opens with everything in it', () async {
    final store = await open(versions[5]);
    expect(store.records, hasLength(5));
    final [gym, rent] = store.recurring;
    expect((gym.remind, rent.remind), (true, false));
    expect(store.remindsOf(Reminder.bills), isTrue);
    expect(store.reminderTime(Reminder.bills), 7 * 60 + 30);
  });

  test('a database from version 7 opens with everything in it', () async {
    final store = await open(versions[6]);
    final i = store.interestOf('usd')!;
    expect((i.rate, i.tax, i.months, i.day), (2500, 5000, 3, 15));
    expect((i.month, i.lowest), (2, true));
    expect(
      (i.since, i.doneUntil),
      (DateTime(2026, 10, 20), DateTime(2026, 11, 15)),
    );
    expect(store.interestOf(cash), isNull);
    expect(store.pending, hasLength(2));
  });

  // The published version has version 5.
  for (final (i, sql) in versions.take(6).indexed) {
    test('version ${i + 1} loses nothing on the way to interest', () async {
      final before = <String, List<Map<String, Object?>>>{};
      final db = AppDatabase(
        NativeDatabase.memory(
          setup: (raw) {
            raw.execute(sql);
            for (final table in raw.select(
              "SELECT name FROM sqlite_master WHERE type = 'table'",
            )) {
              final name = table['name'] as String;
              before[name] = [
                for (final row in raw.select('SELECT * FROM "$name"')) {...row},
              ];
            }
          },
        ),
      );
      addTearDown(db.close);
      await db.customSelect('SELECT 1').get();
      expect(before['entries'], isNotEmpty);
      for (final MapEntry(key: name, value: old) in before.entries) {
        final now = await db.customSelect('SELECT * FROM "$name"').get();
        expect(now, hasLength(old.length), reason: name);
        for (final (n, row) in old.indexed) {
          for (final MapEntry(key: column, :value) in row.entries) {
            expect(now[n].data[column], value, reason: '$name.$column');
          }
        }
      }
      final store = AppStore(db);
      await withClock(Clock.fixed(testNow), store.load);
      expect(store.recurring.every((r) => r.remind), i < 5);
      expect(Reminder.values.any(store.remindsOf), i == 5);
      expect(store.accounts.every((a) => !a.earnsInterest), isTrue);
      expect(store.waiting.any((e) => e.isInterest), isFalse);
    });
  }

  group('Housing becomes Rent', () {
    // What a phone with version 2 has, with this category in use.
    String phone({String name = 'Housing', String more = ''}) =>
        versions[1].replaceFirst(
          'PRAGMA user_version',
          "INSERT INTO categories VALUES ('expense-housing', 'expense', "
              "'$name', 'house', 4285156578, 3, 0, 1798440000);"
              "UPDATE entries SET category_id = 'expense-housing' "
              "WHERE note = 'Rent';"
              "UPDATE recurring_items SET category_id = 'expense-housing' "
              "WHERE id = 'rent';"
              "INSERT INTO budget_categories VALUES "
              "('2026-12', 'expense-housing', 65000000);"
              '$more PRAGMA user_version',
        );

    test('with everything that uses it', () async {
      final store = await open(phone());
      final rent = store.category('expense-housing')!;
      expect(rent.name, 'Rent');
      // An update adds no category to anyone's own list.
      expect(store.categories, hasLength(3));
      expect((rent.icon, rent.color, rent.position), ('house', 4285156578, 3));
      expect(
        store.entries.firstWhere((e) => e.note == 'Rent').categoryId,
        rent.id,
      );
      expect(
        store.recurring.firstWhere((r) => r.id == 'rent').categoryId,
        rent.id,
      );
      expect(store.budget('2026-12')!.categories[rent.id], 65000000);
    });

    test('but not when it was renamed, or when there is a Rent', () async {
      final renamed = await open(phone(name: 'Home'));
      expect(renamed.category('expense-housing')!.name, 'Home');
      final both = await open(
        phone(
          more:
              "INSERT INTO categories VALUES ('mine', 'expense', ' rent', "
              "'house', 1, 4, 0, 1798440000);",
        ),
      );
      expect(both.category('expense-housing')!.name, 'Housing');
      expect(both.category('mine')!.name, ' rent');
    });

    test('and an income category called Rent does not matter', () async {
      final store = await open(
        phone(
          more:
              "INSERT INTO categories VALUES ('let', 'income', 'Rent', "
              "'house', 1, 4, 0, 1798440000);",
        ),
      );
      expect(store.category('expense-housing')!.name, 'Rent');
    });

    test('and a backup from before keeps the name it had', () async {
      final store = await open(phone());
      final text = (await store.makeBackup()).toText().replaceFirst(
        '"name":"Rent"',
        '"name":"Housing"',
      );
      await store.restoreBackup(store.readBackup(text), fromFile: true);
      expect(store.category('expense-housing')!.name, 'Housing');
      expect(store.entries, hasLength(4));
    });
  });

  for (final (i, sql) in versions.indexed) {
    test('version ${i + 1} ends up with the tables of a new phone', () async {
      final old = AppDatabase(
        NativeDatabase.memory(setup: (raw) => raw.execute(sql)),
      );
      final fresh = AppDatabase(NativeDatabase.memory());
      addTearDown(old.close);
      addTearDown(fresh.close);
      expect(
        await layoutOf(old),
        await layoutOf(fresh),
        reason:
            'An updated phone and a new phone have different tables. Raise '
            'schemaVersion in lib/data/database.dart and add a migration.',
      );
    });
  }

  // An app that looked for another file would open empty after an update.
  test('an updated app opens the file the records are in', () async {
    final messenger =
        TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
    final folder = Directory.systemTemp.createTempSync('magpence_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    messenger.setMockMethodCallHandler(channel, (_) async => folder.path);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final earlier = AppDatabase(
      NativeDatabase(
        File('${folder.path}/magpence.sqlite'),
        setup: (raw) => raw.execute(versions[0]),
      ),
    );
    await earlier.customSelect('SELECT 1').get();
    await earlier.close();

    final db = AppDatabase();
    final store = AppStore(db);
    await withClock(Clock.fixed(testNow), store.load);
    final notes = [for (final e in store.entries) e.note];
    await db.close();
    expect(notes, contains('Lunch'));
  });
}
