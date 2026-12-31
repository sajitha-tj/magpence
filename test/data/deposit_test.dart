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

/// Fixed deposits, as time goes by. Fixed holds $50 more on the 15th of each
/// month.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  late AppStore store;
  late String fixed;
  final start = DateTime(2026, 9, 15), end = DateTime(2027, 9, 15);

  Future<T> on<T>(DateTime day, Future<T> Function() work) =>
      withClock(Clock.fixed(day), work);

  /// Closes the app and opens it on [day].
  Future<void> openOn(DateTime day) async {
    store = AppStore(db);
    await on(day, store.load);
  }

  Interest year({int tax = 0, int months = 1, Term? term}) => Interest(
    rate: 5000,
    tax: tax,
    months: months,
    since: start,
    term: term ?? (start: start, end: end),
  );

  Recurring monthly({bool asks = false}) => Recurring(
    id: 'monthly',
    type: EntryType.transfer,
    amount: 50000,
    accountId: cash,
    toAccountId: fixed,
    categoryId: other,
    start: start,
    end: DateTime(2027, 8, 15),
    asks: asks,
    remind: false,
  );

  Future<void> begin({
    String currency = 'USD',
    Interest? interest,
    bool asks = false,
  }) async {
    db = AppDatabase(NativeDatabase.memory());
    await on(start, () async {
      store = await newStore(db);
      await store.setCurrency(currency);
      await store.saveAccount(
        name: 'Fixed',
        icon: 'coins',
        openingBalance: 0,
        separate: true,
      );
      fixed = store.accounts.last.id;
      await store.saveInterest(fixed, interest ?? year());
      await store.saveRecurring(monthly(asks: asks));
    });
  }

  Future<void> approveAll(DateTime day) => on(day, () async {
    // The oldest first, as the later interest is also on the earlier one.
    while (store.pending.isNotEmpty) {
      final all = store.pending.toList()
        ..sort((a, b) => a.when.compareTo(b.when));
      await store.approve(all.first.id);
    }
  });

  ({int total, int interest}) outlook(DateTime day) => withClock(
    Clock.fixed(day),
    () => store.atMaturity(fixed, store.interestOf(fixed)!),
  );

  test('comes to what the bank says, month after month', () async {
    await begin();
    expect(outlook(start), (total: 616530, interest: 16530));
    final interest = <int>[];
    for (var n = 1; n <= 12; n++) {
      final day = DateTime(2026, 9 + n, 15, 9);
      await openOn(day);
      final e = store.pending.single;
      expect(e.isInterest, isTrue);
      expect(e.when, DateTime(2026, 9 + n, 15));
      interest.add(e.amount ~/ 10);
      // The same whether it waits or was approved.
      expect(outlook(day).total, 616530, reason: '$n');
      await approveAll(day);
      expect(outlook(day).total, 616530, reason: '$n');
      if (n == 3) {
        expect(store.balanceOf(fixed), 201260);
        expect(outlook(day).interest, 16530 - 1260);
      }
    }
    expect(interest, [21, 43, 62, 85, 107, 116, 150, 167, 194, 209, 238, 261]);
    expect(store.balanceOf(fixed), 616530);
    await openOn(DateTime(2028));
    expect(store.waiting, isEmpty);
  });

  test('comes to the same when nobody opened the app for a year', () async {
    await begin(asks: true);
    await openOn(DateTime(2027, 9, 20));
    // Nothing was earned as long as no money arrived.
    expect(store.pending, hasLength(12));
    await on(DateTime(2027, 9, 20), () async {
      expect(store.amountMatured(fixed), 616530);
      expect(store.maturedDeposits.single.id, fixed);
    });
    await approveAll(DateTime(2027, 9, 20));
    expect(store.balanceOf(fixed), 616530);
  });

  test('counts tax, and what else comes and goes', () async {
    await begin(interest: year(tax: 10000));
    final taxed = outlook(start);
    expect(taxed.total, 600000 + taxed.interest);
    expect(taxed.interest, inInclusiveRange(14800, 14950));
    await on(start, () async {
      await store.saveEntry(
        record(20, id: 'fee', account: fixed, when: DateTime(2027, 9, 14, 12)),
      );
      // On the day it matures it is too late.
      await store.saveEntry(record(30, account: fixed, when: end));
      await store.saveRecurring(
        bill(1, id: 'gift', account: fixed, start: DateTime(2027, 9, 10)),
      );
    });
    expect(
      outlook(start).total,
      inInclusiveRange(taxed.total - 21020, taxed.total - 21000),
    );
  });

  test('works in a currency without decimals', () async {
    await begin(currency: 'JPY');
    final all = outlook(start);
    expect(all.total % 1000, 0);
    await openOn(DateTime(2027, 9, 15));
    await on(DateTime(2027, 9, 15), () async {
      expect(store.amountMatured(fixed), all.total);
    });
  });

  test('adds it once at the end when that is chosen', () async {
    await begin(interest: year(months: 0));
    await openOn(DateTime(2027, 9, 14));
    expect(store.waiting, isEmpty);
    final expected = outlook(DateTime(2027, 9, 14));
    await openOn(end);
    final e = store.pending.single;
    expect(e.when, end);
    expect(expected.total, 600000 + e.amount);
    // 50 for each of the days since it arrived, without interest on interest.
    expect(e.amount, 16290);
    final (:from, :to) = withClock(
      Clock.fixed(end),
      () => store.periodOfInterest(e)!,
    );
    expect((from, to), (start, DateTime(2027, 9, 14)));
  });

  test('says nothing twice and loses no day when it was savings', () async {
    await begin(interest: Interest(rate: 4000, since: DateTime(2026, 9, 15)));
    await openOn(DateTime(2026, 12, 20));
    expect(store.pending.map((e) => e.when.day), [30, 31, 30]);
    await on(DateTime(2026, 12, 20), () => store.saveInterest(fixed, year()));
    await openOn(DateTime(2027, 1, 15, 8));
    final days = <DateTime>{};
    var count = 0;
    for (final e in store.pending) {
      final p = store.periodOfInterest(e)!;
      for (
        var d = p.from;
        !d.isAfter(p.to);
        d = DateTime(d.year, d.month, d.day + 1)
      ) {
        days.add(d);
        count++;
      }
    }
    expect(days, hasLength(count));
    final first = days.reduce((a, b) => a.isBefore(b) ? a : b);
    expect(
      days.length,
      DateTime.utc(
        2027,
        1,
        15,
      ).difference(DateTime.utc(first.year, first.month, first.day)).inDays,
    );
    expect(store.interestOf(fixed)!.doneUntil, DateTime(2027, 1, 14));
  });

  group('Once it has matured', () {
    final day = DateTime(2027, 9, 15, 9);

    setUp(() async {
      await begin();
      await openOn(day);
    });

    test('it asks, and earns nothing until that is answered', () async {
      await on(day, () async {
        expect(store.hasMatured(fixed), isTrue);
        expect(store.earnedSoFar(fixed), 0);
      });
      final waits = store.waiting.length;
      await openOn(DateTime(2028, 3, 1));
      expect(store.waiting, hasLength(waits));
      await on(DateTime(2028, 3), () async {
        expect(store.maturedDeposits, hasLength(1));
      });
    });

    test('it stays, with undo, and after a restart', () async {
      await on(day, () => store.closeDeposit(fixed));
      await on(day, () async => expect(store.maturedDeposits, isEmpty));
      expect(store.interestOf(fixed), isNull);
      await openOn(day);
      await on(day, () async {
        expect(store.maturedDeposits, isEmpty);
        await store.reopenDeposit(fixed);
        expect(store.maturedDeposits, hasLength(1));
      });
      expect(store.pending.where((e) => e.isInterest), hasLength(12));
    });

    test('its money is moved, with undo', () async {
      await approveAll(day);
      await on(day, () async {
        await store.saveEntry(
          record(
            616.53,
            id: 'out',
            type: EntryType.transfer,
            account: fixed,
            to: cash,
            when: day,
          ),
          closes: fixed,
        );
        expect(store.balanceOf(fixed), 0);
        expect(store.maturedDeposits, isEmpty);
        await store.deleteForever('out', reopens: fixed);
        expect(store.balanceOf(fixed), 616530);
        expect(store.maturedDeposits, hasLength(1));
      });
    });

    test('it starts again, and is asked for as before', () async {
      await approveAll(day);
      await on(day, () async {
        await store.saveInterest(
          fixed,
          year(term: (start: end, end: DateTime(2028, 9, 15))),
        );
        expect(store.maturedDeposits, isEmpty);
      });
      await openOn(DateTime(2027, 11, 20));
      expect([
        for (final e in store.pending) e.when,
      ], unorderedEquals([DateTime(2027, 10, 15), DateTime(2027, 11, 15)]));
    });

    test('an archived one asks nothing, and is not made up for', () async {
      await approveAll(day);
      await on(day, () async {
        await store.archiveAccount(fixed);
        expect(store.maturedDeposits, isEmpty);
        await store.useAgain([fixed]);
        expect(store.maturedDeposits, hasLength(1));
      });
    });
  });

  group('The interest of a deposit that is over', () {
    final next = (start: end, end: DateTime(2028, 9, 15));
    Interest again({int rate = 3000, int tax = 0, int months = 0}) =>
        Interest(rate: rate, tax: tax, months: months, since: end, term: next);

    /// $1,000 for a year at 5%, which comes at the end.
    Future<void> one({int months = 0}) async {
      await begin(interest: year(months: months));
      await on(start, () async {
        await store.removeRecurring('monthly');
        for (final e in store.records.toList()) {
          await store.deleteForever(e.id);
        }
        await store.saveAccount(
          id: fixed,
          name: 'Fixed',
          icon: 'coins',
          openingBalance: 1000000,
          separate: true,
        );
      });
    }

    List<int> amounts() => [
      for (final e in store.waiting)
        if (e.isInterest) e.amount,
    ];

    test('keeps its rate when it starts again at another', () async {
      await one();
      await openOn(end);
      expect(amounts(), [50000]);
      await on(end, () => store.saveInterest(fixed, again(tax: 10000)));
      expect(amounts(), [50000]);
      await openOn(end);
      expect(amounts(), [50000]);
      // A correction of the new one says nothing about the old one.
      await on(end, () => store.saveInterest(fixed, again(rate: 4000)));
      expect(amounts(), [50000]);

      final id = store.pending.single.id;
      await on(end, () async {
        await store.approve(id);
        await store.unapprove(id);
        await store.moveToTrash(id);
        await store.restore(id);
      });
      expect(amounts(), [50000]);

      final text = (await store.makeBackup()).toText();
      final other = await on(end, newStore);
      await on(
        end,
        () => other.restoreBackup(other.readBackup(text), fromFile: true),
      );
      expect(other.pending.single.amount, 50000);

      // And a second time, a year later.
      final later = next.end;
      await openOn(later);
      expect(amounts(), [50000, 40000 + 110]);
      await on(
        later,
        () => store.saveInterest(
          fixed,
          Interest(
            rate: 1000,
            since: later,
            term: (start: later, end: DateTime(2029, 9, 15)),
          ),
        ),
      );
      await openOn(later);
      expect(amounts(), [50000, 40110]);
      // Its days are explained with what held then.
      expect(store.workOfInterest(store.pending.first)!.gross, 50000);
    });

    test('keeps its rate when it becomes savings', () async {
      await one();
      await openOn(end);
      await on(
        end,
        () => store.saveInterest(fixed, Interest(rate: 1000, since: end)),
      );
      expect(amounts(), [50000]);
    });

    test('is asked about when the app was open past midnight', () async {
      for (final months in [0, 1]) {
        for (final how in ['again', 'moved', 'stays', 'off', 'archived']) {
          await one(months: months);
          await openOn(DateTime(2027, 9, 14, 23, 59));
          final before = amounts().length;
          await on(end, () async {
            switch (how) {
              case 'again':
                await store.saveInterest(fixed, again());
              case 'moved':
                await store.saveEntry(
                  record(
                    1000,
                    type: EntryType.transfer,
                    account: fixed,
                    to: cash,
                    when: end,
                  ),
                  closes: fixed,
                );
              case 'stays':
                await store.closeDeposit(fixed);
              case 'off':
                await store.saveInterest(fixed, null);
              case 'archived':
                await store.archiveAccount(fixed);
            }
          });
          await openOn(DateTime(2027, 9, 20));
          expect(amounts(), hasLength(before + 1), reason: '$how $months');
          if (months == 0) expect(amounts(), [50000], reason: how);
        }
      }
    });

    test('of savings is asked about past midnight too', () async {
      final savings = Interest(rate: 5000, since: start);
      for (final off in [true, false]) {
        await begin(interest: savings);
        await openOn(DateTime(2026, 9, 30, 23, 59));
        expect(amounts(), isEmpty);
        await on(DateTime(2026, 10, 1), () async {
          if (off) await store.saveInterest(fixed, null);
          if (!off) await store.archiveAccount(fixed);
        });
        expect(amounts(), hasLength(1));
      }
    });

    test('grows when transfers are approved after the answer', () async {
      for (final how in ['again', 'moved', 'stays']) {
        await begin(asks: true);
        await openOn(end);
        await on(end, () async {
          expect(store.amountMatured(fixed), 616530);
          expect(store.waitingIn(fixed), hasLength(12));
          switch (how) {
            case 'again':
              await store.saveInterest(fixed, again(months: 1));
            case 'moved':
              await store.saveEntry(
                record(
                  1,
                  type: EntryType.transfer,
                  account: fixed,
                  to: cash,
                  when: end,
                ),
                closes: fixed,
              );
            case 'stays':
              await store.closeDeposit(fixed);
          }
        });
        await openOn(end);
        await approveAll(end);
        final moved = how == 'moved' ? 1000 : 0;
        expect(store.balanceOf(fixed), 616530 - moved, reason: how);
        await openOn(DateTime(2027, 9, 16));
        expect(store.waiting, isEmpty);
        expect(store.records.where((e) => e.isInterest), hasLength(12));
      }
    });

    test('all of what waits is approved and taken back at once', () async {
      await begin(asks: true);
      await openOn(end);
      await on(end, () async {
        final ids = [for (final e in store.waitingIn(fixed)) e.id];
        await store.setAllPending(ids, false);
        expect(store.balanceOf(fixed), 600000);
        await store.setAllPending(ids, true);
        expect(store.balanceOf(fixed), 0);
      });
    });
  });

  test('the archived time of a deposit is not filled in', () async {
    await begin();
    await on(DateTime(2026, 10, 1), () => store.archiveAccount(fixed));
    await openOn(DateTime(2027, 1, 20));
    expect(store.waiting, isEmpty);
    await on(DateTime(2027, 1, 20), () => store.useAgain([fixed]));
    expect(store.waiting, isEmpty);
    await openOn(DateTime(2027, 2, 15));
    final e = store.pending.singleWhere((e) => e.isInterest);
    expect(store.periodOfInterest(e)!.from, DateTime(2027, 1, 20));
  });

  test('a clock that was wrong and is put right asks once', () async {
    await begin();
    await openOn(DateTime(2030, 5, 5));
    expect(store.pending, hasLength(12));
    await openOn(DateTime(2026, 10, 20));
    await on(DateTime(2026, 10, 20), () async {
      expect(store.maturedDeposits, isEmpty);
    });
    await openOn(DateTime(2026, 11, 20));
    final interest = [
      for (final e in store.pending)
        if (e.isInterest) e.when,
    ];
    expect(interest.toSet(), hasLength(interest.length));
    expect(
      interest,
      containsAll([DateTime(2026, 10, 15), DateTime(2026, 11, 15)]),
    );
  });

  group('A backup', () {
    Future<Map<String, dynamic>> file() async =>
        jsonDecode((await store.makeBackup()).toText()) as Map<String, dynamic>;
    Map<String, dynamic> last(Map<String, dynamic> f, String table) =>
        (((f['tables'] as Map)[table] as List).last as Map)
            .cast<String, dynamic>();

    setUp(begin);

    test('brings the deposit and its transfer along', () async {
      final text = (await store.makeBackup()).toText();
      final day = DateTime(2026, 9, 16);
      final next = await on(day, newStore);
      await on(
        day,
        () => next.restoreBackup(next.readBackup(text), fromFile: true),
      );
      expect(next.interestOf(fixed)!.term, (start: start, end: end));
      expect(next.recurring.single.toAccountId, fixed);
    });

    test('with odd values is told apart', () async {
      for (final (table, changes) in <(String, Map<String, Object?>)>[
        ('accounts', {'deposit_end': null}),
        ('accounts', {'deposit_start': null}),
        ('accounts', {'deposit_end': '2026-09-15'}),
        ('accounts', {'deposit_end': '2026-01-01'}),
        ('accounts', {'deposit_end': '9026-01-01'}),
        ('accounts', {'deposit_start': 'soon'}),
        ('accounts', {'interest_before': 'x'}),
        ('accounts', {'interest_before': '[]'}),
        ('recurring_items', {'account_id': 'nobody'}),
        ('recurring_items', {'to_account_id': 'nobody'}),
        ('recurring_items', {'amount': -1}),
        ('recurring_items', {'amount': 9007199254740991}),
        ('entries', {'to_account_id': null}),
        ('entries', {'to_account_id': cash}),
        ('entries', {'to_account_id': 'nobody'}),
        ('entries', {'account_id': 'nobody'}),
        ('entries', {'amount': 0}),
        ('entries', {'amount': 9007199254740991}),
        ('entries', {'to_amount': -1}),
        ('entries', {'to_amount': 9007199254740991}),
        (
          'accounts',
          {'deposit_start': null, 'deposit_end': null, 'interest_months': 0},
        ),
        ('recurring_items', {'to_account_id': null}),
        ('recurring_items', {'to_account_id': cash}),
        ('recurring_items', {'type': 'expense'}),
      ]) {
        final f = await file();
        last(f, table).addAll(changes);
        expect(
          () => store.readBackup(jsonEncode(f)),
          throwsA(isA<FileProblem>()),
          reason: '$changes',
        );
      }
    });

    test('without what arrives in another currency is told apart', () async {
      final f = await file();
      for (final (n, a)
          in ((f['tables'] as Map)['accounts'] as List).cast<Map>().indexed) {
        a['currency'] = ['EUR', 'JPY'][n];
        a['separate'] = 1;
      }
      ((f['tables'] as Map)['accounts'] as List).add(
        {...((f['tables'] as Map)['accounts'] as List).first as Map}
          ..['id'] = 'plain'
          ..['currency'] = null
          ..['separate'] = 0,
      );
      expect(
        () => store.readBackup(jsonEncode(f)),
        throwsA(isA<FileProblem>()),
      );
      last(f, 'entries')['to_amount'] = 50000;
      store.readBackup(jsonEncode(f));
    });
  });

  test('odd values in the database never stop the app', () async {
    await begin();
    for (final (from, to) in [
      ('2026-09-15', null),
      ('soon', '2027-09-15'),
      ('2027-09-15', '2026-09-15'),
      ('0001-01-01', '9999-12-31'),
      ('0001-01-01', '0040-01-01'),
      ('9960-01-01', '9999-12-31'),
    ]) {
      await db
          .update(db.accounts)
          .write(
            AccountsCompanion(depositStart: Value(from), depositEnd: Value(to)),
          );
      await db
          .update(db.recurringItems)
          .write(RecurringItemsCompanion(toAccountId: Value(cash)));
      for (final day in [start, DateTime(2027, 9, 20)]) {
        await openOn(day);
        await on(day, () async {
          store.earnedSoFar(fixed);
          if (store.interestOf(fixed) case final i? when i.term != null) {
            store.atMaturity(fixed, i);
          }
        });
        expect(store.waiting.length, lessThan(50));
      }
    }
    expect(
      store.records,
      isNot(
        contains(predicate((e) => (e as Entry).accountId == e.toAccountId)),
      ),
    );
  });
}
