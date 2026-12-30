import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show Value, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/backup.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/interest.dart';
import 'package:magpence/domain/recurring.dart';

import '../support/app.dart';

/// Interest on accounts, as time goes by.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late AppStore store;
  late String bank;

  Future<T> on<T>(DateTime day, Future<T> Function() work) =>
      withClock(Clock.fixed(day), work);

  /// Closes the app and opens it on [day].
  Future<void> openOn(DateTime day) async {
    store = AppStore(db);
    await on(day, store.load);
  }

  Interest seven({
    int tax = 10000,
    int months = 1,
    int? day,
    bool lowest = false,
  }) => Interest(
    rate: 7000,
    tax: tax,
    months: months,
    day: day,
    lowest: lowest,
    since: testNow,
  );

  List<(String, int)> waiting() => [
    for (final e in store.waiting)
      (e.when.toIso8601String().substring(0, 10), e.amount),
  ];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    store = await on(testNow, () => newStore(db));
    await on(testNow, () async {
      await store.setCurrency('LKR');
      await store.saveAccount(
        name: 'Savings',
        icon: 'bank',
        openingBalance: 80000000,
      );
      bank = store.accounts.last.id;
      await store.saveEntry(
        record(
          15000,
          id: 'deposit',
          type: EntryType.income,
          account: bank,
          when: DateTime(2026, 12, 15, 10),
        ),
      );
    });
  });

  Future<void> turnOn([Interest? i]) =>
      on(testNow, () => store.saveInterest(bank, i ?? seven()));

  test('waits once its day is over, with everything it needs', () async {
    await turnOn();
    expect(store.waiting, isEmpty);
    await openOn(DateTime(2026, 12, 31, 23, 59));
    expect(store.waiting, isEmpty);
    await openOn(DateTime(2027, 1, 1, 0, 1));
    final e = store.pending.single;
    expect((e.type, e.amount), (EntryType.income, 472070));
    expect((e.accountId, e.categoryId), (bank, 'income-interest'));
    expect(e.when, DateTime(2026, 12, 31, 23, 59));
    expect((e.source, e.pending, e.note), ('interest', true, ''));
    expect(store.balanceOf(bank), 95000000);
    // The yearly check sees it.
    await on(DateTime(2027), () async {
      expect(store.yearToCheck, 2026);
      expect(store.isToCome(e), isFalse);
    });
  });

  test('uses another category when Interest is not there', () async {
    await store.setCategoryArchived('income-interest', true);
    await turnOn();
    await openOn(DateTime(2027));
    expect(store.pending.single.categoryId, 'income-other');
    expect(store.pending.single.note, 'Interest');
  });

  test('asks once, also after skip, undo, deleting and restarting', () async {
    await turnOn();
    await openOn(DateTime(2027));
    final id = store.pending.single.id;
    final later = DateTime(2027, 1, 5);
    await on(later, () => store.approve(id));
    await openOn(later);
    expect(store.waiting, isEmpty);
    await on(later, () => store.unapprove(id));
    expect(store.pending.single.amount, 472070);
    await on(later, () => store.moveToTrash(id));
    await openOn(later);
    expect(store.waiting, isEmpty);
    await on(later, () => store.restore(id));
    expect(store.pending, hasLength(1));
    await on(later, () => store.deleteForever(id));
    await openOn(later);
    expect(store.waiting, isEmpty);
    await on(later, () async {
      await Future.wait([store.catchUp(), store.catchUp()]);
    });
    expect(store.waiting, isEmpty);
  });

  test('two at the same moment add it once', () async {
    await turnOn();
    await on(DateTime(2027), () async {
      await Future.wait([store.catchUp(), store.catchUp(), store.catchUp()]);
    });
    expect(store.pending, hasLength(1));
  });

  test('gives one for each period that was missed', () async {
    await turnOn(seven(tax: 0));
    await openOn(DateTime(2027, 4, 10));
    expect(waiting(), [
      ('2026-12-31', 524520),
      ('2027-01-31', 564790),
      ('2027-02-28', 510140),
      ('2027-03-31', 564790),
    ]);
    // What was approved earns interest too.
    await on(
      DateTime(2027, 4, 10),
      () => store.approve(store.pending.first.id),
    );
    expect(waiting().first, ('2027-01-31', 567910));
  });

  test('counts recurring records that come at the same time', () async {
    await on(
      testNow,
      () => store.saveRecurring(
        bill(
          5000,
          account: bank,
          type: EntryType.income,
          start: DateTime(2026, 12, 30),
          repeat: Repeat.year,
        ),
      ),
    );
    await turnOn(seven(tax: 0));
    await openOn(DateTime(2027));
    // Two more days of 5,000.
    expect(store.pending.single.amount, 526440);
  });

  test('counts late records and transfers while it waits', () async {
    await turnOn(seven(tax: 0));
    await openOn(DateTime(2027));
    await on(DateTime(2027), () async {
      await store.saveEntry(
        record(
          1000,
          id: 'late',
          account: bank,
          to: cash,
          type: EntryType.transfer,
          when: DateTime(2026, 12, 22, 9),
        ),
      );
      // Ten days without 1,000.
      expect(store.pending.single.amount, 522600);
      // One of today says nothing about December.
      await store.saveEntry(
        record(5, account: bank, when: DateTime(2027, 1, 1, 9)),
      );
      expect(store.pending.single.amount, 522600);
      await store.moveToTrash('late');
      expect(store.pending.single.amount, 524520);
    });
    await openOn(DateTime(2027));
    expect(store.pending.single.amount, 524520);
  });

  test('comes back when it had come to nothing', () async {
    await turnOn(seven(tax: 0));
    await openOn(DateTime(2027));
    await on(DateTime(2027), () async {
      await store.saveEntry(
        record(80000, id: 'x', account: bank, when: DateTime(2026, 1, 1)),
      );
      await store.moveToTrash('deposit');
      expect(store.waiting, isEmpty);
      expect(
        store.recordOnDate('interest-$bank-2026-12-01', DateTime(2026, 12, 31)),
        isNull,
      );
      expect(store.accountInUse(bank), isTrue);
      // A backup from right now opens.
      final backup = await store.makeBackup();
      store.readBackup(backup.toText());
      await store.restore('deposit');
      expect(store.pending.single.amount, 48900);
    });
  });

  test('adds nothing for an empty account, or one that owes', () async {
    for (final opening in [0, -5000000]) {
      await on(testNow, () async {
        await store.saveAccount(
          name: 'Empty $opening',
          icon: 'bank',
          openingBalance: opening,
        );
        await store.saveInterest(store.accounts.last.id, seven());
      });
    }
    await openOn(DateTime(2027));
    expect(store.waiting, isEmpty);
    final done = store.interestOf(store.accounts.last.id)!.doneUntil;
    expect(done, DateTime(2026, 12, 31));
  });

  test('follows other choices, and keeps its amount when off', () async {
    await turnOn();
    await openOn(DateTime(2027));
    await on(DateTime(2027), () async {
      await store.saveInterest(bank, seven(lowest: true));
      expect(store.pending.single.amount, 475620 - 47560);
      await store.saveInterest(bank, null);
      expect(store.interestOf(bank), isNull);
      expect(store.savedInterest(bank)!.lowest, isTrue);
      await store.moveToTrash('deposit');
      await store.saveEntry(
        record(500, account: bank, when: DateTime(2026, 12, 2)),
      );
      expect(store.pending.single.amount, 428060);
    });
    await openOn(DateTime(2027, 5));
    expect(store.waiting, hasLength(1));
    // On again: only the period that goes on counts.
    await on(DateTime(2027, 5, 9), () => store.saveInterest(bank, seven()));
    expect(store.waiting, hasLength(1));
    await openOn(DateTime(2027, 6));
    expect(waiting().last.$1, '2027-05-31');
    expect(store.waiting, hasLength(2));
  });

  test('another day of the month neither repeats nor loses a day', () async {
    await turnOn(seven(tax: 0));
    await openOn(DateTime(2027, 1, 20));
    await on(DateTime(2027, 1, 20), () async {
      await store.saveInterest(bank, seven(tax: 0, day: 10));
    });
    expect(
      [for (final e in store.waiting) e.id],
      [
        'interest-$bank-2026-12-01-2026-12-31',
        'interest-$bank-2027-01-01-2027-01-10',
      ],
    );
    await openOn(DateTime(2027, 2, 11));
    expect(store.waiting.last.id, 'interest-$bank-2027-01-11-2027-02-10');
  });

  test('stops with an archived account, and never leaves it', () async {
    await turnOn();
    await openOn(DateTime(2027));
    await on(DateTime(2027, 1, 5), () async {
      expect(store.repeatsIn(bank), (0, 0));
      await store.archiveAccount(bank, moveTo: cash);
    });
    expect(store.pending, isEmpty);
    expect(store.waiting.single.accountId, bank);
    expect(store.interestOf(bank), isNull);
    await expectLater(store.saveInterest(bank, seven()), throwsStateError);
    await expectLater(store.approve(store.waiting.single.id), throwsStateError);
    await openOn(DateTime(2027, 3, 20));
    expect(store.waiting, hasLength(1));
    await on(DateTime(2027, 3, 20), () => store.useAgain([bank]));
    expect(store.pending, hasLength(1));
    await openOn(DateTime(2027, 4));
    expect(store.pending.last.id, 'interest-$bank-2027-03-20-2027-03-31');
    // Another choice doesn't fill in that time either.
    await on(
      DateTime(2027, 4),
      () => store.saveInterest(bank, seven(months: 12)),
    );
    expect(store.pending, hasLength(2));
    await on(DateTime(2027, 4), () async {
      expect(store.earnedSoFar(bank), 0);
    });
  });

  test('stays in a separate account and its currency', () async {
    late String usd;
    await on(testNow, () async {
      usd = await dollars(store);
      await store.saveInterest(usd, seven(tax: 0));
    });
    await openOn(DateTime(2027));
    final e = store.pending.single;
    // 1,605 for 31 days.
    expect((e.accountId, e.amount), (usd, 9540));
    final before = store.entries.length;
    await on(DateTime(2027), () => store.approve(e.id));
    expect(store.balanceOf(usd), 1614540);
    expect(store.entries, hasLength(before));
  });

  test('says how much it is so far', () async {
    await turnOn();
    await on(testNow, () async {
      // 14 days of 80,000 and 13 of 95,000, less tax.
      expect(store.earnedSoFar(bank), 406480);
      expect(store.earnedSoFar(cash), 0);
      final (date, work) = store.nextInterestOf(bank, store.interestOf(bank)!);
      expect((date, work.net), (DateTime(2026, 12, 31), 472070));
    });
    await openOn(DateTime(2027));
    await on(DateTime(2027), () async {
      expect(store.earnedSoFar(bank), 0);
    });
    await on(DateTime(2027, 1, 2), () async {
      expect(store.earnedSoFar(bank), 16400);
    });
  });

  test('a clock far ahead adds a limited number', () async {
    await turnOn();
    await openOn(DateTime(2099, 5, 5));
    expect(store.waiting, hasLength(mostMissedPeriods));
    // Set right again, it goes on.
    await openOn(DateTime(2026, 12, 30));
    await openOn(DateTime(2027));
    expect(waiting().first, ('2026-12-31', 472070));
  });

  group('After a clock that was ahead', () {
    List<String> asked() => [
      for (final e in store.waiting) e.id.substring('interest-$bank-'.length),
    ];
    DateTime? done() => store.savedInterest(bank)!.doneUntil;
    const december = '2026-12-01-2026-12-31';
    final back = DateTime(2026, 12, 30, 9);

    for (final (ahead, months) in [
      (DateTime(2027, 1, 5), 1),
      (DateTime(2027, 3, 5), 1),
      (DateTime(2099, 5, 5), 1),
      (DateTime(2099, 5, 5), 3),
      (DateTime(2099, 5, 5), 12),
    ]) {
      test('$ahead, every $months, it starts over', () async {
        await turnOn(seven(months: months));
        await openOn(ahead);
        expect(asked(), isNotEmpty);
        await openOn(back);
        expect(asked(), isEmpty);
        final ended = switch (months) {
          1 => DateTime(2026, 11, 30),
          3 => DateTime(2026, 9, 30),
          _ => DateTime(2025, 12, 31),
        };
        expect(done(), ended);
        await openOn(DateTime(2027));
        await openOn(DateTime(2027));
        expect(asked(), hasLength(1));
        expect(asked().single, endsWith('2026-12-31'));
      });
    }

    for (final ahead in [DateTime(2027, 3, 5), DateTime(2099, 5, 5)]) {
      test('$ahead, another day loses and repeats nothing', () async {
        await turnOn();
        await openOn(ahead);
        await on(ahead, () => store.saveInterest(bank, seven(day: 10)));
        await openOn(back);
        expect(asked(), ['2026-12-01-2026-12-10']);
        await openOn(DateTime(2027, 1, 11));
        expect(asked(), ['2026-12-01-2026-12-10', '2026-12-11-2027-01-10']);
      });
    }

    test('what was approved or skipped is not asked again', () async {
      await turnOn();
      await openOn(DateTime(2027, 4, 5));
      final [dec, jan, feb, mar] = asked();
      final ahead = DateTime(2027, 4, 5);
      await on(ahead, () => store.approve('interest-$bank-$jan'));
      await on(ahead, () => store.moveToTrash('interest-$bank-$feb'));
      await openOn(back);
      expect(asked(), isEmpty);
      expect(done(), DateTime(2026, 11, 30));
      await openOn(DateTime(2027));
      expect(asked(), [dec]);
      await openOn(DateTime(2027, 3, 1));
      expect(asked(), [dec]);
      await on(DateTime(2027, 3, 1), () async {
        expect(store.lastInterest(bank)!.id, endsWith(feb));
        expect(
          [
            for (final (_, p) in store.interestToCome(
              bank,
              DateTime(2027, 4, 1),
            ))
              p.to,
          ],
          [DateTime(2027, 3, 31)],
        );
      });
      await openOn(ahead);
      expect(asked(), [dec, mar]);
    });

    test('nor are its days with another choice', () async {
      await turnOn();
      final ahead = DateTime(2027, 3, 5);
      await openOn(ahead);
      final jan = store.waiting[1].id;
      await on(ahead, () => store.approve(jan));
      await openOn(back);
      await on(back, () => store.saveInterest(bank, seven(day: 10)));
      expect(asked(), ['2026-12-01-2026-12-10']);
      await openOn(DateTime(2027, 1, 11));
      expect(asked().last, '2026-12-11-2026-12-31');
      await on(DateTime(2027, 1, 20), () async {
        expect(store.earnedSoFar(bank), 0);
      });
      await openOn(DateTime(2027, 2, 11));
      expect(asked().last, '2027-02-01-2027-02-10');
      expect(asked(), hasLength(3));
    });

    test('it goes away while interest is off, and comes later', () async {
      await turnOn();
      final ahead = DateTime(2027, 3, 5);
      await openOn(ahead);
      await on(ahead, () => store.saveInterest(bank, null));
      await openOn(back);
      expect(asked(), isEmpty);
      await on(back, () => store.saveInterest(bank, seven()));
      await openOn(DateTime(2027));
      expect(asked(), [december]);
    });

    test('an undo of one that was ahead neither stays nor doubles', () async {
      await turnOn();
      final ahead = DateTime(2027, 2, 5);
      await openOn(ahead);
      final jan = store.waiting.last.id;
      await on(ahead, () => store.approve(jan));
      await openOn(back);
      await on(back, () => store.unapprove(jan));
      await openOn(back);
      expect(asked(), isEmpty);
      await openOn(DateTime(2027, 2));
      expect(asked(), [december, '2027-01-01-2027-01-31']);
    });

    test('one that was far behind asks about nothing old', () async {
      await turnOn();
      await openOn(DateTime(2027, 2, 5));
      final [dec, jan] = asked();
      await on(
        DateTime(2027, 2, 5),
        () => store.deleteForever('interest-$bank-$dec'),
      );
      await openOn(DateTime(1970, 1, 1, 0, 5));
      await openOn(DateTime(2027, 2, 5));
      expect(asked(), [jan]);
    });

    test('a few hours change nothing', () async {
      await turnOn();
      await openOn(DateTime(2027, 1, 1, 0, 5));
      final e = store.waiting.single;
      Future<void> same() async {
        expect(asked(), [december]);
        expect(store.waiting.single.amount, e.amount);
        expect(done(), DateTime(2026, 12, 31));
      }

      // Midnight again, then the longest flight to the west there is.
      for (final time in [
        DateTime(2026, 12, 31, 23, 55),
        DateTime(2027, 1, 1, 0, 6),
        DateTime(2026, 12, 30, 22, 30),
        DateTime(2026, 12, 31, 12),
        DateTime(2027, 1, 1, 0, 1),
        DateTime(2027, 1, 2),
      ]) {
        await openOn(time);
        await same();
      }
      // The same with a setting that is saved in between.
      await on(
        DateTime(2027, 1, 2, 1),
        () => store.saveInterest(bank, seven()),
      );
      await on(DateTime(2027, 1, 1, 5), store.catchUp);
      await same();
    });
  });

  group('An error', () {
    test('in one account leaves only that one out, until it is gone', () async {
      await on(testNow, () async {
        await store.saveAccount(
          name: 'Other',
          icon: 'bank',
          openingBalance: 50000000,
        );
        await store.saveInterest(store.accounts.last.id, seven());
      });
      await turnOn();
      // A trigger fails the record of one account, after others were made.
      await db.customStatement(
        "CREATE TRIGGER broken BEFORE INSERT ON entries WHEN NEW.id LIKE "
        "'interest-$bank-2027-01%' BEGIN SELECT RAISE(ABORT, 'no'); END",
      );
      final february = DateTime(2027, 2, 2);
      await openOn(february);
      expect(store.waiting.any((e) => e.accountId == bank), isFalse);
      expect(store.waiting, hasLength(2));
      expect(store.interestOf(bank)!.doneUntil, isNull);
      await on(february, () async {
        await store.saveEntry(record(5, id: 'x'));
        await store.approve(store.pending.first.id);
        await store.saveInterest(bank, seven(tax: 0));
      });
      expect(store.records.any((e) => e.id == 'x'), isTrue);
      await db.customStatement('DROP TRIGGER broken');
      await openOn(february);
      expect(store.waiting.where((e) => e.accountId == bank), hasLength(2));
    });

    test('while it is worked out again keeps the amount', () async {
      await turnOn();
      await openOn(DateTime(2027));
      await db.customStatement(
        "CREATE TRIGGER broken BEFORE UPDATE ON entries WHEN NEW.id LIKE "
        "'interest-%' AND NEW.amount != OLD.amount "
        "BEGIN SELECT RAISE(ABORT, 'no'); END",
      );
      await on(DateTime(2027), () async {
        await store.moveToTrash('deposit');
        expect(store.waiting.single.amount, 472070);
        await db.customStatement('DROP TRIGGER broken');
        await store.saveEntry(record(1, id: 'x'));
        expect(store.waiting.single.amount, lessThan(472070));
      });
    });

    test('does not come from a backup without income categories', () async {
      await turnOn();
      final f = jsonDecode(
        (await store.makeBackup()).toText(),
      ) as Map<String, dynamic>;
      final tables = f['tables'] as Map;
      (tables['categories'] as List).removeWhere(
        (c) => (c as Map)['type'] == 'income',
      );
      (tables['entries'] as List).clear();
      store = await on(testNow, newStore);
      await on(DateTime(2027), () async {
        await store.restoreBackup(
          store.readBackup(jsonEncode(f)),
          fromFile: true,
        );
      });
      final e = store.waiting.single;
      expect(store.category(e.categoryId)!.name, 'Interest');
      await on(DateTime(2027), () => store.approve(e.id));
      expect(store.waiting, isEmpty);
    });
  });

  group('A backup', () {
    Future<Map<String, dynamic>> file() async =>
        jsonDecode((await store.makeBackup()).toText()) as Map<String, dynamic>;
    Map<String, dynamic> bankIn(Map<String, dynamic> f) =>
        (((f['tables'] as Map)['accounts'] as List).last as Map)
            .cast<String, dynamic>();

    test('brings interest along', () async {
      await turnOn(seven(months: 3, day: 5, lowest: true));
      final text = (await store.makeBackup()).toText();
      final other = await on(testNow, newStore);
      await on(
        testNow,
        () => other.restoreBackup(other.readBackup(text), fromFile: true),
      );
      final i = other.interestOf(bank)!;
      expect((i.rate, i.tax, i.months), (7000, 10000, 3));
      expect((i.day, i.lowest), (5, true));
      expect((await other.makeBackup()).schema, 7);
    });

    test('from before has none', () async {
      final f = await file();
      f['schema'] = 5;
      for (final a in (f['tables'] as Map)['accounts'] as List) {
        (a as Map).removeWhere((k, _) => '$k'.contains('interest'));
      }
      await on(
        testNow,
        () => store.restoreBackup(
          store.readBackup(jsonEncode(f)),
          fromFile: true,
        ),
      );
      expect(store.interestOf(bank), isNull);
      expect(store.balanceOf(bank), 95000000);
    });

    test('with odd values is told apart', () async {
      await turnOn();
      for (final (key, value) in <(String, Object?)>[
        ('interest_rate', 0),
        ('interest_rate', -7000),
        ('interest_rate', 9007199254740991),
        ('interest_rate', 1e300),
        ('interest_rate', 'NaN'),
        ('interest_tax', 100000),
        ('interest_tax', -1),
        ('interest_months', 0),
        ('interest_day', 31),
        ('interest_month', 13),
        ('interest_since', 'soon'),
        ('interest_until', '2026'),
      ]) {
        final f = await file();
        bankIn(f)[key] = value;
        expect(
          () => store.readBackup(jsonEncode(f)),
          throwsA(isA<FileProblem>()),
          reason: '$key $value',
        );
      }
    });

    test('with dates far away neither fails nor takes long', () async {
      await turnOn();
      for (final (since, until) in [
        ('0001-01-01', '0001-01-01'),
        ('9999-12-31', '9999-12-31'),
        ('9999-12-31', null),
        ('2026-99-99', '2026-99-99'),
        (null, null),
      ]) {
        final f = await file();
        bankIn(f)
          ..['interest_since'] = since
          ..['interest_until'] = until;
        final other = await on(testNow, newStore);
        await on(testNow, () async {
          await other.restoreBackup(
            other.readBackup(jsonEncode(f)),
            fromFile: true,
          );
          other.earnedSoFar(bank);
          expect(other.waiting.length, lessThanOrEqualTo(mostMissedPeriods));
        });
      }
    });
  });

  test('what makes no sense in the database earns nothing', () async {
    await turnOn();
    for (final odd in const [
      AccountsCompanion(interestMonths: Value(5)),
      AccountsCompanion(interestMonths: Value(1), interestRate: Value(-1)),
      AccountsCompanion(interestRate: Value(7000), interestDay: Value(99)),
    ]) {
      await db.update(db.accounts).write(odd);
      await openOn(DateTime(2027));
      expect(store.interestOf(bank), isNull);
      expect(store.waiting, isEmpty);
    }
  });
}
