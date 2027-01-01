import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/budget.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/domain/reminders.dart';
// Comes with drift, and only reads the files here.
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' show sqlite3;

import '../support/app.dart';

/// The database of the app itself, in a file and another isolate. It copies
/// the files before each step of an upgrade, or fails at one.
class _Phone extends AppDatabase {
  _Phone(this._folder, {this.failAt}) : super(driftDatabase(name: 'magpence'));

  final Directory _folder;
  final String? failAt;
  final copies = <Directory>[];

  @override
  Future<void> customStatement(String statement, [List<dynamic>? args]) {
    if (failAt case final part?) {
      if (statement.contains(part)) throw StateError('stopped');
    } else {
      final to = Directory('${_folder.path}/${copies.length}')..createSync();
      for (final f in _folder.listSync().whereType<File>()) {
        f.copySync('${to.path}/${f.uri.pathSegments.last}');
      }
      copies.add(to);
    }
    return super.customStatement(statement, args);
  }
}

/// People update the app and must keep their records. The files in
/// `test/fixtures` are databases as earlier versions made them. Never change
/// one: when `schemaVersion` goes up, add a new file and keep testing the old
/// ones.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final versions = [
    for (final n in [1, 2, 3, 4, 5, 6, 7, 8])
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

  test('a database from version 8 opens with everything in it', () async {
    final store = await open(versions[7]);
    final i = store.interestOf('fixed')!;
    expect(i.term, (start: DateTime(2026, 9, 15), end: DateTime(2027, 9, 15)));
    expect((i.rate, i.doneUntil), (5000, DateTime(2026, 12, 14)));
    expect(i.at(DateTime(2026, 9, 14)).rate, 4000);
    final r = store.recurring.firstWhere((r) => r.id == 'monthly');
    expect((r.type, r.amount), (EntryType.transfer, 50000));
    expect((r.accountId, r.toAccountId), (cash, 'fixed'));
    final e = store.pending.firstWhere((e) => e.id == 'monthly-2026-12-15');
    expect((e.amount, e.toAmount), (0, 50000));
    expect(store.needsAmounts(e), isTrue);
  });

  // The published version has version 5.
  for (final (i, sql) in versions.take(7).indexed) {
    test('version ${i + 1} loses nothing on the way to deposits', () async {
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
      expect(Reminder.values.any(store.remindsOf), i >= 5);
      expect(store.recurring.every((r) => r.toAccountId == null), isTrue);
      expect(store.accounts.any((a) => a.earnsInterest), i == 6);
      expect(store.accounts.every((a) => a.depositStart == null), isTrue);
      expect(store.maturedDeposits, isEmpty);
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

    test(
      'and a backup from before keeps the name it had',
      () => withClock(Clock.fixed(testNow), () async {
        final store = await open(phone());
        final text = (await store.makeBackup()).toText().replaceFirst(
          '"name":"Rent"',
          '"name":"Housing"',
        );
        await store.restoreBackup(store.readBackup(text), fromFile: true);
        expect(store.category('expense-housing')!.name, 'Housing');
        expect(store.entries, hasLength(4));
      }),
    );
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

  group('A phone that stops during', () {
    late Directory folder;

    setUp(() {
      final messenger =
          TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
      folder = Directory.systemTemp.createTempSync('magpence_test');
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(channel, (_) async => folder.path);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      addTearDown(() => folder.deleteSync(recursive: true));
    });

    /// The version in the file, and all rows of the tables in it.
    (int, Map<String, List<Map<String, Object?>>>) read(File file) {
      final raw = sqlite3.open(file.path);
      try {
        return (
          raw.userVersion,
          {
            for (final t in raw.select(
              "SELECT name FROM sqlite_master WHERE type = 'table'",
            ))
              t['name'] as String: [
                for (final row in raw.select('SELECT * FROM "${t['name']}"'))
                  {...row},
              ],
          },
        );
      } finally {
        raw.close();
      }
    }

    void hasAll(
      Map<String, List<Map<String, Object?>>> now,
      Map<String, List<Map<String, Object?>>> before,
    ) {
      for (final MapEntry(key: name, value: rows) in before.entries) {
        expect(now[name], hasLength(rows.length), reason: name);
        for (final (n, row) in rows.indexed) {
          for (final MapEntry(key: column, :value) in row.entries) {
            expect(now[name]![n][column], value, reason: '$name.$column');
          }
        }
      }
    }

    /// Opens the file as it was at each step, as after the power went.
    Future<void> openEach(
      _Phone phone,
      int from,
      Map<String, List<Map<String, Object?>>> before,
    ) async {
      final own = File('${folder.path}/magpence.sqlite');
      final seen = <int>{};
      for (final copy in phone.copies) {
        final file = File('${copy.path}/magpence.sqlite');
        final (version, _) = read(file);
        seen.add(version);
        expect(version, anyOf(from, 8));
        final db = AppDatabase(NativeDatabase(file));
        await db.customSelect('SELECT 1').get();
        await db.close();
        final (after, rows) = read(file);
        expect(after, 8);
        hasAll(rows, before);
      }
      expect(seen, contains(from));
      expect(read(own).$1, 8);
    }

    for (final (i, sql) in versions.take(7).indexed) {
      test('the update from version ${i + 1} loses nothing', () async {
        final file = File('${folder.path}/magpence.sqlite');
        sqlite3.open(file.path)
          ..execute(sql)
          ..close();
        final (_, before) = read(file);

        // An error, after some columns were added.
        for (final part in [
          if (i < 6) 'interest_months',
          'deposit_end',
          'interest_before',
          if (i > 0) 'to_account_id',
        ]) {
          final broken = _Phone(folder, failAt: part);
          await expectLater(
            broken.customSelect('SELECT 1').get(),
            throwsA(anything),
            reason: part,
          );
          await broken.close();
          final (version, rows) = read(file);
          expect(version, i + 1);
          expect(rows, before);
        }

        final db = _Phone(folder);
        final store = AppStore(db);
        await withClock(Clock.fixed(testNow), store.load);
        expect(store.records, isNotEmpty);
        await db.close();
        hasAll(
          {...read(file).$2}..remove('settings'),
          {...before}..remove('settings'),
        );
        expect(db.copies.length, greaterThan(i < 6 ? 9 : 3));
        // Housing isn't in these, so every row stays as it was.
        await openEach(db, i + 1, before);
      });
    }

    test('the first start still starts well', () async {
      final broken = _Phone(folder, failAt: 'user_version');
      await expectLater(
        broken.customSelect('SELECT 1').get(),
        throwsA(anything),
      );
      await broken.close();
      final db = _Phone(folder);
      await db.customSelect('SELECT 1').get();
      await db.close();
      final (version, rows) = read(File('${folder.path}/magpence.sqlite'));
      expect(version, 8);
      expect(rows['accounts'], hasLength(1));
      await openEach(
        db,
        0,
        rows
          ..remove('categories')
          ..remove('accounts'),
      );
      expect(db.copies.length, greaterThan(9));
    });
  });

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
