import 'package:clock/clock.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/app.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/reminders.dart';
import 'package:magpence/ui/widget_updates.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import 'widgets_test.dart' show tapWidget;

const _channel = MethodChannel('magpence/reminders');

/// Plays the phone, which lets notifications through when [allowed] says so.
class _Phone {
  _Phone({this.allowed = true}) {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call.method);
      if (call.method == 'update') sent.add(call.arguments as String);
      return call.method == 'allowed' ? allowed : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  }

  bool allowed;
  final calls = <String>[];
  final sent = <String>[];
  int get asked => calls.where((c) => c == 'ask').length;
}

/// Fails when the reminders are worked out, while it [isBroken].
class _BrokenStore extends AppStore {
  _BrokenStore(super.db) : super(fetch: (address) => fail('Opened $address'));

  bool isBroken = true;

  @override
  bool remindsOf(Reminder reminder) =>
      isBroken ? throw StateError('broken') : super.remindsOf(reminder);
}

const _blocked = 'Notifications are turned off';

extension on AppDriver {
  Future<void> open() async {
    await tab('Settings');
    await tap('Reminders');
  }

  Future<void> turn(String title) => tap(
    find.ancestor(of: find.text(title), matching: find.byType(SwitchListTile)),
  );

  bool isOn(String title) => tester
      .widget<SwitchListTile>(
        find.ancestor(
          of: find.text(title),
          matching: find.byType(SwitchListTile),
        ),
      )
      .value;

  Future<void> comeBack() async {
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle();
  }
}

