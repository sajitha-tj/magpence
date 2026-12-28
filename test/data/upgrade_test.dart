import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';

import '../support/app.dart';

/// People update the app and must keep their records. The files in
/// `test/fixtures` are databases as earlier versions made them. Never change
/// one: when `schemaVersion` goes up, add a new file and keep testing the old
/// ones.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final version1 = File('test/fixtures/database_v1.sql').readAsStringSync();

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

  test('a database from version 1 opens with everything in it', () async {
    final db = AppDatabase(
      NativeDatabase.memory(setup: (raw) => raw.execute(version1)),
    );
    addTearDown(db.close);
    final store = AppStore(db);
    await withClock(Clock.fixed(testNow), store.load);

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
  });

  test('the tables have not changed without a new version', () async {
    final old = AppDatabase(
      NativeDatabase.memory(setup: (raw) => raw.execute(version1)),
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
        setup: (raw) => raw.execute(version1),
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
