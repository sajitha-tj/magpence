import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/interest.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:magpence/domain/reminders.dart';
import 'package:magpence/ui/reminder_data.dart';

import '../support/app.dart';

typedef _Notice = Map<String, Object?>;

List<_Notice> _all(AppStore store) =>
    (jsonDecode(reminderData(store)) as List).cast<_Notice>();

List<Map<String, Object?>> _words(_Notice n) =>
    (n['words']! as List).cast<Map<String, Object?>>();

Iterable<Object?> _ats(AppStore store) => _all(store).map((n) => n['at']);
Iterable<Object?> _titles(AppStore store) =>
    _all(store).map((n) => _words(n).first['title']);
List<Object?> _buttons(_Notice n) => [
  for (final b in n['buttons']! as List) (b as Map)['link'],
];

/// The test happens on Monday 28 December 2026, at 13:45.
void _test(
  String name,
  Future<void> Function(AppStore store) body, {
  List<Reminder> on = const [],
}) => test(
  name,
  () => withClock(Clock.fixed(testNow), () async {
    final store = await newStore();
    await store.setCurrency('LKR');
    for (final r in on) {
      await store.setReminder(r, true);
    }
    await body(store);
  }),
);

Future<void> _at(DateTime now, Future<void> Function() body) =>
    withClock(Clock.fixed(now), body);