void main() {
  group('The page', () {
    appTest('shows the fields of what is on, and asks once', (app) async {
      final phone = _Phone();
      await app.tab('Settings');
      await app.seesIn('Reminders', 'Off');
      await app.tap('Reminders');
      app.doesNotSee('Time');
      expect(phone.asked, 0);
      await app.turn('Record your day');
      expect(phone.asked, 1);
      app
        ..sees('8:00 PM')
        ..sees('Every day')
        ..doesNotSee(_blocked);
      await app.turn('Upcoming bills');
      app
        ..sees('9:00 AM')
        ..sees('1 day before');
      expect(phone.asked, 1);
      await app.back();
      app.sees('2 on');
    });

    appTest('changes the days, the time and when', (app) async {
      _Phone();
      await app.open();
      await app.turn('Record your day');
      await app.tap('Every day');
      await app.tap('Saturday');
      await app.tap('Sunday');
      await app.tap('Done');
      app.sees('Weekdays');
      expect(app.store.reminderDays, {1, 2, 3, 4, 5});
      await app.tap('8:00 PM');
      await app.tap('AM');
      await app.tap('OK');
      app.sees('8:00 AM');
      expect(app.store.reminderTime(Reminder.day), 8 * 60);
      await app.turn('Upcoming bills');
      await app.tap('1 day before');
      await app.tap('3 days before');
      app.sees('3 days before');
      expect(app.store.remindBefore, 3);
    });

    appTest('keeps the last day', (app) async {
      _Phone();
      await app.store.setReminder(Reminder.day, true);
      await app.store.setReminderDays({1});
      await app.open();
      await app.tap('Mon');
      await app.tap('Monday');
      await app.tap('Done');
      expect(app.store.reminderDays, {1});
    });

    appTest('says when the phone blocks them, until it doesn’t', (app) async {
      final phone = _Phone(allowed: false);
      await app.open();
      app.doesNotSee(_blocked);
      await app.turn('Backup');
      app.sees(_blocked);
      expect(app.isOn('Backup'), isTrue);
      await app.tap('Open phone settings');
      expect(phone.calls.last, 'openSettings');
      phone.allowed = true;
      await app.comeBack();
      app.doesNotSee(_blocked);
    });

    appTest('hides the amounts', (app) async {
      _Phone();
      await app.open();
      await app.turn('Hide amounts');
      expect(app.store.hideInReminders, isTrue);
    });

    appTest(
      'fits on a small phone with large text',
      size: const Size(320, 568),
      textScale: 2,
      (app) async {
        _Phone(allowed: false);
        for (final r in Reminder.values) {
          await app.store.setReminder(r, true);
        }
        await app.open();
        await app.tap('Every day');
        await app.tap('Done');
        await app.scrollTo(find.text('Hide amounts'));
      },
    );

    appTest(
      'is there only on Android',
      (app) async {
        await app.tab('Settings');
        await app.scrollTo(find.text('Backup'));
        app.doesNotSee('Reminders');
        debugDefaultTargetPlatformOverride = null;
      },
      before: (_) async =>
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS,
    );
  });

  group('The switch of a bill', () {
    Future<void> form(AppDriver app) async {
      await app.tab('Settings');
      await app.tap('Recurring');
      await app.tap('Add a recurring transaction');
      await app.type('Amount (Rs)', '45000');
      await app.scrollTo(find.text('Remind me'));
    }

    appTest('is on at first, and says when', (app) async {
      _Phone();
      await form(app);
      expect(app.isOn('Remind me'), isTrue);
      app.sees('Upcoming bills is off in Reminders');
      await app.store.setReminder(Reminder.bills, true);
      await app.settle();
      app.sees('1 day before, at 9:00 AM');
      await app.tap('Save');
      expect(app.store.recurring.single.remind, isTrue);
    });

    appTest('is kept', (app) async {
      _Phone();
      await form(app);
      await app.turn('Remind me');
      await app.tap('Save');
      expect(app.store.recurring.single.remind, isFalse);
      await app.tap(
        find.descendant(of: find.byType(ListView), matching: find.text('Food')),
      );
      await app.scrollTo(find.text('Remind me'));
      expect(app.isOn('Remind me'), isFalse);
      await app.scrollTo(find.text('Paused'));
      final order = [
        for (final t in ['Ask me first', 'Remind me', 'Paused'])
          app.tester.getTopLeft(find.text(t)).dy,
      ];
      expect(order, [...order]..sort());
    });

    appTest('is not there for income', (app) async {
      _Phone();
      await app.tab('Settings');
      await app.tap('Recurring');
      await app.tap('Add a recurring transaction');
      await app.tap('Income');
      await app.scrollTo(find.text('Ask me first'));
      app.doesNotSee('Remind me');
    });
  });

  group('A tap', () {
    const approve = 'approve:gym:2026-12-29';
    const skip = 'skip:gym:2026-12-29';
    final gym = bill(
      2500,
      id: 'gym',
      note: 'Gym',
      asks: true,
      start: DateTime(2026, 12, 29),
    );

    appTest('makes the record that it approves, once', (app) async {
      await app.store.saveRecurring(gym);
      expect(app.store.recordOnDate('gym', DateTime(2026, 12, 29)), isNull);
      await withClock(Clock.fixed(DateTime(2026, 12, 29, 10)), () async {
        // The app comes back at the same moment, and does the same.
        await Future.wait([app.store.catchUp(), tapWidget(app, approve)]);
        await app.settle();
        app.sees('Approved');
        expect(app.store.records.single.id, 'gym-2026-12-29');
        expect(app.store.pending, isEmpty);
        await tapWidget(app, approve);
        app.sees('Gym was approved already');
        await tapWidget(app, skip);
        app.sees('Gym was approved already');
        expect(app.store.records, hasLength(1));
        expect(app.store.trash, isEmpty);
      });
    });

    appTest('skips, with Undo, and only once', (app) async {
      await app.store.saveRecurring(gym);
      await withClock(Clock.fixed(DateTime(2026, 12, 29, 10)), () async {
        await tapWidget(app, skip);
        app.sees('Skipped');
        expect(app.store.trash.single.id, 'gym-2026-12-29');
        await tapWidget(app, approve);
        app.sees('Gym was skipped already');
        expect(app.store.records, isEmpty);
        await app.store.restore('gym-2026-12-29');
        await tapWidget(app, skip);
        await app.tap('Undo');
        expect(app.store.pending, hasLength(1));
      });
    });

    appTest('changes nothing for one that is gone or makes no sense', (
      app,
    ) async {
      for (final link in [
        approve,
        'approve',
        'skip:',
        'approve:gym:soon',
        'approve:gym',
        'delete:gym:2026-12-29',
      ]) {
        await tapWidget(app, link);
      }
      app.sees('That record isn’t waiting any more');
      expect(app.store.records, isEmpty);
    });

    appTest('leaves a record that is being typed alone', (app) async {
      await app.store.saveRecurring(gym);
      await withClock(Clock.fixed(DateTime(2026, 12, 29, 10)), () async {
        await app.add();
        await app.keys('75');
        await tapWidget(app, 'backup');
        await tapWidget(app, approve);
        expect(app.store.records, hasLength(1));
        await tapWidget(app, 'income');
        await app.tap('Save');
        final added = app.store.records.firstWhere((e) => e.id.length == 32);
        expect((added.amount, added.type), (75000, EntryType.income));
      });
    });

    appTest('opens its place', (app) async {
      await tapWidget(app, 'income');
      app.sees('Salary');
      await tapWidget(app, 'backup');
      app
        ..sees('Save a backup')
        ..doesNotSee('Salary');
      await tapWidget(app, 'recurring');
      app
        ..sees('Add a recurring transaction')
        ..doesNotSee('Save a backup');
      await tapWidget(app, 'home');
      app.sees('Magpence');
    });
  });

  testWidgets('an error in them never stops the app, nor clears them', (
    tester,
  ) async {
    final phone = _Phone();
    await withClock(Clock.fixed(testNow), () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final store = _BrokenStore(db);
      await store.load();
      await store.setCurrency('LKR');
      // In the order of main.dart.
      final updates = ReminderUpdates(store);
      addTearDown(updates.dispose);
      await tester.pumpWidget(MagpenceApp(store: store));
      await tester.pumpAndSettle();
      final app = AppDriver(tester, store, db)..sees('Settings');
      await app.add();
      await app.keys('75');
      await app.tap('Save');
      await tester.pump(const Duration(seconds: 1));
      expect(store.records.single.amount, 75000);
      await app.comeBack();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      // The phone keeps the ones that it has.
      expect(phone.calls, isEmpty);

      store.isBroken = false;
      await app.comeBack();
      await tester.pump(const Duration(seconds: 1));
      expect(phone.sent, hasLength(1));
    });
  });

  for (final error in [
    PlatformException(code: 'full'),
    StateError('broken'),
    const FormatException(),
  ]) {
    appTest('works on when the phone fails with ${error.runtimeType}', (
      app,
    ) async {
      var calls = 0;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(_channel, (call) async {
        calls++;
        throw error;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
      final updates = ReminderUpdates(app.store);
      addTearDown(updates.dispose);
      await app.store.setReminder(Reminder.day, true);
      await app.tester.pump(const Duration(seconds: 1));
      await app.add();
      await app.keys('75');
      await app.tap('Save');
      await app.tester.pump(const Duration(seconds: 1));
      expect(app.store.records.single.amount, 75000);
      expect(calls, 3);
      // Nothing has changed since, but it is tried again.
      await app.comeBack();
      await app.tester.pump(const Duration(seconds: 1));
      expect(calls, greaterThan(3));
      expect(app.tester.takeException(), isNull);
    });
  }

  appTest('tells the phone about every change', (app) async {
    final phone = _Phone();
    final updates = ReminderUpdates(app.store);
    addTearDown(updates.dispose);
    Future<String> last() async {
      await app.tester.pump(const Duration(seconds: 1));
      return phone.sent.last;
    }

    expect(await last(), '[]');
    await app.store.setReminder(Reminder.day, true);
    expect(await last(), contains('2026-12-28T20:00'));
    final backup = await app.store.makeBackup();
    await app.save([record(10)]);
    expect(await last(), isNot(contains('2026-12-28T20:00')));
    await app.store.setReminder(Reminder.day, false);
    expect(await last(), '[]');
    await app.store.restoreBackup(backup, fromFile: true);
    expect(await last(), contains('2026-12-28T20:00'));
  });
}
