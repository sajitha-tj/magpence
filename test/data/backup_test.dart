import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/backup.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/reminders.dart';

import '../support/app.dart';

void main() {
  Future<(AppStore, AppDatabase)> full([int version = 8]) async {
    final sql = File('test/fixtures/database_v$version.sql').readAsStringSync();
    final db = AppDatabase(
      NativeDatabase.memory(setup: (raw) => raw.execute(sql)),
    );
    return (await newStore(db), db);
  }

  Future<Object?> tables(AppDatabase db) async =>
      (jsonDecode((await Backup.of(db, testNow)).toText())
          as Map<String, Object?>)['tables'];

  void at(String name, Future<void> Function() body) =>
      test(name, () => withClock(Clock.fixed(testNow), body));

  FileProblem? problemOf(void Function() work) {
    try {
      work();
      return null;
    } on FileProblem catch (e) {
      return e;
    }
  }

  at('a backup puts everything on another phone', () async {
    final (from, fromDb) = await full();
    final text = (await from.makeBackup()).toText();
    final to = await newStore();
    final backup = to.readBackup(text);
    expect(backup.savedAt, testNow);
    expect(backup.records, from.entries.length);
    expect(backup.budgets, 2);
    expect(backup.recurring, 3);
    expect(backup.lastRecord, testNow);
    await to.restoreBackup(backup, fromFile: true);
    expect((await to.makeBackup()).toText(), text);
    expect(to.trash.single.id, 'd');
    expect(to.pending.map((e) => e.note), ['Interest', '', 'Gym']);
    expect(to.currency.code, 'LKR');
    expect(to.lastBackup, testNow);
    expect(await tables(fromDb), isNotEmpty);
  });

  at('a backup keeps the order of the accounts', () async {
    final from = await newStore();
    await from.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
    final order = [from.accounts.last.id, cash];
    await from.reorderAccounts(order);
    final to = await newStore();
    final text = (await from.makeBackup()).toText();
    await to.restoreBackup(to.readBackup(text), fromFile: true);
    expect([for (final a in to.accounts) a.id], order);
  });

  at('every table is in a backup, except for the kept copies', () async {
    final (store, db) = await full();
    await store.backupSaved(await store.makeBackup());
    final all = await tables(db) as Map<String, Object?>;
    expect(
      all.keys.toSet(),
      {for (final t in db.allTables) t.actualTableName}
          .difference({'kept_copies'}),
    );
    for (final MapEntry(:key, :value) in all.entries) {
      expect(value, isNotEmpty, reason: key);
    }
    expect(jsonEncode(all['settings']), isNot(contains('lastBackup')));
  });

  at('a restore can be undone with the copy that it keeps', () async {
    final (store, db) = await full();
    final before = await tables(db);
    final other = await newStore();
    await other.setCurrency('USD');
    await store.restoreBackup(
      store.readBackup((await other.makeBackup()).toText()),
      fromFile: true,
    );
    expect(store.entries, isEmpty);
    expect(store.currency.code, 'USD');
    final copy = store.keptCopies.firstWhere((c) => !c.beforeImport);
    expect(copy.records, 5);
    await store.restoreBackup(
      await store.readKeptCopy(copy.id),
      fromFile: false,
    );
    expect(await tables(db), before);
    expect(store.keptCopies, hasLength(3));
  });

  test('kept copies go after 30 days', () async {
    late AppDatabase db;
    await withClock(Clock.fixed(testNow), () async {
      final store = await newStore(db = AppDatabase(NativeDatabase.memory()));
      await store.restoreBackup(await store.makeBackup(), fromFile: true);
      expect(store.keptCopies, hasLength(1));
    });
    for (final (days, left) in [(30, 1), (31, 0)]) {
      await withClock(Clock.fixed(testNow.add(Duration(days: days))), () async {
        final store = AppStore(db);
        await store.load();
        expect(store.keptCopies, hasLength(left), reason: '$days days');
      });
    }
  });

  at('files that are not a backup are told apart', () async {
    final (store, _) = await full();
    final good =
        jsonDecode((await store.makeBackup()).toText()) as Map<String, Object?>;
    String? say(void Function(Map<String, dynamic> file) change) {
      final file = jsonDecode(jsonEncode(good)) as Map<String, dynamic>;
      change(file);
      return problemOf(() => store.readBackup(jsonEncode(file)))?.text;
    }

    expect(say((_) {}), isNull);
    for (final text in ['', 'Date,Amount', '[]', '{}', '{"app":"other"}']) {
      expect(
        problemOf(() => store.readBackup(text))?.text,
        contains('isn’t a Magpence backup'),
        reason: text,
      );
    }
    expect(say((f) => f['schema'] = 99), contains('newer version'));
    expect(say((f) => f['format'] = 2), contains('newer version'));

    Map<String, dynamic> entry(Map<String, dynamic> f) =>
        ((f['tables'] as Map)['entries'] as List).first as Map<String, dynamic>;
    final damages = <String, void Function(Map<String, dynamic>)>{
      'no tables': (f) => f.remove('tables'),
      'no accounts': (f) => (f['tables'] as Map)['accounts'] = <Object>[],
      'text amount': (f) => entry(f)['amount'] = '5',
      'no amount': (f) => entry(f).remove('amount'),
      'zero amount': (f) => entry(f)['amount'] = 0,
      'bad date': (f) => entry(f)['local_time'] = 'soon',
      'unknown column': (f) => entry(f)['x" TEXT); --'] = 1,
      'null type': (f) => entry(f)['type'] = null,
      'unknown type': (f) => entry(f)['type'] = 'gift',
    };
    for (final MapEntry(key: name, value: damage) in damages.entries) {
      expect(say(damage), contains('damaged'), reason: name);
    }
  });

  at('a restore that fails changes nothing', () async {
    final (store, db) = await full();
    final before = await tables(db);
    final file =
        jsonDecode((await store.makeBackup()).toText()) as Map<String, dynamic>;
    final entries = (file['tables'] as Map)['entries'] as List;
    (entries.first as Map)['category_id'] = 'gone';
    final backup = store.readBackup(jsonEncode(file));
    await expectLater(
      store.restoreBackup(backup, fromFile: true),
      throwsA(isA<FileProblem>()),
    );
    expect(await tables(db), before);
    expect(store.keptCopies, hasLength(1));
    expect(store.entries, hasLength(5));
  });

  at('reminders and the switch of each bill come along', () async {
    final (from, _) = await full();
    await from.setReminder(Reminder.day, true);
    await from.setReminderDays({1, 5});
    await from.setRemindBefore(3);
    await from.setHideInReminders(true);
    final to = await newStore();
    await to.restoreBackup(
      to.readBackup((await from.makeBackup()).toText()),
      fromFile: true,
    );
    expect(Reminder.values.where(to.remindsOf), [Reminder.day, Reminder.bills]);
    expect(to.reminderTime(Reminder.bills), 7 * 60 + 30);
    expect(to.reminderDays, {1, 5});
    expect(to.remindBefore, 3);
    expect(to.hideInReminders, isTrue);
    expect([for (final r in to.recurring) r.remind], [true, false, true]);
  });

  at('a backup from the published version still opens', () async {
    final (store, _) = await full(7);
    final file =
        jsonDecode((await store.makeBackup()).toText()) as Map<String, dynamic>;
    file['schema'] = 5;
    final all = file['tables'] as Map;
    for (final r in all['recurring_items'] as List) {
      (r as Map).remove('remind');
    }
    (all['settings'] as List).removeWhere(
      (s) => ((s as Map)['key'] as String).startsWith('reminder.'),
    );
    await store.setHideInReminders(true);
    await store.restoreBackup(
      store.readBackup(jsonEncode(file)),
      fromFile: true,
    );
    expect(store.records, hasLength(5));
    expect(store.recurring, hasLength(2));
    expect(store.recurring.every((r) => r.remind), isTrue);
    expect(Reminder.values.any(store.remindsOf), isFalse);
    // What this phone hides stays hidden.
    expect(store.hideInReminders, isTrue);
  });

  at('settings of reminders that make no sense are left aside', () async {
    final (store, db) = await full();
    for (final (key, value) in [
      ('reminder.bills.time', '9999'),
      ('reminder.bills.before', '-4'),
      ('reminder.day.days', 'x'),
    ]) {
      await db
          .into(db.settings)
          .insertOnConflictUpdate(
            SettingsCompanion.insert(key: key, value: value),
          );
    }
    await store.load();
    expect(store.reminderTime(Reminder.bills), 9 * 60);
    expect(store.remindBefore, 1);
    expect(store.reminderDays, hasLength(7));
  });

  at('a backup from before a column was added still opens', () async {
    final (store, _) = await full(7);
    final file =
        jsonDecode((await store.makeBackup()).toText()) as Map<String, dynamic>;
    file['schema'] = 1;
    final all = file['tables'] as Map;
    for (final t in [
      'budgets',
      'budget_categories',
      'recurring_items',
      'recurring_tags',
    ]) {
      all.remove(t);
    }
    for (final e in all['entries'] as List) {
      (e as Map).remove('pending');
    }
    await store.restoreBackup(
      store.readBackup(jsonEncode(file)),
      fromFile: true,
    );
    expect(store.pending, isEmpty);
    expect(store.entries, hasLength(6));
    expect(store.recurring, isEmpty);
  });
}