void main() {
  _test('everything is off at first', (store) async {
    await store.saveEntry(record(10, when: DateTime(2020)));
    await store.saveRecurring(bill(10, asks: true));
    expect(_all(store), isEmpty);
    expect(store.hideInReminders, isFalse);
  });

  // The person never wants to hear about that one.
  _test('the yearly check of the balances is never in them', (store) async {
    await store.saveEntry(record(10, when: DateTime(2026, 12, 30)));
    await _at(DateTime(2027, 1, 2, 12), () async {
      expect(store.yearToCheck, 2026);
      expect(
        reminderData(store).toLowerCase(),
        isNot(anyOf(contains('balance'), contains('wrap'), contains('2026'))),
      );
    });
  }, on: Reminder.values);

  group('Record your day', () {
    _test('comes on each day with nothing in it', on: [Reminder.day], (
      store,
    ) async {
      final all = _all(store);
      expect(all, hasLength(reminderDaysAhead));
      final first = all.first;
      expect(first['at'], '2026-12-28T20:00');
      expect(first['until'], '2026-12-29T00:00');
      expect(first['link'], 'home');
      expect(_words(first).single, {
        'from': '2026-12-28T00:00',
        'title': 'Anything to add today?',
        'text': 'Nothing is recorded for today yet.',
      });
      expect(_buttons(first), ['add', 'income']);
      final yesterday = testNow.subtract(const Duration(days: 1));
      await store.saveEntry(record(10, when: yesterday));
      expect(_ats(store).first, '2026-12-28T20:00');
      final today = record(10);
      await store.saveEntry(today);
      expect(_ats(store).first, '2026-12-29T20:00');
      await store.moveToTrash(today.id);
      expect(_ats(store).first, '2026-12-28T20:00');
    });

    _test('at the time and on the days that were picked', on: [Reminder.day], (
      store,
    ) async {
      await store.setReminderTime(Reminder.day, 7 * 60 + 5);
      await store.setReminderDays({6, 7});
      expect(_ats(store).take(3), [
        '2027-01-02T07:05',
        '2027-01-03T07:05',
        '2027-01-09T07:05',
      ]);
    });

    _test('a record that still waits is not one yet', on: [Reminder.day], (
      store,
    ) async {
      await store.saveRecurring(bill(10, asks: true));
      expect(_ats(store).first, '2026-12-28T20:00');
    });
  });

  group('Upcoming bills', () {
    Future<String> bank(AppStore store) async {
      await store.saveAccount(name: 'Bank', icon: 'bank', openingBalance: 0);
      return store.accounts.last.id;
    }

    _test('says when it is due, and for how much', on: [Reminder.bills], (
      store,
    ) async {
      await store.saveRecurring(
        bill(
          45000,
          note: 'Rent',
          account: await bank(store),
          start: DateTime(2027),
        ),
      );
      final [first, second] = _all(store);
      expect(first['at'], '2026-12-31T09:00');
      expect(first['until'], '2027-01-01T00:00');
      expect(first['link'], 'recurring');
      expect(_buttons(first), isEmpty);
      expect(_words(first), [
        {
          'from': '2026-12-31T00:00',
          'title': 'Rent is due tomorrow',
          'text': 'Rs 45,000 from Bank',
        },
      ]);
      expect(second['at'], '2027-01-31T09:00');
      await store.setRemindBefore(3);
      expect(_titles(store).first, 'Rent is due in 3 days');
      expect(_ats(store).first, '2026-12-29T09:00');
      expect(_words(_all(store).first).map((w) => w['title']), [
        'Rent is due in 3 days',
        'Rent is due in 2 days',
        'Rent is due tomorrow',
      ]);
      await store.setRemindBefore(0);
      expect(_titles(store).first, 'Rent is due today');
      expect(_all(store).first['until'], '2027-01-02T00:00');
      expect(_ats(store).first, '2027-01-01T09:00');
    });

    _test('leaves the amount out', on: [Reminder.bills], (store) async {
      await store.setHideInReminders(true);
      for (final note in ['Rent', 'Internet']) {
        await store.saveRecurring(
          bill(45000, note: note, start: DateTime(2027)),
        );
      }
      await store.saveRecurring(
        bill(777, note: 'Phone', start: DateTime(2027, 1, 2)),
      );
      expect(
        reminderData(store),
        isNot(anyOf(contains('45,000'), contains('777'), contains('Rs'))),
      );
      expect(_titles(store), contains('Phone is due tomorrow'));
      expect(_words(_all(store).first).first['text'], 'Internet and Rent');
    });

    _test('several on one day are in one', on: [Reminder.bills], (store) async {
      for (final note in ['A', 'B', 'C', 'D']) {
        await store.saveRecurring(
          bill(10, note: note, start: DateTime(2027), repeat: Repeat.year),
        );
      }
      final words = _words(_all(store).single).first;
      expect(words['title'], '4 bills are due tomorrow');
      expect(words['text'], 'A, B and 2 more');
      expect('${words['more']}'.split('\n').first, 'A: Rs 10 from Cash');
      expect('${words['more']}'.split('\n'), hasLength(4));
    });

    _test(
      'not for income, one that is off, paused, ended, removed or archived',
      on: [Reminder.bills],
      (store) async {
        final account = await bank(store);
        final start = DateTime(2027);
        await store.saveRecurring(
          bill(1, type: EntryType.income, start: start),
        );
        await store.saveRecurring(bill(1, remind: false, start: start));
        await store.saveRecurring(bill(1, paused: true, start: start));
        await store.saveRecurring(
          bill(1, start: DateTime(2026, 1, 5), end: DateTime(2026, 12, 5)),
        );
        await store.saveRecurring(bill(1, id: 'gone', start: start));
        await store.saveRecurring(bill(1, account: account, start: start));
        expect(_all(store), isNotEmpty);
        await store.removeRecurring('gone');
        await store.archiveAccount(account);
        expect(_all(store), isEmpty);
      },
    );

    _test('goes when its record was deleted', on: [Reminder.bills], (
      store,
    ) async {
      await store.setRemindBefore(0);
      await store.saveRecurring(bill(10, id: 'r', note: 'Rent'));
      // It has added itself, and is due all the same.
      expect(_ats(store).first, '2026-12-28T09:00');
      await store.moveToTrash('r-2026-12-28');
      expect(_ats(store).first, '2027-01-28T09:00');
      await store.deleteForever('r-2026-12-28');
      expect(_ats(store).first, '2027-01-28T09:00');
    });

    _test('uses the currency of the account', on: [Reminder.bills], (
      store,
    ) async {
      final usd = await dollars(store);
      await store.saveRecurring(
        bill(12.5, note: 'Cloud', account: usd, start: DateTime(2027)),
      );
      expect(
        _words(_all(store).first).first['text'],
        r'$12.50 from USD savings',
      );
    });
  });

  group('Waiting for approval', () {
    _test(
      'comes on the day, before the record is made',
      on: [Reminder.waiting],
      (store) async {
        await store.saveRecurring(
          bill(2500, id: 'gym', note: 'Gym', asks: true, start: DateTime(2027)),
        );
        final first = _all(store).first;
        expect(first['at'], '2027-01-01T09:00');
        expect(first['id'], 'waiting-gym');
        expect(_words(first).single['title'], 'Gym is waiting for approval');
        expect(_words(first).single['text'], 'Rs 2,500 from Cash');
        expect(_buttons(first), [
          'approve:gym:2027-01-01',
          'skip:gym:2027-01-01',
        ]);
        expect(store.recordOnDate('gym', DateTime(2027)), isNull);
      },
    );

    _test('holds until it is approved or skipped', on: [Reminder.waiting], (
      store,
    ) async {
      await store.saveRecurring(
        bill(10, id: 'gym', asks: true, start: DateTime(2026, 12, 27)),
      );
      const id = 'gym-2026-12-27';
      bool holds() => _ats(store).contains('2026-12-27T09:00');
      expect(holds(), isTrue);
      await store.approve(id);
      expect(holds(), isFalse);
      await store.unapprove(id);
      expect(holds(), isTrue);
      await store.moveToTrash(id);
      expect(holds(), isFalse);
      await store.restore(id);
      // What the person changed in it counts.
      await store.saveEntry(record(99, id: id, note: 'Pool'));
      expect(holds(), isFalse);
    });

    _test('a daily one that piles up is there once', on: [Reminder.waiting], (
      store,
    ) async {
      await store.saveRecurring(
        bill(
          10,
          id: 'bus',
          asks: true,
          repeat: Repeat.day,
          start: DateTime(2026, 12, 1),
        ),
      );
      expect(store.pending, hasLength(28));
      expect(_ats(store).take(2), ['2026-12-28T09:00', '2026-12-29T09:00']);
      expect({for (final n in _all(store)) n['id']}, {'waiting-bus'});
    });

    _test('more than three on a day are in one', on: [Reminder.waiting], (
      store,
    ) async {
      for (final id in ['a', 'b', 'c']) {
        await store.saveRecurring(bill(10, id: id, note: id, asks: true));
      }
      final today = _all(store).where((n) => n['at'] == '2026-12-28T09:00');
      expect(today, hasLength(3));
      await store.saveRecurring(bill(10, id: 'd', note: 'd', asks: true));
      _Notice one() =>
          _all(store).singleWhere((n) => n['at'] == '2026-12-28T09:00');
      expect(
        _words(one()).single['title'],
        '4 records are waiting for approval',
      );
      expect(_buttons(one()), isEmpty);
      await store.approve('a-2026-12-28');
      expect(
        _words(one()).single['title'],
        '3 records are waiting for approval',
      );
    });

    _test('says where income goes', on: [Reminder.waiting], (store) async {
      await store.saveRecurring(
        bill(10, note: 'Pay', type: EntryType.income, asks: true),
      );
      expect(_words(_all(store).first).single['text'], 'Rs 10 to Cash');
    });

    _test('not when it has stopped', on: [Reminder.waiting], (store) async {
      final r = bill(10, asks: true);
      await store.saveRecurring(r);
      expect(_all(store), isNotEmpty);
      await store.saveRecurring(r.copyWith(paused: true));
      expect(_all(store), isEmpty);
      await store.removeRecurring(r.id);
      expect(_all(store), isEmpty);
    });

    // What the phone may say about the bill on its day, 1 January.
    List<Object?> onTheDay(AppStore store) => [
      for (final n in _all(store))
        if ('${n['at']}'.compareTo('2027-01-02') < 0 &&
            '${n['until'] ?? '9'}'.compareTo('2027-01-01T00:00') > 0)
          for (final w in _words(n)) w['title'],
    ];

    for (final before in daysBeforeChoices) {
      _test(
        'is the only one on the day of a bill, set to $before days before',
        on: [Reminder.waiting, Reminder.bills],
        (store) async {
          await store.setRemindBefore(before);
          await store.saveRecurring(
            bill(10, note: 'Gym', asks: true, start: DateTime(2027)),
          );
          await store.saveRecurring(
            bill(10, note: 'Rent', start: DateTime(2027)),
          );
          final rent = [if (before == 0) 'Rent is due today'];
          const waits = 'Gym is waiting for approval';
          expect(onTheDay(store), unorderedEquals([...rent, waits]));
          // The same once the day has come and the records are made.
          await _at(DateTime(2027, 1, 1, 8), () async {
            await store.catchUp();
            expect(onTheDay(store), unorderedEquals([...rent, waits]));
          });
        },
      );
    }

    _test('leaves the day to the bill when it is off', on: [Reminder.bills], (
      store,
    ) async {
      await store.saveRecurring(
        bill(10, note: 'Gym', asks: true, start: DateTime(2027)),
      );
      expect(onTheDay(store), isEmpty);
      await store.setRemindBefore(0);
      expect(onTheDay(store), ['Gym is due today']);
      await _at(DateTime(2027, 1, 1, 8), () async {
        await store.catchUp();
        expect(onTheDay(store), ['Gym is due today']);
      });
    });
  });

  group('Interest', () {
    Future<String> savings(AppStore store, [String name = 'Savings']) async {
      await store.saveAccount(
        name: name,
        icon: 'bank',
        openingBalance: 100000000,
      );
      final id = store.accounts.last.id;
      await store.saveInterest(id, Interest(rate: 7300, since: testNow));
      return id;
    }

    _test('comes the day after, without an amount', on: [Reminder.waiting], (
      store,
    ) async {
      final id = await savings(store);
      final [first, second] = _all(store);
      expect(first['at'], '2027-01-01T09:00');
      expect(second['at'], '2027-02-01T09:00');
      expect(
        (first['id'], second['id']),
        ('waiting-interest-$id', 'waiting-interest-$id'),
      );
      expect(first['link'], 'home');
      expect(_words(first), [
        {
          'from': '2027-01-01T00:00',
          'title': 'Interest on Savings is waiting for approval',
        },
      ]);
      // It opens the panel, as nobody can approve what they can't see.
      expect(_buttons(first), ['interest:interest-$id-2026-12-01:2026-12-31']);
    });

    _test('is like any other once it waits', on: [Reminder.waiting], (
      store,
    ) async {
      final id = await savings(store);
      await _at(DateTime(2027, 1, 1, 8), () async {
        final before = _all(store).first;
        await store.catchUp();
        final first = _all(store).first;
        expect((first['id'], first['at']), (before['id'], before['at']));
        expect(_words(first).single['text'], 'Rs 620');
        final record = 'interest-$id-2026-12-01:2026-12-31';
        expect(_buttons(first), ['approve:$record', 'skip:$record']);
        await store.setHideInReminders(true);
        expect(reminderData(store), isNot(contains('620')));
        await store.approve(store.pending.single.id);
        expect(_ats(store), ['2027-02-01T09:00', '2027-03-01T09:00']);
      });
    });

    _test(
      'not for an empty, archived or switched off account',
      on: [Reminder.waiting],
      (store) async {
        final id = await savings(store);
        await store.saveInterest(id, null);
        expect(_all(store), isEmpty);
        await store.saveInterest(id, Interest(rate: 7300, since: testNow));
        await store.archiveAccount(id);
        expect(_all(store), isEmpty);
        await store.saveInterest(cash, Interest(rate: 7300, since: testNow));
        expect(_all(store), isEmpty);
      },
    );

    _test('asks about a deposit once it has matured', on: [Reminder.waiting], (
      store,
    ) async {
      final id = await savings(store);
      await store.saveInterest(
        id,
        Interest(
          rate: 7300,
          since: testNow,
          term: (start: DateTime(2026, 12, 28), end: DateTime(2027, 1, 28)),
        ),
      );
      final matured = _all(store)
          .firstWhere((n) => '${n['id']}'.contains('matured'));
      expect(matured['at'], '2027-01-28T09:00');
      expect(matured['link'], 'matured:$id');
      expect(_buttons(matured), ['matured:$id']);
      expect(_words(matured).single['title'], 'Savings has matured');
      expect(_words(matured).single['text'], 'Say what happens to the money.');
      await _at(DateTime(2027, 1, 28, 8), () async {
        await store.catchUp();
        _Notice now() =>
            _all(store).firstWhere((n) => '${n['id']}'.contains('matured'));
        expect(
          _words(now()).single['text'],
          'Say what happens to the Rs 100,620.',
        );
        await store.setHideInReminders(true);
        expect(reminderData(store), isNot(contains('620')));
        await store.closeDeposit(id);
        expect(reminderData(store), isNot(contains('matured')));
        await store.reopenDeposit(id);
        await store.archiveAccount(id);
        expect(reminderData(store), isNot(contains('matured')));
      });
    });

    _test('names what arrives of a transfer', on: [Reminder.waiting], (
      store,
    ) async {
      final usd = await dollars(store, rate: null);
      await store.saveRecurring(
        Recurring(
          id: 'move',
          type: EntryType.transfer,
          amount: 50000,
          accountId: cash,
          toAccountId: usd,
          categoryId: food,
          start: DateTime(2026, 12, 29),
        ),
      );
      final first = _all(store).first;
      expect(first['at'], '2026-12-29T09:00');
      expect(
        _words(first).last['title'],
        'Transfer to USD savings is waiting for approval',
      );
      expect(_words(first).last['text'], r'$50 from Cash');
      await store.setOwnRate('USD', 330);
      // It adds itself now.
      expect(_all(store), isEmpty);
    });

    _test('shares a day with other records', on: [Reminder.waiting], (
      store,
    ) async {
      for (final name in ['A', 'B', 'C']) {
        await savings(store, name);
      }
      await store.saveRecurring(
        bill(10, note: 'Rent', asks: true, start: DateTime(2027)),
      );
      final first = _all(store).first;
      expect(
        _words(first).single['title'],
        '4 records are waiting for approval',
      );
      expect(
        _words(first).single['more'],
        'Rent: Rs 10 from Cash\nInterest on A\nInterest on B\nInterest on C',
      );
    });
  });

  group('Backup', () {
    _test('comes past 30 days, and then each week', on: [Reminder.backup], (
      store,
    ) async {
      expect(_all(store), isEmpty);
      await _at(
        DateTime(2026, 12, 1, 22),
        () async => store.backupSaved(await store.makeBackup()),
      );
      final all = _all(store);
      expect(all.map((n) => n['at']).take(3), [
        '2027-01-01T09:00',
        '2027-01-08T09:00',
        '2027-01-15T09:00',
      ]);
      expect(_words(all.first).first['title'], 'Time for a backup');
      expect(_words(all.first)[1]['text'], 'The last one is 32 days old.');
      expect(all.first['every'], 7);
      expect(_buttons(all.first), ['backup']);
      await store.backupSaved(await store.makeBackup());
      expect(_ats(store).first, '2027-01-28T09:00');
    });

    _test('counts from the first record without one', on: [Reminder.backup], (
      store,
    ) async {
      await store.saveEntry(record(1, when: DateTime(2026, 11, 20, 8)));
      await store.saveEntry(record(1));
      // The one of 21 December is past, and the next is a week later.
      expect(_ats(store).take(2), ['2026-12-28T09:00', '2027-01-04T09:00']);
      expect(
        _words(_all(store).first).single['text'],
        'You haven’t made one yet.',
      );
    });
  });

  test('settings that someone wrote into a backup fall back', () async {
    expect(daysFromText('junk'), hasLength(7));
    expect(daysFromText('93'), {3});
    expect(describeDays({1, 2, 3, 4, 5, 6, 7}), 'Every day');
    expect(describeDays({5, 1, 3}), 'Mon, Wed, Fri');
    expect(describeDays({7, 6}), 'Weekends');
    expect(describeDays({1, 2, 3, 4, 5}), 'Weekdays');
  });

  test('the last date so far', () {
    final r = bill(1, start: DateTime(2026, 1, 31));
    expect(r.lastBy(DateTime(2026, 1, 30)), isNull);
    expect(r.lastBy(DateTime(2026, 1, 31)), DateTime(2026, 1, 31));
    expect(r.lastBy(DateTime(2026, 3, 30)), DateTime(2026, 2, 28));
    final ended = bill(1, start: DateTime(2026), end: DateTime(2026, 3, 15));
    expect(ended.lastBy(testNow), DateTime(2026, 3));
    final weekly = bill(
      1,
      start: DateTime(2026),
      repeat: Repeat.week,
      every: 3,
    );
    expect(weekly.lastBy(DateTime(2026, 2, 11)), DateTime(2026, 1, 22));
    expect(weekly.lastBy(DateTime(2026, 2, 12)), DateTime(2026, 2, 12));
  });
}
