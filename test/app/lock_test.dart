import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/app.dart';
import 'package:magpence/data/backup.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/interest.dart';
import 'package:magpence/ui/app_lock.dart';
import 'package:magpence/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/files.dart';
import '../support/lock.dart';

const _locked = 'Magpence is locked';
const _soon = Duration(seconds: 30);
const _later = Duration(minutes: 2);

late FakeLock _phone;

/// A test of an app in which the lock is on, and one record is saved.
void lockTest(
  String description,
  Future<void> Function(AppDriver app) body, {
  String? opened,
  String? answer = 'cancelled',
  Future<void> Function(AppStore store)? before,
  Size size = const Size(390, 844),
  double textScale = 1,
}) => appTest(
  description,
  body,
  size: size,
  textScale: textScale,
  before: (store) async {
    _phone = FakeLock(opened: opened)..answer = answer;
    await store.saveEntry(record(4321, note: 'Secret dinner'));
    await store.setAppLock(true);
    await before?.call(store);
  },
);

extension on AppDriver {
  /// The record that was added in the test.
  Entry get saved =>
      store.entries.singleWhere((e) => e.note != 'Secret dinner');

  Future<void> unlock() async {
    _phone.answer = 'passed';
    await tap('Unlock');
    doesNotSee(_locked);
  }

  Future<void> leave(
    Duration away, {
    String? errand,
    String? tapping,
    bool blinks = false,
    void Function()? whileAway,
    void Function()? shown,
  }) => _phone.leave(
    tester,
    away,
    errand: errand,
    tapping: tapping,
    blinks: blinks,
    whileAway: whileAway,
    shown: shown,
  );

  Future<void> pressBack() async {
    await tester.binding.handlePopRoute();
    await settle();
  }

  /// Nothing of the app can be seen, nor heard with a screen reader.
  void seesOnlyTheLock() {
    sees(_locked);
    expect(find.textContaining('4,321'), findsNothing);
    expect(find.text('Settings'), findsNothing);
    expect(find.byType(TextField), findsNothing);
    final said = tester.semantics
        .simulatedAccessibilityTraversal()
        .map((n) => n.label)
        .where((l) => l.isNotEmpty);
    expect(said, ['Magpence logo', _locked, 'Unlock']);
  }
}

