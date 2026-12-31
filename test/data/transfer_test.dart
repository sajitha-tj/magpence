import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';

import '../support/app.dart';

/// Transfers that repeat, as time goes by.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late AppStore store;
  late String bank;

  Future<T> on<T>(DateTime day, Future<T> Function() work) =>
      withClock(Clock.fixed(day), work);
  Future<T> today<T>(Future<T> Function() work) => on(testNow, work);

  Future<void> openOn(DateTime day) async {
    store = AppStore(db);
    await on(day, store.load);
  }

  Recurring transfer(
    num amount, {
    String from = cash,
    required String to,
    String category = other,
    bool asks = false,
    DateTime? start,
  }) => Recurring(
    id: 'move',
    type: EntryType.transfer,
    amount: (amount * 1000).round(),
    accountId: from,
    toAccountId: to,
    categoryId: category,
    start: start ?? DateTime(2026, 12, 28),
    asks: asks,
    remind: false,
  );

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await today(() async {
      store = await newStore(db);
      await store.setCurrency('LKR');
      await store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
      bank = store.accounts.last.id;
    });
  });

  test('between two accounts that count is neither in nor out', () async {
    await today(() async {
      await store.saveBudget(budgetOf(50000, setAside: true));
      await store.saveRecurring(transfer(100, to: bank));
      final e = store.records.single;
      expect(
        (e.type, e.amount, e.toAmount),
        (EntryType.transfer, 100000, null),
      );
      expect((e.categoryId, e.toAccountId, e.pending), (null, bank, false));
      expect(store.balanceOf(bank), 100000);
      expect(store.categoryOf(store.recurring.single), isNull);
      expect(store.recurringCounted, isEmpty);
      expect(store.budgetStatus(testNow)!.spent, 0);
    });
    await openOn(DateTime(2027, 2, 28));
    expect(store.records, hasLength(3));
    await openOn(DateTime(2027, 2, 28));
    expect(store.balanceOf(bank), 300000);
  });

  test('can be skipped, restored and undone', () async {
    await today(() async {
      await store.saveRecurring(transfer(100, to: bank, asks: true));
      final id = store.pending.single.id;
      expect(store.balanceOf(bank), 0);
      await store.approve(id);
      expect(store.balanceOf(bank), 100000);
      await store.unapprove(id);
      await store.moveToTrash(id);
      expect(store.pending, isEmpty);
      await store.catchUp();
      expect(store.pending, isEmpty);
      await store.restore(id);
      expect(store.pending, hasLength(1));
    });
  });

  test('to a separate account counts as spending, and is set aside', () async {
    await today(() async {
      final usd = await dollars(store);
      await store.saveBudget(budgetOf(50000, setAside: true));
      await store.saveRecurring(
        transfer(10, to: usd, category: food, start: DateTime(2026, 12, 30)),
      );
      final counted = store.recurringCounted.single;
      expect(
        (counted.type, counted.amount, counted.categoryId),
        (EntryType.expense, 3300000, food),
      );
      expect(counted.accountId, cash);
      expect(store.budgetStatus(testNow)!.bills, 3300000);
    });
  });

  test('in two currencies uses the rate of the day', () async {
    late String usd;
    await today(() async {
      usd = await dollars(store);
      await store.saveRecurring(transfer(10, to: usd));
      final e = store.records.single;
      expect((e.amount, e.toAmount, e.pending), (3300000, 10000, false));
      await store.setOwnRate('USD', 350);
      expect(store.records.single.amount, 3300000);
    });
    await openOn(DateTime(2027, 1, 28));
    expect(store.records.map((e) => e.amount), [3500000, 3300000]);
    expect(store.balanceOf(usd), 1625000);
  });

  test(
    'without a rate waits, and is not approved without its amount',
    () async {
      await today(() async {
        final usd = await dollars(store, rate: null);
        final r = transfer(10, to: usd, category: food);
        await store.saveRecurring(r);
        expect(store.asksFirst(r), isTrue);
        expect(store.recurringCounted, isEmpty);
        final e = store.pending.single;
        expect((e.amount, e.toAmount), (0, 10000));
        expect(store.needsAmounts(e), isTrue);
        await expectLater(store.approve(e.id), throwsStateError);
        expect(store.pending, hasLength(1));
        await store.saveEntry(
          Entry(
            id: e.id,
            type: e.type,
            amount: 3400000,
            accountId: e.accountId,
            toAccountId: e.toAccountId,
            toAmount: e.toAmount,
            categoryId: food,
            when: e.when,
            source: e.source,
          ),
        );
        expect(store.pending, isEmpty);
        expect(store.balanceOf(usd), 1615000);
        await store.catchUp();
        expect(store.waiting, isEmpty);
      });
    },
  );

  group('Archiving', () {
    test('either account stops it, and it isn’t made up for', () async {
      for (final id in [bank, cash]) {
        await today(() async {
          await store.saveAccount(
            name: 'More',
            icon: 'bank',
            openingBalance: 0,
          );
          await store.saveRecurring(
            transfer(100, to: bank, start: DateTime(2027, 1, 5)),
          );
          expect(store.repeatsIn(id), (1, 0));
          await store.archiveAccount(id);
          expect(store.hasStopped(store.recurring.single), isTrue);
        });
        await openOn(DateTime(2027, 3, 1));
        expect(store.entries, isEmpty);
        await on(DateTime(2027, 3), () => store.useAgain([id]));
        expect(store.entries, isEmpty);
        expect(store.hasStopped(store.recurring.single), isFalse);
        await store.removeRecurring('move');
      }
    });

    test('moves it, but never to the other side of itself', () async {
      await today(() async {
        await store.saveRecurring(
          transfer(100, to: bank, start: DateTime(2027, 1, 5)),
        );
        await store.saveRecurring(
          transfer(50, to: bank, asks: true).copyWith(),
        );
        expect(store.transfersBetween(bank, cash), 2);
        await store.archiveAccount(bank, moveTo: cash);
        final r = store.recurring.single;
        expect((r.accountId, r.toAccountId), (cash, bank));
        expect(store.pending.map((e) => e.toAccountId), everyElement(bank));
        await store.useAgain([bank]);
        await store.saveAccount(name: 'New', icon: 'bank', openingBalance: 0);
        final next = store.accounts.last.id;
        await store.archiveAccount(bank, moveTo: next);
        expect(store.recurring.single.toAccountId, next);
        expect(store.pending.single.toAccountId, next);
      });
    });
  });

  test('an account of it can’t be removed, and its category can', () async {
    await today(() async {
      await store.saveRecurring(
        transfer(100, to: bank, category: food, start: DateTime(2027, 1, 5)),
      );
      expect(store.accountInUse(bank), isTrue);
      expect(store.accountInUse(cash), isTrue);
      // Nobody sees the category of one that doesn't count.
      expect(store.categoryRepeats(food), 0);
      await store.removeCategory(food);
      expect(store.category(food), isNull);
      expect(store.recurring.single.toAccountId, bank);
    });
  });

  test('follows accounts that become separate, and back', () async {
    await today(() async {
      await store.saveRecurring(
        transfer(100, to: bank, start: DateTime(2027, 1, 5)),
      );
      Future<void> separate(bool on) => store.saveAccount(
        id: bank,
        name: 'Bank',
        icon: 'bank',
        openingBalance: 0,
        separate: on,
      );
      await separate(true);
      expect(store.recurringCounted.single.type, EntryType.expense);
      expect(store.categoryRepeats(other), 1);
      await separate(false);
      expect(store.recurringCounted, isEmpty);
    });
  });

  test('opens from a backup without categories for its kind', () async {
    late Map<String, dynamic> f;
    await today(() async {
      final usd = await dollars(store);
      await store.saveRecurring(
        transfer(10, from: usd, to: cash, start: DateTime(2026, 12, 30)),
      );
      f = jsonDecode(
        (await store.makeBackup()).toText(),
      ) as Map<String, dynamic>;
    });
    for (final type in ['income', 'expense']) {
      final tables = f['tables'] as Map;
      final all = [...tables['categories'] as List];
      (tables['categories'] as List).removeWhere(
        (c) => (c as Map)['type'] == type,
      );
      for (final r in tables['recurring_items'] as List) {
        (r as Map)['category_id'] = type == 'income' ? food : salary;
      }
      await today(
        () => store.restoreBackup(
          store.readBackup(jsonEncode(f)),
          fromFile: true,
        ),
      );
      expect(store.recurringCounted, hasLength(1));
      await openOn(DateTime(2027, 1, 5));
      expect(store.entries.single.type, EntryType.income);
      expect(store.category(store.entries.single.categoryId), isNotNull);
      expect(
        store.categories.where((c) => c.type.name == type).map((c) => c.name),
        type == 'income' ? ['Interest', 'Other'] : ['Other'],
      );
      tables['categories'] = all;
    }
  });

  test('brings a category back when the other kind has its id', () async {
    await today(() async {
      final f = jsonDecode((await store.makeBackup()).toText()) as Map;
      final tables = f['tables'] as Map;
      final one = (tables['categories'] as List).cast<Map>().firstWhere(
        (c) => c['id'] == 'income-other',
      );
      one['type'] = 'expense';
      tables['categories'] = [one];
      for (final name in ['entries', 'recurring_items']) {
        (tables[name] as List).clear();
      }
      await store.restoreBackup(
        store.readBackup(jsonEncode(f)),
        fromFile: true,
      );
      for (final type in [EntryType.income, EntryType.expense]) {
        expect(store.category(store.otherCategory(type))!.type, type);
      }
    });
  });

  test('one that fails neither stops the others nor the app', () async {
    await today(() async {
      await store.saveRecurring(
        transfer(100, to: bank, start: DateTime(2027, 1, 5)),
      );
      await store.saveRecurring(
        bill(5, id: 'gym', start: DateTime(2027, 1, 5)),
      );
    });
    await db.customStatement(
      "CREATE TRIGGER broken BEFORE INSERT ON entries "
      "WHEN NEW.id = 'move-2027-02-05' BEGIN SELECT RAISE(ABORT, 'no'); END",
    );
    await openOn(DateTime(2027, 2, 10));
    expect(store.records.map((e) => e.id), [
      'gym-2027-02-05',
      'gym-2027-01-05',
    ]);
    await db.customStatement('DROP TRIGGER broken');
    await openOn(DateTime(2027, 2, 10));
    expect(store.records, hasLength(4));
    expect(store.balanceOf(bank), 200000);
  });

  test('waits when the currency of the app changes', () async {
    await today(() async {
      final usd = await dollars(store);
      await store.saveRecurring(transfer(10, to: usd, asks: true));
      await store.setCurrency('EUR');
      final e = store.pending.single;
      expect(e.toAmount, 10000);
      await store.catchUp();
      expect(store.asksFirst(store.recurring.single), isTrue);
    });
  });
}
