import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/period.dart';

import '../support/app.dart';

void main() {
  final january = DateTime(2027, 1, 5, 9);
  void at(String name, Future<void> Function() body) =>
      test(name, () => withClock(Clock.fixed(january), body));

  Future<AppStore> withLastYear() async {
    final store = await newStore();
    await store.setCurrency('LKR');
    await store.saveEntry(record(1000, type: EntryType.income));
    return store;
  }

  Future<void> check(AppStore store, Map<String, int> really) =>
      store.finishCheck(2026, store.recordsForCheck(2026, really));

  test('it is asked in January only, about a year with records', () async {
    final store = await withLastYear();
    int? on(DateTime d) => withClock(Clock.fixed(d), () => store.yearToCheck);
    expect(on(DateTime(2026, 12, 31, 23, 59)), null);
    expect(on(DateTime(2027, 1, 1)), 2026);
    expect(on(DateTime(2027, 1, 31, 23, 59)), 2026);
    expect(on(DateTime(2027, 2, 1)), null);
    expect(on(DateTime(2026, 1, 5)), null);
    await store.finishCheck(2026);
    expect(on(DateTime(2027, 1, 1)), null);
    expect(on(DateTime(2028, 1, 1)), 2027);
  });

  at('it is not asked without records from before this year', () async {
    final store = await newStore();
    await store.saveEntry(record(5, when: january));
    expect(store.yearToCheck, null);
  });

  at(
    'more, less and the same give an income, an expense and nothing',
    () async {
      final store = await withLastYear();
      await store.saveAccount(
        name: 'Bank',
        icon: 'bank',
        openingBalance: 70100,
      );
      await store.saveAccount(name: 'Card', icon: 'card', openingBalance: 9310);
      final [_, bank, card] = store.accounts;
      await check(store, {cash: 1125500, bank.id: 100, card.id: 9310});
      final added = store.entries
          .where((e) => e.note == 'Unrecorded amounts in 2026')
          .toList();
      expect(added, hasLength(2));
      final more = added.singleWhere((e) => e.accountId == cash);
      final less = added.singleWhere((e) => e.accountId == bank.id);
      expect((more.type, more.amount), (EntryType.income, 125500));
      expect((less.type, less.amount), (EntryType.expense, 70000));
      expect(more.categoryId, 'income-other');
      expect(less.categoryId, other);
      expect(more.when, DateTime(2026, 12, 31, 23, 59));
      expect(store.balanceOf(cash), 1125500);
      expect(store.balanceOf(bank.id), 100);
      expect(store.account(bank.id)!.openingBalance, 70100);
      // In the totals of last year, and not in those of January.
      Totals of(Period p) =>
          Totals.of(store.entries.where((e) => p.contains(e.when)));
      expect(of(Period.monthOf(january)).net, 0);
      expect(of(const Period(PeriodMode.year, 2026, 1)).income, 1125500);
      expect(of(const Period(PeriodMode.year, 2026, 1)).expense, 70000);
    },
  );

  at('a separate account is checked in its own currency', () async {
    final store = await withLastYear();
    final usd = await dollars(store);
    final before = Totals.of(store.entries);
    await check(store, {usd: 1600500, cash: 1000000});
    final added = store.records.singleWhere((e) => e.accountId == usd);
    expect((added.type, added.amount), (EntryType.expense, 4500));
    expect(added.when, DateTime(2026, 12, 31, 23, 59));
    expect(store.balanceOf(usd), 1600500);
    // It is in no total, budget or part of Analytics, which all use these.
    final after = Totals.of(store.entries);
    expect((after.income, after.expense), (before.income, before.expense));
    expect(store.entries.any((e) => e.id == added.id), isFalse);
    expect(store.recordsForCheck(2026, {usd: 1600500}), isEmpty);
  });

  at('the decimals are those of the account', () async {
    final store = await withLastYear();
    await store.setCurrency('JPY');
    final usd = await dollars(store, opening: 10.25, rate: null);
    expect(store.unrecorded(usd, 10250), 0);
    expect(store.unrecorded(usd, 10260), 10);
  });

  at('records in separate accounts alone are asked about too', () async {
    final store = await newStore();
    final usd = await dollars(store);
    await store.saveEntry(record(5, account: usd, when: january));
    expect(store.yearToCheck, null);
    await store.saveEntry(
      record(5, account: usd, when: DateTime(2026, 12, 30)),
    );
    expect(store.yearToCheck, 2026);
  });

  at('cents are exact', () async {
    final store = await withLastYear();
    await store.saveEntry(record(0.1));
    await store.saveEntry(record(0.2));
    expect(store.unrecorded(cash, 999700), 0);
    expect(store.unrecorded(cash, 999710), 10);
  });

  at('decimals that the currency does not show are no difference', () async {
    final store = await withLastYear();
    await store.saveEntry(record(0.4));
    await store.setCurrency('JPY');
    expect(store.unrecorded(cash, 1000000), 0);
  });

  at('without Other, the last category is used', () async {
    final store = await withLastYear();
    await store.setCategoryArchived('income-other', true);
    final [found] = store.recordsForCheck(2026, {cash: 1001000});
    expect(found.categoryId, 'income-gifts');
  });

  at('January counts in the balance, and later dates do not', () async {
    final store = await withLastYear();
    await store.saveEntry(record(100, when: DateTime(2027, 1, 1, 8)));
    await store.saveEntry(record(50, when: DateTime(2027, 1, 6)));
    expect(store.balanceNow(cash), 900000);
    expect(store.balanceOf(cash), 850000);
    expect(store.recordsForCheck(2026, {cash: 900000}), isEmpty);
  });

  test('records from before a flight west count, and later ones not', () async {
    final store = await withLastYear();
    Future<void> on(DateTime d, Future<void> Function() body) =>
        withClock(Clock.fixed(d), body);
    await on(DateTime(2027, 1, 5, 22), () async {
      await store.saveEntry(record(100, when: DateTime(2027, 1, 5, 22)));
      await store.saveEntry(record(7, when: DateTime(2027, 1, 6, 9)));
      expect(store.balanceNow(cash), 900000);
    });
    // The same evening, ten hours to the west.
    await on(DateTime(2027, 1, 5, 13), () async {
      await store.catchUp();
      expect(store.balanceNow(cash), 900000);
      await store.saveEntry(record(1, when: DateTime(2027, 1, 5, 13)));
      expect(store.balanceNow(cash), 899000);
      expect(store.recordsForCheck(2026, {cash: 899000}), isEmpty);
    });
    await on(DateTime(2027, 1, 6, 10), () async {
      expect(store.balanceNow(cash), 892000);
    });
  });

  test('a clock that was far ahead once does not matter', () async {
    final store = await withLastYear();
    await withClock(Clock.fixed(DateTime(2027, 3, 1)), store.catchUp);
    await withClock(Clock.fixed(january), () async {
      await store.saveEntry(record(5, when: DateTime(2027, 1, 20)));
      expect(store.balanceNow(cash), 1000000);
    });
  });

  at('a second run adds nothing', () async {
    final store = await withLastYear();
    final found = store.recordsForCheck(2026, {cash: 1125500});
    await Future.wait([
      store.finishCheck(2026, found),
      store.finishCheck(2026, store.recordsForCheck(2026, {cash: 1125500})),
    ]);
    expect(store.entries, hasLength(2));
    expect(store.yearToCheck, null);
    // Asked again, the balance is right already.
    await store.reopenCheck();
    expect(store.yearToCheck, 2026);
    expect(store.recordsForCheck(2026, {cash: 1125500}), isEmpty);
  });

  at('the answer is in a backup', () async {
    final store = await withLastYear();
    await store.finishCheck(2026);
    final text = (await store.makeBackup()).toText();
    final other = await newStore();
    await other.restoreBackup(other.readBackup(text), fromFile: true);
    expect(other.yearToCheck, null);
  });
}
