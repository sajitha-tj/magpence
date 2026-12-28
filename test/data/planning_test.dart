import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';

import '../support/app.dart';

/// Budgets and recurring records, as time goes by.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late AppStore store;

  Future<T> on<T>(DateTime day, Future<T> Function() work) =>
      withClock(Clock.fixed(day), work);
  Future<T> today<T>(Future<T> Function() work) => on(testNow, work);

  /// Closes the app and opens it on [day].
  Future<void> openOn(DateTime day) async {
    store = AppStore(db);
    await on(day, store.load);
  }

  List<String> added() => [
    for (final e in store.entries) '${e.when.day}/${e.when.month}',
  ];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await openOn(testNow);
  });

  group('recurring records', () {
    test('keep everything they were saved with', () async {
      final tag = await store.addTag('home');
      await today(
        () => store.saveRecurring(
          bill(
            650.5,
            id: 'r',
            note: 'Rent',
            category: transport,
            tags: [tag],
            start: DateTime(2027, 1, 31),
            repeat: Repeat.year,
            every: 2,
            end: DateTime(2030),
            asks: true,
          ),
        ),
      );
      await openOn(testNow);
      final r = store.recurring.single;
      expect(r.type, EntryType.expense);
      expect(r.amount, 650500);
      expect(r.accountId, cash);
      expect(r.categoryId, transport);
      expect(r.note, 'Rent');
      expect(r.tagIds, [tag]);
      expect(r.start, DateTime(2027, 1, 31));
      expect(r.repeat, Repeat.year);
      expect(r.every, 2);
      expect(r.end, DateTime(2030));
      expect(r.asks, isTrue);
      expect(r.paused, isFalse);
      expect(store.entries, isEmpty);
      expect(store.pending, isEmpty);
    });

    test('add a record on their date, with all the details', () async {
      final tag = await store.addTag('home');
      await today(
        () => store.saveRecurring(
          bill(90, type: EntryType.income, note: 'Pay', tags: [tag]),
        ),
      );
      final e = store.entries.single;
      expect(e.type, EntryType.income);
      expect(e.amount, 90000);
      expect(e.categoryId, salary);
      expect(e.note, 'Pay');
      expect(e.tagIds, [tag]);
      expect(e.when, DateTime(2026, 12, 28));
      expect(e.source, 'recurring');
      expect(store.balanceOf(cash), 90000);
    });

    test('fill in the dates missed while the app was closed, once', () async {
      await today(() => store.saveRecurring(bill(1, repeat: Repeat.week)));
      await openOn(DateTime(2027, 1, 17, 23, 59));
      expect(added(), ['11/1', '4/1', '28/12']);
      await openOn(DateTime(2027, 1, 18, 0, 1));
      await on(DateTime(2027, 1, 18, 9), store.catchUp);
      expect(added(), ['18/1', '11/1', '4/1', '28/12']);
    });

    test('from the past add every date so far', () async {
      await today(
        () => store.saveRecurring(bill(1, start: DateTime(2026, 9, 30))),
      );
      expect(added(), ['30/11', '30/10', '30/9']);
    });

    test('stop after the last date', () async {
      await today(
        () => store.saveRecurring(
          bill(1, repeat: Repeat.day, end: DateTime(2026, 12, 30)),
        ),
      );
      await openOn(DateTime(2027, 2));
      expect(added(), ['30/12', '29/12', '28/12']);
    });

    test('do not bring back a record that was deleted', () async {
      await today(() => store.saveRecurring(bill(1, id: 'r')));
      final first = store.entries.single;
      await today(() => store.moveToTrash(first.id));
      await today(() => store.saveRecurring(store.recurring.single));
      await openOn(testNow);
      expect(store.entries, isEmpty);
      await today(() => store.deleteForever(first.id));
      await openOn(testNow);
      expect(store.entries, isEmpty);
    });

    test('leave past records alone when edited', () async {
      await today(() => store.saveRecurring(bill(1, id: 'r', note: 'Old')));
      await today(
        () => store.saveRecurring(
          Recurring(
            id: 'r',
            type: EntryType.expense,
            amount: 5000,
            accountId: cash,
            categoryId: transport,
            note: 'New',
            start: DateTime(2026, 12, 28),
            addedUntil: store.recurring.single.addedUntil,
          ),
        ),
      );
      expect(store.entries.single.note, 'Old');
      expect(store.entries.single.amount, 1000);
      await openOn(DateTime(2027, 1, 28));
      expect(store.entries.map((e) => e.note), ['New', 'Old']);
      expect(store.entries.first.amount, 5000);
    });

    test('start today when their date is moved to today', () async {
      await today(
        () => store.saveRecurring(bill(1, id: 'r', start: DateTime(2027, 3))),
      );
      expect(store.entries, isEmpty);
      final until = store.recurring.single.addedUntil;
      await today(
        () => store.saveRecurring(bill(1, id: 'r').copyWith(addedUntil: until)),
      );
      expect(added(), ['28/12']);
      // Moving it to an earlier day does not fill in the past.
      await today(
        () => store.saveRecurring(
          bill(
            1,
            id: 'r',
            start: DateTime(2026, 1, 5),
          ).copyWith(addedUntil: until),
        ),
      );
      expect(added(), ['28/12']);
    });

    test('do not write over a record that was changed or deleted', () async {
      await today(() => store.saveRecurring(bill(1, id: 'r')));
      final id = store.entries.single.id;
      await today(() => store.saveEntry(record(7, id: id, note: 'Mine')));
      Future<void> repeatEvery(Repeat repeat) => today(
        () => store.saveRecurring(
          bill(
            1,
            id: 'r',
            repeat: repeat,
          ).copyWith(addedUntil: store.recurring.single.addedUntil),
        ),
      );
      await repeatEvery(Repeat.week);
      expect(store.entries.single.note, 'Mine');
      expect(store.entries.single.amount, 7000);
      await today(() => store.moveToTrash(id));
      await repeatEvery(Repeat.day);
      expect(store.entries, isEmpty);
      expect(store.trash, hasLength(1));
    });

    test('add nothing for the time they were paused', () async {
      await today(
        () => store.saveRecurring(bill(1, id: 'r', repeat: Repeat.day)),
      );
      await today(() => store.setRecurringPaused('r', true));
      expect(store.recurring.single.paused, isTrue);
      await openOn(DateTime(2027, 1, 5));
      expect(added(), ['28/12']);
      await on(
        DateTime(2027, 1, 5),
        () => store.setRecurringPaused('r', false),
      );
      expect(added(), ['5/1', '28/12']);
      await openOn(DateTime(2027, 1, 6));
      expect(added(), ['6/1', '5/1', '28/12']);
    });

    test('paused and resumed on one day add nothing twice', () async {
      await today(() => store.saveRecurring(bill(1, id: 'r')));
      await today(() => store.setRecurringPaused('r', true));
      await today(() => store.setRecurringPaused('r', false));
      expect(added(), ['28/12']);
    });

    test('leave their records when removed', () async {
      await today(() => store.saveRecurring(bill(1, id: 'r')));
      final r = store.recurring.single;
      await store.removeRecurring('r');
      expect(store.recurring, isEmpty);
      expect(store.entries, hasLength(1));
      // As Undo does.
      await today(() => store.saveRecurring(r));
      expect(store.recurring, hasLength(1));
      expect(store.entries, hasLength(1));
    });

    test('are listed by name', () async {
      for (final note in ['rent', '', 'Gym']) {
        await store.saveRecurring(bill(1, note: note, start: DateTime(2050)));
      }
      expect(store.recurring.map(store.nameOf), ['Food', 'Gym', 'rent']);
    });
  });

  group('records that wait', () {
    setUp(() => today(() => store.saveRecurring(bill(10, asks: true))));

    test('count only once they are approved', () async {
      final e = store.pending.single;
      expect(store.entries, isEmpty);
      expect(store.balanceOf(cash), 0);
      await store.approve(e.id);
      expect(store.pending, isEmpty);
      expect(store.entries.single.id, e.id);
      expect(store.balanceOf(cash), -10000);
      await store.unapprove(e.id);
      expect(store.pending, hasLength(1));
      expect(store.entries, isEmpty);
    });

    test('still wait after a trip to the trash', () async {
      final id = store.pending.single.id;
      await today(() => store.moveToTrash(id));
      expect(store.pending, isEmpty);
      expect(store.trash, hasLength(1));
      await store.restore(id);
      expect(store.pending, hasLength(1));
      expect(store.entries, isEmpty);
    });

    test('hold on to their account and category', () async {
      await store.removeRecurring(store.recurring.single.id);
      expect(store.accountInUse(cash), isTrue);
      expect(store.categoryUses(food), 1);
      await store.removeCategory(food, moveTo: transport);
      expect(store.pending.single.categoryId, transport);
    });
  });

  group('budgets', () {
    test('keep everything they were saved with', () async {
      final b = budgetOf(
        500.25,
        categories: {food: 20000, other: null},
        setAside: true,
      );
      await store.saveBudget(b);
      await openOn(testNow);
      final saved = store.budget('2026-12')!;
      expect(saved.limit, 500250);
      expect(saved.categories, {food: 20000, other: null});
      expect(saved.setAside, isTrue);
      expect(store.templates, isEmpty);
      expect(store.budget('2026-11'), isNull);

      await store.saveBudget(budgetOf(7, categories: {transport: null}));
      expect(store.budget('2026-12')!.categories, {transport: null});
      await store.removeBudget('2026-12');
      expect(store.budget('2026-12'), isNull);
    });

    test('see records, waiting ones and bills to come', () async {
      await today(() async {
        await store.saveBudget(budgetOf(1000, setAside: true));
        await store.saveEntry(record(100));
        await store.saveRecurring(bill(10, repeat: Repeat.day));
        await store.saveRecurring(bill(5, asks: true));
        final s = store.budgetStatus(testNow)!;
        expect(s.spent, 110000);
        expect(s.bills, 35000);
      });
    });

    test('a template carries into each new month once', () async {
      await today(
        () => store.saveBudget(
          budgetOf(
            300,
            id: 't',
            name: 'Usual',
            categories: {food: 5000},
            setAside: true,
            automatic: true,
          ),
        ),
      );
      expect(store.budget('2026-12')!.limit, 300000);
      await openOn(DateTime(2027, 1, 1, 0, 1));
      final january = store.budget('2027-01')!;
      expect(january.limit, 300000);
      expect(january.categories, {food: 5000});
      expect(january.setAside, isTrue);
      expect(january.isTemplate, isFalse);

      // A budget that was removed stays away, and one that was changed stays.
      await store.removeBudget('2027-01');
      await openOn(DateTime(2027, 1, 9));
      expect(store.budget('2027-01'), isNull);
      await store.saveBudget(budgetOf(9, id: '2027-02'));
      await openOn(DateTime(2027, 2, 1));
      expect(store.budget('2027-02')!.limit, 9000);
    });

    test('only one template is automatic', () async {
      await today(() async {
        await store.saveBudget(
          budgetOf(1, id: 'a', name: 'A', automatic: true),
        );
        await store.saveBudget(
          budgetOf(2, id: 'b', name: 'B', automatic: true),
        );
      });
      expect(store.templates.map((t) => t.automatic), [false, true]);
      await openOn(DateTime(2027, 1, 1));
      expect(store.budget('2027-01')!.limit, 2000);
    });

    test('without an automatic template a new month has no budget', () async {
      await today(() => store.saveBudget(budgetOf(1)));
      await today(() => store.saveBudget(budgetOf(1, id: 't', name: 'T')));
      await openOn(DateTime(2027, 1, 1));
      expect(store.budget('2027-01'), isNull);
    });
  });

  test('a removed category hands over its budgets and bills', () async {
    await today(() async {
      await store.saveBudget(budgetOf(100, categories: {food: 7000}));
      await store.saveBudget(
        budgetOf(1, id: 't', name: 'T', categories: {food: 1, other: 2}),
      );
      await store.saveRecurring(bill(1));
      await store.removeCategory(food, moveTo: other);
    });
    expect(store.budget('2026-12')!.categories, {other: 7000});
    expect(store.templates.single.categories, {other: 2});
    expect(store.recurring.single.categoryId, other);
    expect(store.entries.single.categoryId, other);
  });

  test('recurring records hold on to their account and category', () async {
    await today(() => store.saveRecurring(bill(1, start: DateTime(2050))));
    expect(store.accountInUse(cash), isTrue);
    expect(store.categoryRepeats(food), 1);
    expect(store.categoryRepeats(other), 0);
    expect(store.categoryUses(food), 0);
  });

  test('every change dates the rows, so a later sync can find them', () async {
    var day = 0;
    Future<void> dated(
      String table,
      String id,
      Future<void> Function() change,
    ) async {
      final now = testNow.add(Duration(minutes: ++day));
      await on(now, change);
      final row = await db
          .customSelect("SELECT updated_at FROM $table WHERE id = '$id'")
          .getSingle();
      expect(
        row.read<DateTime>('updated_at'),
        now,
        reason: 'change $day, to $table',
      );
    }

    final tag = await store.addTag('home');
    final r = bill(1, id: 'r', tags: [tag], asks: true);
    await dated('recurring_items', 'r', () => store.saveRecurring(r));
    await dated('entries', 'r-2026-12-28', () => store.approve('r-2026-12-28'));
    await dated(
      'entries',
      'r-2026-12-28',
      () => store.unapprove('r-2026-12-28'),
    );
    await dated(
      'recurring_items',
      'r',
      () => store.setRecurringPaused('r', true),
    );
    await dated('recurring_items', 'r', () => store.removeTag(tag));
    expect(store.recurring.single.tagIds, isEmpty);
    final t = budgetOf(1, id: 't', name: 'T', automatic: true);
    await dated('budgets', 't', () => store.saveBudget(t));
    await dated('budgets', '2026-12', () => store.saveBudget(budgetOf(2)));
    // The other template stops being automatic.
    await dated(
      'budgets',
      't',
      () => store.saveBudget(budgetOf(1, id: 'u', name: 'U', automatic: true)),
    );
    await dated(
      'budgets',
      '2026-12',
      () => store.removeCategory(food, moveTo: transport),
    );
    expect(store.recurring.single.categoryId, transport);
  });
}