void main() {
  group('A cold start', () {
    // The first frame is drawn by pumpWidget, before the phone has answered.
    testWidgets(
      'shows the lock in the very first frame',
      (tester) => withClock(Clock.fixed(testNow), () async {
        final phone = FakeLock()..answer = null;
        final store = await newStore();
        await store.setCurrency('LKR');
        await store.saveEntry(record(4321));
        await store.setAppLock(true);
        await tester.pumpWidget(MagpenceApp(store: store));
        expect(find.text(_locked), findsOneWidget);
        expect(find.textContaining('4,321'), findsNothing);
        expect(find.text('Settings'), findsNothing);
        await tester.pumpAndSettle();
        expect(phone.asked, ['Unlock Magpence']);
        phone.finish('passed');
        await tester.pumpAndSettle();
        expect(find.text(_locked), findsNothing);
        expect(find.textContaining('4,321'), findsWidgets);
      }),
    );

    lockTest('asks once, and again only with the button', (app) async {
      expect(_phone.asked, hasLength(1));
      app.seesOnlyTheLock();
      await app.tap('Unlock');
      expect(_phone.asked, hasLength(2));
      app.seesOnlyTheLock();
      await app.unlock();
      expect(find.textContaining('4,321'), findsWidgets);
    });

    lockTest(
      'opens when the phone has no screen lock any more',
      answer: 'none',
      (app) async {
        app.doesNotSee(_locked);
        expect(app.store.appLock, isFalse);
        expect(find.textContaining('App lock was turned off'), findsOneWidget);
      },
    );

    appTest('asks for nothing with the lock off', (app) async {
      expect(_phone.asked, isEmpty);
      app.doesNotSee(_locked);
      await app.leave(const Duration(days: 1));
      app.doesNotSee(_locked);
      expect(_phone.asked, isEmpty);
      expect(_phone.protected['on'], isFalse);
      expect(_phone.protected['isCovered'], isFalse);
    }, before: (_) async => _phone = FakeLock());
  });

  group('Coming back', () {
    lockTest('locks only after the time', answer: 'passed', (app) async {
      await app.leave(const Duration(seconds: 59));
      app.doesNotSee(_locked);
      _phone.answer = 'cancelled';
      await app.leave(
        const Duration(minutes: 1),
        shown: () => app.seesOnlyTheLock(),
      );
      app.seesOnlyTheLock();
      expect(_phone.asked, hasLength(2));
    });

    lockTest('keeps to the time that was picked', answer: 'passed', (
      app,
    ) async {
      await app.store.setLockAfter(15);
      await app.leave(const Duration(minutes: 14));
      app.doesNotSee(_locked);
      await app.store.setLockAfter(0);
      _phone.answer = 'cancelled';
      await app.leave(const Duration(milliseconds: 1));
      app.sees(_locked);
    });

    lockTest('asks again each time the lock appears', (app) async {
      await app.leave(_soon);
      expect(_phone.asked, hasLength(2));
    });

    lockTest('its own prompt never locks it or asks again', (app) async {
      // On Android 10 and older the prompt is a screen on top of the app.
      await app.leave(_soon, errand: 'prompt');
      expect(_phone.asked, hasLength(1));
      await app.unlock();
      await app.store.setLockAfter(0);
      await app.leave(_soon, errand: 'prompt');
      app.doesNotSee(_locked);
      // It was left open while the person went away.
      _phone.answer = 'cancelled';
      await app.leave(_later, errand: 'prompt');
      app.sees(_locked);
    });

    lockTest('goes on where the person was', answer: 'passed', (app) async {
      await app.add();
      await app.keys('75');
      await app.type('Note', 'Half a note');
      await app.tap(find.text('Category'));
      app.sees('Choose a category');
      _phone.answer = 'cancelled';
      await app.leave(_later);
      app.seesOnlyTheLock();
      // The keyboard has nothing to type into.
      expect(app.tester.testTextInput.isVisible, isFalse);
      for (final key in [LogicalKeyboardKey.tab, LogicalKeyboardKey.escape]) {
        await app.tester.sendKeyEvent(key);
        await app.settle();
      }
      await app.pressBack();
      await _phone.goBack(app.tester);
      app.seesOnlyTheLock();
      expect(_phone.left, [null, null]);
      await app.unlock();
      app.sees('Choose a category');
      await app.tap('Transport');
      app.sees('Half a note');
      await app.type('Note', 'A whole note');
      await app.tap('Save');
      expect(app.saved.amount, 75000);
      expect(app.saved.categoryId, transport);
    });

    lockTest('covers a message with Undo', answer: 'passed', (app) async {
      await app.add();
      await app.keys('9');
      await app.tap('Save');
      app.sees('Undo');
      _phone.answer = 'cancelled';
      await app.leave(_later);
      app.seesOnlyTheLock();
      app.doesNotSee('Undo');
    });

    lockTest('leaves back alone once it is unlocked', answer: 'passed', (
      app,
    ) async {
      expect(_phone.protected['isCovered'], isFalse);
      await app.tab('Settings');
      await app.tap('Tags');
      await app.pressBack();
      app.sees('Settings');
      expect(_phone.left, isEmpty);
    });
  });

  group('Picking a file', () {
    lockTest('neither locks the app nor loses the file', answer: 'passed', (
      app,
    ) async {
      final files = FakeFiles(app.tester);
      final backup = await app.store.makeBackup();
      files.hold('backup.json', backup.toText());
      await app.store.setLockAfter(0);
      await app.tab('Settings');
      await app.tap('Backup');
      await app.leave(const Duration(seconds: 119), errand: 'picker');
      app.doesNotSee(_locked);
      // A longer time that the person picked counts for this too.
      await app.store.setLockAfter(5);
      await app.leave(const Duration(minutes: 4), errand: 'picker');
      app.doesNotSee(_locked);
      await app.tap('Restore a backup');
      app.sees('In this backup');
    });

    lockTest('keeps the file when the picker was left open', answer: 'passed', (
      app,
    ) async {
      final files = FakeFiles(app.tester);
      files.hold('backup.json', (await app.store.makeBackup()).toText());
      await app.tab('Settings');
      await app.tap('Backup');
      _phone.answer = 'cancelled';
      final restore = app.tester
          .widget<OutlinedButton>(
            find.widgetWithText(OutlinedButton, 'Restore a backup'),
          )
          .onPressed!;
      await app.leave(
        const Duration(minutes: 2),
        errand: 'picker',
        whileAway: restore,
      );
      app.seesOnlyTheLock();
      await app.unlock();
      app.sees('In this backup');
    });
  });

  group('A widget', () {
    lockTest(
      'opens the Add screen without the lock',
      opened: 'add:$transport',
      (app) async {
        app
          ..doesNotSee(_locked)
          ..sees('Transport');
        expect(_phone.asked, isEmpty);
        expect(_phone.protected['isCovered'], isTrue);

        // No balance, and no way from here into the app.
        await app.tap('Cash');
        app.sees('Choose an account');
        expect(
          find.descendant(
            of: find.byType(Dialog),
            matching: find.textContaining('Rs'),
          ),
          findsNothing,
        );
        await app.pressBack();
        app.doesNotSee('Choose an account');

        await app.tap('Save');
        app.sees('Enter an amount above zero');
        await app.tester.pump(const Duration(seconds: 6));
        await app.settle();
        await app.keys('50');
        await app.tap('Save');
        app.seesOnlyTheLock();
        expect(_phone.left, ['Saved']);
        expect(_phone.asked, isEmpty);
        expect(app.store.entries, hasLength(2));
        expect(app.saved.categoryId, transport);

        await app.leave(_soon);
        expect(_phone.asked, hasLength(1));
        await app.unlock();
        app.doesNotSee('Undo');
      },
    );

    lockTest(
      'says nothing about the budget',
      opened: 'add',
      before: (s) async {
        await s.saveBudget(budgetOf(100));
      },
      (app) async {
        await app.keys('5000');
        await app.tap('Save');
        app.seesOnlyTheLock();
        expect(_phone.left, ['Saved']);
      },
    );

    lockTest('goes back to the lock when nothing is saved', opened: 'add', (
      app,
    ) async {
      await app.button('Close');
      app.seesOnlyTheLock();
      expect(_phone.left, [null]);
      await app.leave(_soon, tapping: 'add');
      app.sees('Add transaction');
      await _phone.goBack(app.tester);
      app.seesOnlyTheLock();
      expect(app.store.entries, hasLength(1));
    });

    lockTest(
      'hides balances when money is moved to a separate account',
      opened: 'add',
      before: (s) async => dollars(s),
      (app) async {
        await app.keys('330');
        await app.tap('Transfer');
        await app.tap(find.textContaining('To account'));
        expect(find.textContaining('1,605'), findsNothing);
        await app.tap('USD savings');
        app.sees('Move money');
        await app.tap(find.text('From'));
        expect(find.textContaining('4,321'), findsNothing);
        await app.pressBack();
        // Nor the rate that is known, or an amount worked out with it.
        app.sees('330');
        expect(find.textContaining('You pay'), findsNothing);
        final arrives = app.field('Received (\$)');
        expect(app.tester.widget<TextField>(arrives).controller!.text, isEmpty);
        await app.tester.enterText(arrives, '1');
        await app.settle();
        await app.tap('Save');
        app.seesOnlyTheLock();
        expect(_phone.left, ['Saved']);
        expect(app.store.records, hasLength(2));
      },
    );

    lockTest(
      'unlocks first when that is off',
      opened: 'add',
      before: (s) {
        return s.setAddWithoutUnlocking(false);
      },
      (app) async {
        app.seesOnlyTheLock();
        expect(_phone.asked, hasLength(1));
        await app.unlock();
        app.sees('Add transaction');
        await app.button('Close');
        app.sees('Settings');
      },
    );

    lockTest('unlocks before it opens the budget', opened: 'budget', (
      app,
    ) async {
      app.seesOnlyTheLock();
      await app.unlock();
      app.sees('Budget');
      await app.back();
      app.sees('Settings');
    });

    lockTest('forgets what was tapped long before', opened: 'budget', (
      app,
    ) async {
      await app.leave(_soon);
      await app.unlock();
      app.sees('Settings');
    });

    lockTest('adds nothing beside a record that is typed', answer: 'passed', (
      app,
    ) async {
      await app.add();
      await app.keys('75');
      _phone.answer = 'cancelled';
      await app.leave(_later, tapping: 'add:$transport');
      app.seesOnlyTheLock();
      app.doesNotSee('Rs 75');
      await app.unlock();
      app
        ..sees('Rs 75')
        ..sees('Transport');
      await app.tap('Save');
      app.sees('Settings');
    });

    lockTest('leaves other screens as they were', answer: 'passed', (
      app,
    ) async {
      await app.tab('Settings');
      await app.tap('Tags');
      await app.leave(_later, tapping: 'add');
      app.sees('Add transaction');
      await app.keys('5');
      await app.tap('Save');
      await app.unlock();
      app.sees('Tags');
    });

    lockTest('locks what was typed after the time too', opened: 'add', (
      app,
    ) async {
      await app.keys('64');
      await app.leave(_soon);
      app.sees('Rs 64');
      await app.leave(_later);
      app.seesOnlyTheLock();
      await app.leave(_soon, tapping: 'add:$transport');
      app.seesOnlyTheLock();
      await app.unlock();
      app
        ..sees('Rs 64')
        ..sees('Transport');
      await app.tap('Save');
      app
        ..sees('Settings')
        ..sees('Saved');
      expect(app.saved.amount, 64000);
      expect(_phone.left, isEmpty);
    });
  });

  group('The settings', () {
    Future<void> open(AppDriver app) async {
      await app.tab('Settings');
      await app.tap('App lock');
    }

    Finder lockSwitch() => find.widgetWithText(SwitchListTile, 'App lock');

    appTest('turn it on after the prompt', (app) async {
      await open(app);
      app.doesNotSee('Lock after');
      await app.tap(lockSwitch());
      expect(app.store.appLock, isFalse);
      _phone.answer = 'passed';
      await app.tap(lockSwitch());
      expect(app.store.appLock, isTrue);
      expect(app.store.hideOnWidgets, isTrue);
      expect(_phone.protected['on'], isTrue);
      expect(_phone.protected['hidesRecents'], isTrue);
      app.sees('1 minute away from Magpence');
      await app.tap('Lock after');
      await app.tap('Right away');
      expect(app.store.lockAfter, 0);
      await app.tap('Hide in recent apps');
      expect(_phone.protected['hidesRecents'], isFalse);
      await app.tap('Hide amounts on widgets');
      expect(app.store.hideOnWidgets, isFalse);
      await app.tap('Add without unlocking');
      expect(app.store.addWithoutUnlocking, isFalse);
      await app.back();
      app.sees('On, right away');

      // Off takes the prompt too.
      await app.tap('App lock');
      _phone.answer = 'cancelled';
      await app.tap(lockSwitch());
      expect(app.store.appLock, isTrue);
      _phone.answer = 'passed';
      await app.tap(lockSwitch());
      expect(app.store.appLock, isFalse);
      expect(_phone.protected['on'], isFalse);
    }, before: (_) async => _phone = FakeLock());

    appTest('say so when the phone has no screen lock', (app) async {
      _phone.answer = 'none';
      await open(app);
      await app.tap(lockSwitch());
      expect(app.store.appLock, isFalse);
      app.sees('Your phone has no screen lock');
      await app.tap('Open settings');
      expect(_phone.openedSettings, 1);
    }, before: (_) async => _phone = FakeLock());

    lockTest('say what hiding does on older phones', answer: 'passed', (
      app,
    ) async {
      _phone.stopsScreenshots = true;
      await open(app);
      expect(find.textContaining('stops screenshots'), findsOneWidget);
    });

    lockTest(
      'fit on a small phone with the largest text',
      answer: 'passed',
      size: const Size(320, 568),
      textScale: 2,
      (app) async {
        _phone.stopsScreenshots = true;
        await open(app);
        await app.tap('Lock after');
        await app.tap('15 minutes');
        expect(app.store.lockAfter, 15);
        await app.scrollTo(find.textContaining('The lock covers the app'));
      },
    );

    lockTest(
      'stay out of backups, and a restore keeps them',
      answer: 'passed',
      (app) async {
        final store = app.store;
        await store.setLockAfter(5);
        await store.setAddWithoutUnlocking(false);
        final backup = await store.makeBackup();
        for (final key in lockKeys) {
          expect(backup.toText(), isNot(contains('"$key"')));
        }
        // Not even one that somebody wrote into the file.
        final file = jsonDecode(backup.toText()) as Map<String, Object?>;
        ((file['tables']! as Map)['settings'] as List).add({
          'key': appLockKey,
          'value': 'off',
        });
        await store.restoreBackup(
          store.readBackup(jsonEncode(file)),
          fromFile: true,
        );
        expect(store.appLock, isTrue);
        expect(store.lockAfter, 5);
        expect(store.addWithoutUnlocking, isFalse);

        await store.setAppLock(false);
        await store.restoreBackup(backup, fromFile: true);
        expect(store.appLock, isFalse);
      },
    );

    lockTest(
      'turning it on hides the amounts in reminders, until changed back',
      answer: 'passed',
      (app) async {
        final store = app.store;
        expect(store.hideInReminders, isTrue);
        await store.setHideInReminders(false);
        await store.setLockAfter(5);
        expect(store.hideInReminders, isFalse);
        await store.setAppLock(false);
        expect(store.hideInReminders, isFalse);
        await store.setAppLock(true);
        expect(store.hideInReminders, isTrue);
      },
    );

    lockTest(
      'are there only on Android',
      answer: 'passed',
      (app) async {
        await app.tab('Settings');
        await app.scrollTo(find.text('Backup'));
        app.doesNotSee('App lock');
        debugDefaultTargetPlatformOverride = null;
      },
      before: (_) async =>
          debugDefaultTargetPlatformOverride = TargetPlatform.iOS,
    );
  });

  group('A reminder', () {
    Future<void> gym(AppStore store) =>
        store.saveRecurring(bill(2500, id: 'gym', note: 'Gym', asks: true));
    const id = 'gym-2026-12-28';
    const approve = 'approve:gym:2026-12-28';
    const skip = 'skip:gym:2026-12-28';
    bool waits(AppDriver app) =>
        app.store.pending.any((e) => e.id == id) &&
        app.store.trash.isEmpty &&
        !app.store.records.any((e) => e.id == id);

    lockTest(
      'approves only once unlocked, with Undo',
      opened: approve,
      answer: null,
      before: gym,
      (app) async {
        app.seesOnlyTheLock();
        expect(waits(app), isTrue);
        _phone.finish('passed');
        await app.settle();
        expect(waits(app), isFalse);
        expect(app.store.records.any((e) => e.id == id), isTrue);
        app.sees('Approved');
        await app.tap('Undo');
        expect(waits(app), isTrue);
      },
    );

    lockTest(
      'changes nothing when the unlock is cancelled, nor after it',
      opened: approve,
      before: gym,
      (app) async {
        expect(_phone.asked, hasLength(1));
        app.seesOnlyTheLock();
        expect(waits(app), isTrue);
        await app.unlock();
        expect(waits(app), isTrue);
        app.doesNotSee('Approved');
      },
    );

    lockTest(
      'skips when the app locked in the meantime',
      answer: 'passed',
      before: gym,
      (app) async {
        _phone.answer = 'cancelled';
        await app.leave(_later, tapping: skip);
        app.seesOnlyTheLock();
        expect(waits(app), isTrue);
        _phone.answer = 'passed';
        await app.leave(_later, tapping: skip);
        app
          ..doesNotSee(_locked)
          ..sees('Skipped');
        expect(app.store.trash.single.id, id);
      },
    );

    // Android stops and starts the app again as its own lock screen goes away.
    lockTest(
      'is not forgotten when the phone was locked too',
      answer: 'passed',
      before: gym,
      (app) async {
        await app.leave(_later, tapping: skip, blinks: true);
        app.sees('Skipped');
        expect(app.store.trash.single.id, id);
      },
    );

    lockTest(
      'acts at once while the app is not due to lock',
      answer: 'passed',
      before: gym,
      (app) async {
        await app.leave(_soon, tapping: approve);
        expect(_phone.asked, hasLength(1));
        app.sees('Approved');
      },
    );

    for (final (link, says) in [
      (approve, 'Not approved. Finish this record first.'),
      (skip, 'Not skipped. Finish this record first.'),
    ]) {
      lockTest(
        'says so when a record that is typed is in the way: $says',
        opened: 'add',
        before: gym,
        (app) async {
          await app.keys('64');
          await app.leave(_soon, tapping: link);
          // Nothing is said before the unlock.
          app
            ..seesOnlyTheLock()
            ..doesNotSee(says);
          _phone.answer = 'passed';
          await app.leave(_soon, tapping: link);
          app
            ..sees('Rs 64')
            ..sees(says);
          expect(waits(app), isTrue);
          await app.tester.pump(const Duration(seconds: 6));
          await app.settle();
          app.doesNotSee(says);

          // The same while the app is unlocked, and Save stays in reach.
          await app.leave(_soon, tapping: link);
          app.sees(says);
          await app.tester.tap(find.text('Save'));
          await app.settle();
          app.sees('Saved');
          expect(app.saved.amount, 64000);
          await app.leave(_soon);
          expect(waits(app), isTrue);

          await app.leave(_soon, tapping: link);
          expect(waits(app), isFalse);
        },
      );
    }

    lockTest(
      'says so too when interest can’t be opened',
      opened: 'add',
      before: (store) async {
        await store.saveAccount(
          name: 'Savings',
          icon: 'bank',
          openingBalance: 100000000,
        );
        final id = store.accounts.last.id;
        await store.saveInterest(id, Interest(rate: 7000, since: testNow));
      },
      (app) async {
        final id = app.store.accounts.last.id;
        final link = 'interest:interest-$id-2026-12-01:2026-12-31';
        const says = 'Not opened. Finish this record first.';
        await withClock(Clock.fixed(DateTime(2027, 1, 1, 9)), () async {
          await app.keys('64');
          await app.leave(_soon, tapping: link);
          app
            ..seesOnlyTheLock()
            ..doesNotSee(says);
          _phone.answer = 'passed';
          for (var i = 0; i < 2; i++) {
            await app.leave(_soon, tapping: link);
            app
              ..sees('Rs 64')
              ..sees(says)
              ..doesNotSee('Interest on Savings');
          }
          await app.tester.tap(find.text('Save'));
          await app.settle();
          expect(app.saved.amount, 64000);
          await app.leave(_soon, tapping: link);
          app.sees('Interest on Savings');
          expect(app.store.pending, hasLength(1));
        });
      },
    );

    lockTest('adds income without unlocking', opened: 'income', (app) async {
      expect(_phone.asked, isEmpty);
      app
        ..doesNotSee(_locked)
        ..sees('Salary');
      await app.keys('80');
      await app.tap('Save');
      expect(app.saved.type, EntryType.income);
      expect(app.saved.amount, 80000);
      expect(_phone.left, ['Saved']);
      app.seesOnlyTheLock();
    });

    lockTest(
      'asks first to add income when that is set',
      opened: 'income',
      before: (s) => s.setAddWithoutUnlocking(false),
      (app) async {
        app.seesOnlyTheLock();
        await app.unlock();
        app.sees('Salary');
      },
    );

    for (final (link, title) in [
      ('backup', 'Save a backup'),
      ('recurring', 'Add a recurring transaction'),
      ('home', 'Arrange Home'),
    ]) {
      lockTest('opens $link only once unlocked', opened: link, (app) async {
        app.seesOnlyTheLock();
        await app.unlock();
        await app.scrollTo(find.text(title));
      });
    }
  });

  for (final theme in palettes.keys) {
    for (final brightness in ['light', 'dark']) {
      lockTest(
        'the lock screen fits in $theme, $brightness',
        size: const Size(320, 480),
        textScale: 2,
        before: (s) async {
          await s.setTheme(theme);
          await s.setBrightness(brightness);
        },
        (app) async {
          app.seesOnlyTheLock();
          final (light, dark) = palettes[theme]!;
          final box = find.descendant(
            of: find.byType(LockScreen),
            matching: find.byType(Material),
          );
          expect(
            app.tester.widget<Material>(box.first).color,
            (brightness == 'dark' ? dark : light).bg,
          );
        },
      );
    }
  }
}
