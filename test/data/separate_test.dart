import 'dart:convert';
import 'dart:io';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/backup.dart';
import 'package:magpence/data/import_plan.dart';
import 'package:magpence/data/live_rates.dart';
import 'package:magpence/data/record_files.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/rate.dart';
import 'package:magpence/domain/sheet.dart';

import '../support/app.dart';

const bankText =
    '[{"currencyCode":"USD","buyingRate":330.25,"sellingRate":337.5}]';
final bank = Uri.parse('https://rates.bank.lk/api');

String market(num rate) =>
    '[{"date":"2026-12-28","base":"USD","quote":"LKR","rate":$rate}]';

void main() {
  void at(String name, Future<void> Function() body) =>
      test(name, () => withClock(Clock.fixed(testNow), body));

  Future<AppStore> rupees([FetchText? fetch]) async {
    final store = await newStore(null, fetch);
    await store.setCurrency('LKR');
    return store;
  }

  Entry moveOut(String usd, {String? id, DateTime? when}) => record(
    365,
    id: id,
    type: EntryType.transfer,
    account: usd,
    to: cash,
    received: 120139,
    category: salary,
    when: when,
  );
  Entry moveIn(String usd, {DateTime? when}) => record(
    33100,
    type: EntryType.transfer,
    to: usd,
    received: 100,
    category: other,
    when: when,
  );

  group('what counts', () {
    at('leaves out the records of a separate account', () async {
      final store = await rupees();
      final usd = await dollars(store);
      await store.saveEntry(
        record(800, type: EntryType.income, account: usd, note: 'Pay'),
      );
      await store.saveEntry(record(5, account: usd));
      expect(store.records, hasLength(2));
      expect(store.entries, isEmpty);
      expect(store.balanceOf(usd), 2400000);
      expect(store.defaultAccount.id, cash);
    });

    at('has money that comes out as income of what arrived', () async {
      final store = await rupees();
      final usd = await dollars(store);
      await store.saveEntry(moveOut(usd, id: 'm'));
      final counted = store.entries.single;
      expect(counted.type, EntryType.income);
      expect(counted.amount, 120139000);
      expect(counted.accountId, cash);
      expect(counted.categoryId, salary);
      expect(counted.original!.id, 'm');
      expect(store.balanceOf(usd), 1240000);
      expect(store.balanceOf(cash), 120139000);
    });

    at('has money that goes in as spending', () async {
      final store = await rupees();
      final usd = await dollars(store);
      await store.saveBudget(budgetOf(50000, categories: {other: null}));
      await store.saveEntry(moveIn(usd));
      final counted = store.entries.single;
      expect(counted.type, EntryType.expense);
      expect((counted.amount, counted.accountId), (33100000, cash));
      expect(store.budgetStatus(testNow)!.spent, 33100000);
      expect(store.balanceOf(usd), 1705000);
    });

    at('has nothing between two separate accounts', () async {
      final store = await rupees();
      final usd = await dollars(store);
      await store.saveAccount(
        name: 'Euro',
        icon: 'bank',
        openingBalance: 0,
        currency: 'EUR',
        separate: true,
      );
      final euro = store.accounts.last.id;
      await store.saveEntry(
        record(
          100,
          type: EntryType.transfer,
          account: usd,
          to: euro,
          received: 90,
        ),
      );
      expect(store.entries, isEmpty);
      expect(store.balanceOf(euro), 90000);
    });

    at('changes when an account becomes separate', () async {
      final store = await rupees();
      await store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
      final id = store.accounts.last.id;
      await store.saveEntry(
        record(500, type: EntryType.transfer, to: id, id: 'move'),
      );
      await store.saveEntry(record(20, account: id));
      expect(store.entries, hasLength(2));
      Future<void> separate(bool on) => store.saveAccount(
        id: id,
        name: 'Bank',
        icon: 'bank',
        openingBalance: 0,
        separate: on,
      );
      await separate(true);
      // A transfer from before has no category, so it counts as Other.
      expect(store.entries.single.type, EntryType.expense);
      expect(store.category(store.entries.single.categoryId)!.name, 'Other');
      await separate(false);
      expect(store.entries, hasLength(2));
      expect(
        store.entries.firstWhere((e) => e.id == 'move').type,
        EntryType.transfer,
      );
    });

    at('remembers the category for each direction', () async {
      final store = await rupees();
      final usd = await dollars(store);
      final name = store.category(store.movedCategory(EntryType.income))!.name;
      expect(name, 'Other');
      await store.saveEntry(moveOut(usd));
      await store.saveEntry(moveIn(usd));
      await store.saveEntry(record(10));
      expect(store.movedCategory(EntryType.income), salary);
      expect(store.movedCategory(EntryType.expense), other);
    });
  });

  group('your own rate', () {
    at('is the typed one until money is moved', () async {
      final store = await rupees();
      final usd = await dollars(store);
      expect(store.rateOf('USD')!.kind, RateKind.typed);
      expect(store.worthOf(usd), 529650000);
      // Before it was typed.
      final before = testNow.subtract(const Duration(days: 1));
      await store.saveEntry(moveOut(usd, when: before));
      expect(store.rateOf('USD')!.value, 330);
      final after = testNow.add(const Duration(hours: 1));
      await store.saveEntry(moveOut(usd, id: 'last', when: after));
      expect(store.rateOf('USD')!.kind, RateKind.moved);
      expect(store.rateOf('USD')!.value, closeTo(329.15, 0.01));
      expect(store.worthOf(usd), 288004450);
      // Without that record the one before is back.
      await store.moveToTrash('last');
      expect(store.rateOf('USD')!.value, 330);
    });

    at('is worked out in both directions', () async {
      final store = await rupees();
      final usd = await dollars(store, rate: null);
      expect(store.rateOf('USD'), isNull);
      expect(store.worthOf(usd), isNull);
      await store.saveEntry(moveIn(usd));
      expect(store.rateOf('USD')!.value, 331);
    });

    at('belongs to the currency of the app', () async {
      final store = await rupees();
      final usd = await dollars(store);
      await store.saveEntry(moveOut(usd));
      await store.setCurrency('EUR');
      expect(store.rateOf('USD'), isNull);
      await store.setCurrency('USD');
      expect(store.worthOf(usd), store.balanceOf(usd));
      expect(store.otherCurrencies, isEmpty);
      expect(store.isSeparate(usd), isTrue);
    });
  });

  group('live rates', () {
    late List<Uri> opened;
    String? answer;
    var offline = false;
    Future<String?> fetch(Uri address) async {
      opened.add(address);
      if (offline) throw const SocketException('No internet');
      return address.host == bank.host ? answer : market(333.75);
    }

    setUp(() {
      opened = [];
      answer = bankText;
      offline = false;
    });

    Future<void> after(Duration time, Future<void> Function() body) =>
        withClock(Clock.fixed(testNow.add(time)), body);

    at('open nothing before the person agrees', () async {
      final store = await rupees(fetch);
      await dollars(store);
      expect(store.liveRates, isFalse);
      await store.refreshRates();
      await store.catchUp();
      await after(const Duration(days: 3), store.catchUp);
      expect(opened, isEmpty);
      expect(store.rateOf('USD')!.kind, RateKind.typed);
    });

    at('are looked up once a day, with the currency names only', () async {
      final store = await rupees(fetch);
      await store.setLiveRates(true);
      expect(opened, isEmpty, reason: 'There is no other currency yet');
      await dollars(store);
      await store.refreshRates();
      expect(opened.single.toString(), endsWith('?base=USD&quotes=LKR'));
      expect(store.rateOf('USD')!.value, 333.75);
      expect(store.rateOf('USD')!.date, DateTime(2026, 12, 28));
      await after(const Duration(hours: 5), store.refreshRates);
      expect(opened, hasLength(1));
      await after(const Duration(hours: 23), store.refreshRates);
      expect(opened, hasLength(2));
      await store.setLiveRates(false);
      await after(const Duration(days: 9), store.refreshRates);
      expect(opened, hasLength(2));
      expect(store.rateOf('USD')!.kind, RateKind.typed);
    });

    at('give way to your own rate without internet', () async {
      final store = await rupees(fetch);
      await dollars(store);
      await store.setLiveRates(true);
      offline = true;
      await after(const Duration(hours: 30), () async {
        await store.refreshRates();
        expect(store.rateOf('USD')!.kind, RateKind.typed);
        expect(store.rateFailed('USD'), isFalse);
        // It doesn't try again at once.
        await store.refreshRates();
        expect(opened, hasLength(2));
      });
      offline = false;
      await after(const Duration(hours: 31), () async {
        await store.refreshRates();
        expect(store.rateOf('USD')!.kind, RateKind.live);
      });
    });

    at('are looked up for a currency that was just picked', () async {
      final store = await rupees(fetch);
      await dollars(store);
      await store.refreshRates('USD');
      expect(opened, isEmpty, reason: 'Live rates are off');
      await store.setLiveRates(true);
      await store.refreshRates('LKR');
      expect(opened, hasLength(1));
      // Another currency soon after doesn't have to wait.
      await store.saveAccount(
        name: 'AUD savings',
        icon: 'bank',
        openingBalance: 0,
        currency: 'AUD',
        separate: true,
      );
      await store.refreshRates('AUD');
      expect(opened, hasLength(2));
      expect(opened.last.query, contains('AUD'));
      await store.refreshRates('AUD');
      expect(opened, hasLength(2), reason: 'Once a day is enough');
      // It keeps the source that the person chose.
      await store.useOwnRate('EUR');
      await store.refreshRates('EUR');
      expect(opened, hasLength(2));
      // Two at once don't get in each other's way.
      await Future.wait([
        store.refreshRates('GBP'),
        store.refreshRates('JPY'),
        store.refreshRates('GBP'),
      ]);
      expect(opened, hasLength(4));
      // Without internet, picking it again tries again.
      offline = true;
      await store.refreshRates('CHF');
      await store.refreshRates('CHF');
      expect(opened, hasLength(6));
    });

    at('can come from your bank', () async {
      final store = await rupees(fetch);
      await dollars(store);
      await store.setLiveRates(true);
      final found = await store.lookUpBank('USD', bank);
      expect([for (final f in found!) f.value], [330.25, 337.5]);
      await store.useBank('USD', bank, found.first);
      expect(store.rateOf('USD')!.value, 330.25);
      opened.clear();
      answer = bankText.replaceFirst('330.25', '332');
      await after(const Duration(days: 1), () async {
        await store.refreshRates();
        expect(opened, [bank]);
        expect(store.rateOf('USD')!.value, 332);
      });
      for (final (day, wrong) in [
        (2, null),
        (3, '<html>'),
        (4, bankText.replaceFirst('330.25', '3302.5')),
        (5, bankText.replaceFirst('buyingRate', 'buy')),
      ]) {
        answer = wrong;
        opened.clear();
        await after(Duration(days: day), () async {
          await store.refreshRates();
          await store.refreshRates();
          expect(opened, [bank], reason: '$wrong');
          expect(store.rateFailed('USD'), isTrue);
          expect(store.rateOf('USD')!.kind, RateKind.typed);
        });
      }
      await store.useUsualRate('USD');
      expect(store.rateOf('USD')!.value, 333.75);
      expect(store.bankAddress('USD'), isNull);
    });

    at('can be for 100, or the other way round', () async {
      final store = await rupees(fetch);
      await dollars(store);
      await store.setLiveRates(true);
      answer = '{"USD":{"per100":33025,"back":0.0032}}';
      final [hundred, back] = (await store.lookUpBank('USD', bank))!;
      await store.useBank('USD', bank, hundred, RateUnit.hundred);
      expect(store.rateOf('USD')!.value, 330.25);
      answer = answer!.replaceFirst('33025', '33200');
      await after(const Duration(days: 1), () async {
        await store.refreshRates();
        expect(store.rateOf('USD')!.value, 332);
        await store.useBank('USD', bank, back, RateUnit.inverse);
        expect(store.rateOf('USD')!.value, 312.5);
      });
    });

    at('stay away from a currency with your own rate', () async {
      final store = await rupees(fetch);
      await dollars(store);
      await store.setLiveRates(true);
      expect(store.rateOf('USD')!.kind, RateKind.live);
      await store.useOwnRate('USD');
      expect(store.rateOf('USD')!.value, 330);
      opened.clear();
      await after(const Duration(days: 1), store.refreshRates);
      expect(opened, isEmpty);
      await after(const Duration(days: 1), () => store.useUsualRate('USD'));
      expect(opened, hasLength(1));
      // The address of a bank is kept for when it is wanted again.
      final found = await store.lookUpBank('USD', bank);
      await store.useBank('USD', bank, found!.first);
      await store.useOwnRate('USD');
      expect(store.bankAddress('USD'), bank);
      expect(store.rateOf('USD')!.kind, RateKind.typed);
      await store.useBank('USD', bank, found.first);
      expect(store.usesOwnRate('USD'), isFalse);
    });

    at('stay as this phone has them after a restore', () async {
      final store = await rupees(fetch);
      final usd = await dollars(store);
      await store.setLiveRates(true);
      final found = await store.lookUpBank('USD', bank);
      await store.useBank('USD', bank, found!.first);
      await store.saveEntry(moveOut(usd, id: 'm'));
      final text = (await store.makeBackup()).toText();
      expect(text, isNot(contains('liveRates')));
      expect(text, isNot(contains('agreedSites')));

      opened.clear();
      final other = await rupees(fetch);
      await other.restoreBackup(other.readBackup(text), fromFile: true);
      expect(other.liveRates, isFalse);
      expect(other.balanceOf(usd), 1240000);
      expect(other.entries.single.amount, 120139000);
      expect(other.bankAddress('USD'), bank);
      // Agreeing to live rates is not agreeing to this site.
      await other.setLiveRates(true);
      await after(const Duration(days: 2), other.refreshRates);
      expect(opened, isEmpty);
      expect(other.hasAgreed('USD'), isFalse);
      expect(other.rateOf('USD')!.kind, isNot(RateKind.live));
      await other.lookUpBank('USD', bank);
      expect(other.hasAgreed('USD'), isTrue);

      // The first phone keeps what was agreed there.
      await store.restoreBackup(store.readBackup(text), fromFile: true);
      expect((store.liveRates, store.hasAgreed('USD')), (true, true));
    });

    at(
      'are named while a bank can be asked, also without an account',
      () async {
        final store = await rupees(fetch);
        final id = await dollars(store);
        expect(store.agreedBanks, isEmpty);
        final [_, selling] = (await store.lookUpBank('USD', bank))!;
        await store.useBank('USD', bank, selling, RateUnit.one);
        await store.setAccountArchived(id, true);
        expect(store.agreedBanks, {bank.host});
        await store.useOwnRate('USD');
        expect(store.agreedBanks, isEmpty);
      },
    );

    at('refuse a backup with an unsafe address or currency', () async {
      final store = await rupees(fetch);
      await dollars(store);
      final found = await store.lookUpBank('USD', bank);
      await store.useBank('USD', bank, found!.first);
      final text = (await store.makeBackup()).toText();
      for (final (from, to) in [
        ('$bank', 'http://192.168.1.1/x'),
        ('"currency":"USD"', '"currency":"XXX"'),
        ('"separate":1', '"separate":0'),
        ('330.25', '-1'),
      ]) {
        expect(text, contains(from));
        expect(
          () => store.readBackup(text.replaceFirst(from, to)),
          throwsA(isA<FileProblem>()),
          reason: to,
        );
      }
    });
  });

  group('files', () {
    ImportPlan planOf(AppStore store, Sheet rows) => ImportPlan.of(
      store,
      readSheet(rows, heading: 0, columns: ownColumns(rows.first)!),
    );

    Future<(AppStore, String)> filled() async {
      final store = await rupees();
      final usd = await dollars(store);
      await store.saveEntry(record(1250.5));
      await store.saveEntry(
        record(800, type: EntryType.income, account: usd, note: 'Pay'),
      );
      await store.saveEntry(moveOut(usd));
      await store.saveEntry(moveIn(usd));
      return (store, usd);
    }

    at('hold both amounts and their currencies', () async {
      final (store, _) = await filled();
      for (final bytes in [
        recordsToCsv(store, store.records),
        recordsToXlsx(store, store.records),
      ]) {
        final rows = sheetFromFile(bytes);
        expect(rows.first.sublist(10), [
          'ID',
          'Received',
          'Received currency',
          'Kept separate',
        ]);
        final out = rows.firstWhere((r) => r[3] == '365');
        expect(out[2], 'Transfer');
        expect(out[4], 'USD');
        expect(out[5], 'Salary');
        expect(out.sublist(11), ['120139', 'LKR', 'USD savings']);
        // In the same app nothing is new.
        final plan = planOf(store, rows);
        expect((plan.known, plan.different, plan.toAdd.length), (4, 0, 0));

        // On a new phone everything comes back.
        final fresh = await rupees();
        final all = planOf(fresh, rows);
        expect(all.problems, isEmpty);
        expect(all.totals.income, 120139000);
        expect(all.totals.expense, 1250500 + 33100000);
        await fresh.importRecords(all);
        final usd = fresh.accounts.last;
        expect(
          (usd.name, usd.currency, usd.separate),
          ('USD savings', 'USD', true),
        );
        expect(fresh.balanceOf(usd.id), 800000 - 365000 + 100000);
        expect(fresh.entries, hasLength(3));
        expect(fresh.rateOf('USD'), isNotNull);
      }
    });

    at('have the usual columns without separate accounts', () async {
      final store = await rupees();
      await store.saveEntry(record(5));
      final rows = sheetFromFile(recordsToCsv(store, store.records));
      expect(rows.first, hasLength(11));
      expect(planOf(store, rows).known, 1);
    });

    at('are checked for currencies that do not fit', () async {
      final (store, _) = await filled();
      final text = utf8.decode(recordsToCsv(store, store.records));
      List<String> problems(AppStore store, String text) => [
        for (final (_, why) in planOf(store, fromCsv(text)).problems) why,
      ];
      final fresh = await rupees();
      await fresh.saveAccount(
        name: 'usd savings',
        icon: 'bank',
        openingBalance: 0,
      );
      expect(
        problems(fresh, text),
        everyElement(contains('USD savings is in LKR')),
      );
      expect(problems(fresh, text), hasLength(3));
      final empty = await rupees();
      expect(
        problems(empty, text.replaceAll(',120139,', ',,')).single,
        'It doesn’t say how much arrived in Cash',
      );
      expect(
        problems(empty, text.replaceAll('USD,', 'XXX,')).first,
        contains('XXX'),
      );
    });
  });
}
