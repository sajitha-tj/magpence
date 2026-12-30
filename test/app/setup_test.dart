import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/ui/about_screen.dart';
import 'package:magpence/ui/theme.dart';
import 'package:magpence/ui/widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

/// Accounts, categories, tags, the currency, the themes and the trash.
void main() {
  group('first opening', () {
    const first = 'Know what’s\nsafe to spend.';
    const titles = [
      first,
      'See where\nit goes.',
      'Your bills,\nremembered.',
      'It’s yours\nalone.',
      'Ready when\nyou are.',
    ];
    const start = 'Start using Magpence';
    const question = 'Which currency do you use?';

    appTest('shows the pages, and then asks for the currency', currency: null, (
      app,
    ) async {
      for (final title in titles.take(4)) {
        app.sees(title);
        app.sees('Skip');
        app.doesNotSee(start);
        await app.button('Next page');
      }
      app.sees(titles.last);
      app.doesNotSee('Skip');
      expect(find.byTooltip('Next page'), findsNothing);
      await app.tap(start);
      app.sees(question);
      app.sees('LKR, from your phone’s region');
      expect(app.store.isSetUp, isFalse);
      await app.tap('Confirm Sri Lankan rupee');
      expect(app.store.currency.code, 'LKR');
      app.doesNotSee(question);
      await app.seesIn('This month', 'Rs 0');
    });

    appTest(
      'Skip goes to the last page, not past the question',
      currency: null,
      (app) async {
        await app.tap('Skip');
        app.sees(titles.last);
        app.doesNotSee(question);
        app.sees(start);
      },
    );

    appTest('swiping goes both ways, and stops before the question', (
      app,
    ) async {
      Future<void> swipe(double by) async {
        await app.tester.drag(find.byType(PageView), Offset(by, 0));
        await app.settle();
      }

      for (final title in titles) {
        app.sees(title);
        await swipe(-300);
      }
      app.sees(titles.last);
      app.doesNotSee(question);
      await swipe(300);
      app.sees(titles[3]);
      app.sees('Skip');
      await app.button('Next page');
      app.sees(titles.last);
    }, currency: null);

    appTest('a tap anywhere turns the page, but does not start', (app) async {
      // On the headline, the picture and an empty edge.
      const places = [
        Offset(100, 130),
        Offset(100, 600),
        Offset(385, 400),
        Offset(10, 830),
      ];
      for (final (i, place) in places.indexed) {
        app.sees(titles[i]);
        await app.tester.tapAt(place);
        await app.settle();
      }
      for (final place in places) {
        await app.tester.tapAt(place);
        await app.settle();
      }
      app.sees(titles.last);
      app.doesNotSee(question);
    }, currency: null);

    for (final gap in [0, 50, 100, 200, 300]) {
      appTest('a double tap turns one page, $gap ms apart', (app) async {
        for (final title in titles.skip(1)) {
          // Where the last page has its button.
          const place = Offset(195, 770);
          await app.tester.tapAt(place);
          await app.tester.pump();
          await app.tester.pump(Duration(milliseconds: gap));
          await app.tester.tapAt(place);
          await app.settle();
          app.sees(title);
        }
        app.doesNotSee(question);
      }, currency: null);
    }

    appTest('the back button goes back one page', currency: null, (app) async {
      Future<void> back() async {
        await app.tester.binding.handlePopRoute();
        await app.settle();
      }

      await app.tap('Skip');
      await app.tap(start);
      await back();
      app.doesNotSee(question);
      app.sees(titles.last);
      await app.tap(start);
      await app.button('Back');
      app.sees(titles.last);
      for (final title in titles.reversed.skip(1)) {
        await back();
        app.sees(title);
      }
      expect(app.store.isSetUp, isFalse);
    });

    appTest('the ring fills up, and stretches into the last button', (
      app,
    ) async {
      double wide() => app.tester
          .getSize(
            find
                .descendant(
                  of: find.byType(AnimatedContainer),
                  matching: find.byType(InkWell),
                )
                .last,
          )
          .width;
      for (var page = 1; page <= 4; page++) {
        expect(
          app.tester.getSemantics(find.byTooltip('Next page')),
          isSemantics(value: 'Page $page of 5', isButton: true),
        );
        final ring = app.tester.widget<TweenAnimationBuilder<double>>(
          find.byType(TweenAnimationBuilder<double>),
        );
        expect(ring.tween.end, page / 5);
        expect(wide(), 60);
        await app.button('Next page');
      }
      expect(wide(), 390 - 48 - 16);
      final label = app.tester.getCenter(find.text(start));
      expect(label, app.tester.getCenter(find.byType(AnimatedContainer)));
      // Only as tall as its words, so they are in the middle too.
      expect(app.tester.getSize(find.text(start)).height, lessThan(50));
    }, currency: null);

    appTest('turns the page at once when animations are off', currency: null, (
      app,
    ) async {
      app.tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      await app.settle();
      for (final title in titles.skip(1)) {
        await app.tester.tap(find.byTooltip('Next page'));
        await app.tester.pump();
        await app.tester.pump(const Duration(milliseconds: 400));
        app.sees(title);
        expect(
          app.tester.getTopLeft(find.text(title)).dx,
          inInclusiveRange(0, 60),
        );
      }
      app.sees(start);
    });

    appTest('is not shown to someone who has a currency', (app) async {
      app.doesNotSee(first);
      app.sees('This month');
    });

    appTest('finds another currency', currency: null, (app) async {
      await app.tap('Skip');
      await app.tap(start);
      app.sees('Afghan afghani');
      await app.type('Search currencies', 'yen');
      app.doesNotSee('Afghan afghani');
      await app.tap('Japanese yen');
      // In its row, and large at the top.
      expect(find.text('¥'), findsNWidgets(2));
      await app.tap('Confirm Japanese yen');
      expect(app.store.currency.code, 'JPY');
    });

    appTest('finds a currency by its code', currency: null, (app) async {
      await app.tap('Skip');
      await app.tap(start);
      // Its symbol is kr, so only the code can match.
      await app.type('Search currencies', 'sek');
      await app.tap('Swedish krona');
      await app.tap('Confirm Swedish krona');
      expect(app.store.currency.code, 'SEK');
    });
  });

  group('accounts', () {
    appTest('are added with an opening balance', (app) async {
      await app.accounts();
      await app.tap('Add an account');
      await app.type('Name', ' Bank ');
      await app.type('Opening balance (Rs)', '-1,000.50');
      await app.tap('Save');
      final bank = app.store.accounts.last;
      expect(bank.name, 'Bank');
      expect(bank.openingBalance, -1000500);
      expect(find.text('−Rs 1,000.50'), findsNWidgets(2));
    });

    appTest('need a name of their own and a real number', (app) async {
      await app.accounts();
      await app.tap('Add an account');
      await app.type('Opening balance (Rs)', '12x');
      await app.tap('Save');
      app.sees('Give the account a name');
      app.sees('Enter a number, like 1250.50');
      await app.type('Name', 'cash');
      await app.tap('Save');
      app.sees('You already have an account with this name');
      expect(app.store.accounts, hasLength(1));
    });

    appTest('are removed when unused, and archived when used', (app) async {
      await app.store.saveAccount(
        name: 'Unused',
        icon: 'bank',
        openingBalance: 0,
      );
      await app.store.saveAccount(
        name: 'Used',
        icon: 'bank',
        openingBalance: 0,
      );
      final used = app.store.accounts.last.id;
      await app.save([record(10, account: used)]);
      await app.accounts();

      await app.tap('Unused');
      app.doesNotSee('Archive and keep its records');
      await app.doubleTap('Remove account');
      app.sees('Total balance');
      app.doesNotSee('Unused');

      await app.tap('Used');
      app.doesNotSee('Remove account');
      await app.doubleTap('Archive and keep its records');
      app.sees('Archived');
      expect(app.store.account(used)!.archived, isTrue);
      expect(app.store.entries, hasLength(1));

      await app.tap('Used');
      await app.doubleTap('Use this account again');
      app.sees('Total balance');
      expect(app.store.account(used)!.archived, isFalse);
    });

    appTest('keep their opening balance and records when renamed', (app) async {
      final bank = await app.addAccount('Bank', opening: 1250.5);
      await app.save([record(50.5, account: bank)]);
      await app.accounts();
      await app.tap('Bank');
      await app.type('Name', 'Savings');
      await app.tap(find.bySemanticsLabel('shield icon'));
      await app.tap('Save');
      final account = app.store.account(bank)!;
      expect(account.name, 'Savings');
      expect(account.icon, 'shield');
      expect(account.openingBalance, 1250500);
      expect(app.store.balanceOf(bank), 1200000);
    });

    appTest('can be saved without a change, but not take another name', (
      app,
    ) async {
      final bank = await app.addAccount('Bank');
      await app.accounts();
      await app.tap('Bank');
      await app.tap('Save');
      app.doesNotSee('Edit account');
      await app.tap('Bank');
      await app.type('Name', 'CASH');
      await app.tap('Save');
      app.sees('You already have an account with this name');
      expect(app.store.account(bank)!.name, 'Bank');
    });

    appTest('keep an opening balance the currency cannot show in full', (
      app,
    ) async {
      final bank = await app.addAccount('Bank', opening: 12.5);
      await app.store.setCurrency('JPY');
      await app.accounts();
      await app.tap('Bank');
      await app.type('Name', 'Savings');
      await app.tap('Save');
      expect(app.store.account(bank)!.name, 'Savings');
      expect(app.store.account(bank)!.openingBalance, 12500);
    });

    appTest('lose the opening balance when it is cleared', (app) async {
      final bank = await app.addAccount('Bank', opening: 100);
      await app.accounts();
      await app.tap('Bank');
      await app.type('Opening balance (Rs)', '');
      await app.tap('Save');
      expect(app.store.account(bank)!.openingBalance, 0);
    });

    appTest('a double tap on Save adds one', (app) async {
      await app.accounts();
      await app.tap('Add an account');
      await app.type('Name', 'Bank');
      await app.doubleTap('Save');
      expect(app.store.accounts, hasLength(2));
      app.sees('Total balance');
    });

    appTest('are held and dragged into another order', (app) async {
      await app.addAccount('Bank');
      await app.addAccount('Card');
      await app.accounts();
      app.sees('Hold an account to move it.');
      List<String> shown() => ['Cash', 'Bank', 'Card']
        ..sort(
          (a, b) => app.tester
              .getCenter(find.text(a))
              .dy
              .compareTo(app.tester.getCenter(find.text(b)).dy),
        );
      final drag = await app.tester.startGesture(
        app.tester.getCenter(find.text('Cash')),
      );
      final lifted = find.ancestor(
        of: find.text('Cash'),
        matching: find.byWidgetPredicate(
          (w) => w is Material && w.elevation == 8,
        ),
      );
      await app.tester.pump(const Duration(milliseconds: 300));
      expect(lifted, findsNothing);
      await app.tester.pump(const Duration(milliseconds: 300));
      await app.tester.pump(const Duration(milliseconds: 300));
      expect(lifted, findsOneWidget);
      for (var i = 0; i < 10; i++) {
        await drag.moveBy(const Offset(0, 13));
        await app.tester.pump(const Duration(milliseconds: 50));
      }
      // It doesn't jump back while the order is saved, however long that takes.
      final busy = Completer<void>();
      unawaited(app.db.transaction(() => busy.future));
      await drag.up();
      const order = ['Bank', 'Card', 'Cash'];
      for (var i = 0; i < 60; i++) {
        await app.tester.pump(const Duration(milliseconds: 10));
        expect(shown(), order, reason: 'frame $i');
      }
      expect(app.store.accounts.first.name, 'Cash');
      busy.complete();
      await app.settle();
      expect(lifted, findsNothing);
      app.doesNotSee('Edit account');
      expect([for (final a in app.store.accounts) a.name], order);

      // The card on Home follows, a new record starts with the first account,
      // and so does the choice.
      await app.back();
      await app.tab('Home');
      await app.scrollTo(find.text('Bank'));
      expect(shown(), order);
      await app.add();
      await app.tap('Bank');
      final heights = [
        for (final name in order) app.tester.getCenter(find.text(name).last).dy,
      ];
      expect(heights, [...heights]..sort());
    });

    appTest('are moved with a screen reader', (app) async {
      await app.addAccount('Bank', opening: 5);
      await app.addAccount('Card');
      await app.accounts();
      const down = CustomSemanticsAction(label: 'Move down');
      const end = CustomSemanticsAction(label: 'Move to the end');
      const up = CustomSemanticsAction(label: 'Move up');
      const start = CustomSemanticsAction(label: 'Move to the start');
      // In one place with the name and the balance, which a tap opens.
      expect(
        app.tester.getSemantics(find.text('Bank')),
        isSemantics(
          label: 'Bank\nRs 5',
          hasTapAction: true,
          customActions: [start, up, down, end],
        ),
      );
      app.tester.semantics.customAction(
        find.semantics.byLabel(RegExp('^Bank')),
        up,
      );
      await app.settle();
      expect(app.store.accounts.map((a) => a.name), ['Bank', 'Cash', 'Card']);
      app.tester.semantics.customAction(
        find.semantics.byLabel(RegExp('^Bank')),
        end,
      );
      await app.settle();
      expect(app.store.accounts.map((a) => a.name), ['Cash', 'Card', 'Bank']);
    });

    appTest('stay where they are when alone or archived', (app) async {
      final bank = await app.addAccount('Bank');
      await app.store.archiveAccount(bank);
      await app.accounts();
      app.doesNotSee('Hold an account to move it.');
      for (final name in ['Cash', 'Bank']) {
        final hold = await app.tester.startGesture(
          app.tester.getCenter(find.text(name)),
        );
        await app.tester.pump(const Duration(seconds: 1));
        await hold.moveBy(const Offset(0, 100));
        await app.settle();
        expect(
          find.byWidgetPredicate((w) => w is Material && w.elevation == 8),
          findsNothing,
        );
        await hold.up();
        await app.settle();
      }
    });

    appTest('leave the total when archived', (app) async {
      await app.addAccount('Bank', opening: 500);
      final old = await app.addAccount('Old card', opening: 9000);
      await app.addAccount('Card', opening: 40);
      await app.store.archiveAccount(old);
      await app.accounts();
      await app.seesIn('Total balance', 'Rs 540');
      app.sees('Rs 9,000');
    });

    appTest('the last one cannot be removed', (app) async {
      await app.accounts();
      await app.tap('Cash');
      app.sees('Edit account');
      app.doesNotSee('Remove account');
      app.doesNotSee('Archive and keep its records');
    });
  });

  group('categories', () {
    Future<void> open(AppDriver app) async {
      await app.tab('Settings');
      await app.tap('Categories');
    }

    appTest('are added to the list that is open', (app) async {
      await open(app);
      await app.tap('Income');
      await app.tap('Add a category');
      await app.type('Name', 'Rent');
      await app.tap('Save');
      app.sees('Rent');
      expect(app.store.activeCategories(EntryType.income).last.name, 'Rent');
    });

    appTest('are renamed and recoloured, and records follow', (app) async {
      await app.save([record(10)]);
      await open(app);
      await app.tap('Food');
      await app.type('Name', 'Meals');
      await app.tap(find.bySemanticsLabel('Colour 5'));
      await app.tap('Save');
      final meals = app.store.category(app.store.entries.single.categoryId)!;
      expect(meals.name, 'Meals');
      expect(meals.color, 0xFF257DE0);
    });

    appTest('need a name of their own', (app) async {
      await open(app);
      await app.tap('Add a category');
      await app.tap('Save');
      app.sees('Give the category a name');
      await app.type('Name', 'food');
      await app.tap('Save');
      app.sees('You already have a category with this name');
      expect(app.store.categories, hasLength(18));
    });

    appTest('can change only their icon', (app) async {
      await open(app);
      await app.tap('Food');
      await app.tap(find.bySemanticsLabel('coffee icon'));
      await app.tap('Save');
      app.doesNotSee('Edit category');
      final category = app.store.category(food)!;
      expect(category.icon, 'coffee');
      expect(category.name, 'Food');
      expect(category.color, 0xFFF47230);
    });

    appTest('pick from one list of icons, with Save in view', (app) async {
      await app.store.saveCategory(
        id: food,
        type: EntryType.expense,
        name: 'Food',
        icon: 'dots',
        color: 0xFFF47230,
      );
      await open(app);
      Finder icon(String name) => find.bySemanticsLabel('$name icon');
      await app.tap('Food');
      // It opens at the icon in use, which is the last one.
      expect(icon('dots').hitTestable(), findsOneWidget);
      expect(icon('food').hitTestable(), findsNothing);
      final save = app.tester.getRect(find.text('Save'));
      await app.tester.drag(icon('dots'), const Offset(0, 5000));
      await app.settle();
      expect(icon('food').hitTestable(), findsOneWidget);
      app.sees('Food and drink');
      expect(app.tester.getRect(find.text('Save')), save);
      for (final text in ['Save', 'Remove category']) {
        expect(find.text(text).hitTestable(), findsOneWidget);
      }
      await app.tap(icon('Three-wheeler'));
      await app.tap('Save');
      expect(app.store.category(food)!.icon, 'tuktuk');

      // A new one starts at the top.
      await app.tap('Add a category');
      expect(icon('food').hitTestable(), findsOneWidget);
    });

    appTest('cannot take the name of another one of their type', (app) async {
      await open(app);
      await app.tap('Food');
      await app.type('Name', 'transport');
      await app.tap('Save');
      app.sees('You already have a category with this name');
      expect(app.store.category(food)!.name, 'Food');
      // An income category may have the same name.
      await app.type('Name', 'Salary');
      await app.tap('Save');
      expect(app.store.category(food)!.name, 'Salary');
    });

    appTest('a double tap on Save adds one', (app) async {
      await open(app);
      await app.tap('Add a category');
      await app.type('Name', 'Pets');
      await app.doubleTap('Save');
      expect(app.store.categories, hasLength(19));
      app.sees('Add a category');
    });

    appTest('a double tap on Remove goes back one screen only', (app) async {
      await open(app);
      await app.tap('Food');
      await app.doubleTap('Remove category');
      expect(app.store.categories, hasLength(17));
      app.sees('Add a category');
    });

    appTest('the last one of a type cannot be removed', (app) async {
      for (final c in app.store.activeCategories(EntryType.income).skip(1)) {
        await app.store.setCategoryArchived(c.id, true);
      }
      await open(app);
      await app.tap('Income');
      await app.tap('Salary');
      app.sees('Edit category');
      app.doesNotSee('Remove category');
    });

    appTest('move records only to active ones of the same type', (app) async {
      await app.save([record(10)]);
      await app.store.setCategoryArchived(transport, true);
      await open(app);
      await app.tap('Food');
      await app.tap('Remove category');
      final offered = [
        for (final e in find.textContaining('Move to ').evaluate())
          (e.widget as Text).data,
      ];
      expect(offered, [
        'Move to Groceries', 'Move to Rent', 'Move to Utilities', //
        'Move to Home', 'Move to Health', 'Move to Shopping',
        'Move to Entertainment', 'Move to Subscriptions', 'Move to Travel',
        'Move to Education', 'Move to Other',
      ]);
    });

    appTest('go without a question when no record uses them', (app) async {
      await open(app);
      await app.tap('Food');
      await app.tap('Remove category');
      app.doesNotSee('Food');
      expect(app.store.category(food), isNull);
    });

    appTest('move their records to the one that is picked', (app) async {
      await app.save([record(10)]);
      await open(app);
      await app.tap('Food');
      await app.tap('Remove category');
      app.sees('1 record uses it. What should happen to that record?');
      await app.tap('Move to Transport');
      expect(app.store.entries.single.categoryId, transport);
      expect(app.store.category(food), isNull);
    });

    appTest('can be archived, and used again', (app) async {
      await app.save([record(10)]);
      await open(app);
      await app.tap('Food');
      await app.tap('Remove category');
      await app.tap('Keep them under Food, and archive it');
      expect(app.store.entries.single.categoryId, food);
      expect(app.store.category(food)!.archived, isTrue);
      await app.tap('Food');
      await app.doubleTap('Use this category again');
      app.sees('Add a category');
      expect(app.store.category(food)!.archived, isFalse);
    });

    appTest('are dragged into another order', (app) async {
      await open(app);
      final handle = find.byWidgetPredicate(
        (w) => w is Icon && w.semanticLabel == 'Reorder Food',
      );
      final drag = await app.tester.startGesture(app.tester.getCenter(handle));
      await app.tester.pump(const Duration(milliseconds: 200));
      final row = app.tester.getSize(find.widgetWithText(ListTile, 'Food'));
      for (var i = 0; i < 4; i++) {
        await drag.moveBy(Offset(0, row.height * 0.6));
        await app.tester.pump(const Duration(milliseconds: 100));
      }
      await drag.up();
      await app.settle();
      expect(
        app.store
            .activeCategories(EntryType.expense)
            .take(4)
            .map((c) => c.name),
        ['Groceries', 'Transport', 'Food', 'Rent'],
      );
    });
  });

  group('tags', () {
    Future<void> open(AppDriver app) async {
      await app.tab('Settings');
      await app.tap('Tags');
    }

    appTest('are added and renamed', (app) async {
      await open(app);
      app.sees('No tags yet');
      await app.type('New tag', '#trip');
      await app.tap('Add');
      app.sees('#trip');
      app.sees('0 records');
      await app.tap('#trip');
      await app.button('Rename tag');
      await app.tester.enterText(find.byType(TextField).last, 'holiday');
      await app.tap('Save');
      app.sees('#holiday');
      expect(app.store.tags.single.name, 'holiday');
    });

    appTest('cannot be renamed to nothing or to another tag', (app) async {
      final trip = await app.store.addTag('trip');
      await app.store.addTag('work');
      await open(app);
      await app.tap('#trip');
      await app.button('Rename tag');
      final name = find.byType(TextField).last;
      await app.tester.enterText(name, ' #, ');
      await app.tap('Save');
      app.sees('Give the tag a name');
      await app.tester.enterText(name, 'WORK');
      await app.tap('Save');
      app.sees('You already have this tag');
      expect(app.store.tag(trip)!.name, 'trip');
      // Only the capitals differ from its own name.
      await app.tester.enterText(name, 'Trip,');
      await app.doubleTap('Save');
      expect(app.store.tag(trip)!.name, 'Trip');
      // Still on the page of the tag, not back at the list.
      app.sees('#Trip');
    });

    appTest('pressing Enter twice goes back one screen only', (app) async {
      final trip = await app.store.addTag('trip');
      await open(app);
      await app.tap('#trip');
      await app.button('Rename tag');
      final name = find.byType(TextField).last;
      await app.tester.enterText(name, 'holiday');
      final enter = app.tester.widget<TextField>(name).onSubmitted!;
      enter('holiday');
      enter('holiday');
      await app.settle();
      expect(app.store.tag(trip)!.name, 'holiday');
      app.sees('#holiday');
    });

    appTest('show the income and the expenses they add up to', (app) async {
      final bank = await app.addAccount('Bank');
      final work = await app.store.addTag('work');
      final trip = await app.store.addTag('trip');
      final moved = await app.store.addTag('moved');
      await app.save([
        record(100, tags: [work]),
        record(50.5, tags: [work, trip], when: DateTime(2025, 3, 2)),
        record(900, type: EntryType.income, tags: [work]),
        record(7000, id: 'gone', tags: [work]),
        record(20, type: EntryType.transfer, to: bank, tags: [moved]),
        record(3),
      ]);
      await app.store.moveToTrash('gone');
      await open(app);

      // The amounts on the line of a tag.
      List<(String, Color?)> amounts(String tag) => [
        for (final text in app.tester.widgetList<Text>(
          find.descendant(
            of: find.descendant(
              of: find.ancestor(
                of: find.text('#$tag'),
                matching: find.byType(InkWell),
              ),
              matching: find.byType(FitAmount),
            ),
            matching: find.byType(Text),
          ),
        ))
          (text.data!, text.style!.color),
      ];
      final c = app.tester.element(find.text('#work')).colors;
      expect(amounts('work'), [('+900', c.income), ('−150.50', c.expense)]);
      expect(amounts('trip'), [('−50.50', c.expense)]);
      // A transfer is neither income nor an expense.
      expect(amounts('moved'), isEmpty);
      app.sees('3 records');

      // Nothing is left empty at the end of the line.
      final button = app.tester.getRect(find.byTooltip('Remove tag work'));
      expect(button.right, greaterThan(390 - 16 - 8));
    });

    appTest('open all their records, from any time', (app) async {
      final work = await app.store.addTag('work');
      await app.save([
        record(100, note: 'Desk', tags: [work]),
        record(50, note: 'Lamp', tags: [work], when: DateTime(2025, 3, 2)),
        record(3, note: 'Tea'),
      ]);
      await open(app);
      await app.tap('#work');
      app.sees('2 records');
      app.sees('−150');
      app.sees('Desk');
      app.sees('Lamp');
      app.sees('Sun 2 Mar 2025');
      app.doesNotSee('Tea');

      // A record opens from here, and the total follows a change to it.
      await app.edit('Lamp');
      await app.keys('⌫⌫70');
      await app.tap('Save changes');
      app.sees('−170');
      await app.back();
      app.sees('−170');
      app.sees('2 records');
    });

    appTest('say so when they have no records', (app) async {
      await app.store.addTag('trip');
      await open(app);
      await app.tap('#trip');
      app.sees('No records with this tag');
    });

    appTest('ask before they come off records', (app) async {
      final tag = await app.store.addTag('trip');
      await app.save([
        record(10, tags: [tag]),
      ]);
      await open(app);
      app.sees('1 record');
      await app.button('Remove tag trip');
      await app.tap('Cancel');
      expect(app.store.tags, hasLength(1));
      await app.button('Remove tag trip');
      await app.tap('Remove');
      expect(app.store.tags, isEmpty);
      expect(app.store.entries.single.tagIds, isEmpty);
    });
  });

  appTest('changing the currency asks first and converts nothing', (app) async {
    await app.save([record(100)]);
    await app.tab('Settings');
    await app.tap('Currency');
    await app.tap('Sri Lankan rupee (Rs)');
    await app.type('Search currencies', 'euro');
    await app.tap('Euro');
    app.sees(
      'Your amounts keep their numbers and are not converted. '
      '100 LKR becomes 100 EUR.',
    );
    await app.tap('Cancel');
    expect(app.store.currency.code, 'LKR');
    await app.tap('Euro');
    await app.tap('Change');
    expect(app.store.currency.code, 'EUR');
    await app.back();
    await app.tab('Home');
    await app.seesIn('This month', '€100');
  });

  appTest('picking the currency in use asks nothing', (app) async {
    await app.save([record(100)]);
    await app.tab('Settings');
    await app.tap('Currency');
    await app.tap('Sri Lankan rupee (Rs)');
    await app.type('Search currencies', 'LKR');
    await app.tap('Sri Lankan rupee');
    expect(find.byType(AlertDialog), findsNothing);
    app.sees('Currency of the app');
    expect(app.store.currency.code, 'LKR');
  });

  appTest('Settings counts what is in the trash', (app) async {
    await app.save([record(1, id: 'a'), record(2, id: 'b')]);
    await app.tab('Settings');
    await app.scrollTo(find.text('Trash'));
    app.sees('Deleted records stay here for 30 days');
    await app.store.moveToTrash('a');
    await app.settle();
    app.sees('1 record');
    await app.store.moveToTrash('b');
    await app.settle();
    app.sees('2 records');
  });

  appTest('changes the colours and the brightness', (app) async {
    ThemeData theme() =>
        Theme.of(app.tester.element(find.byType(Scaffold).last));
    await app.tab('Settings');
    app.sees('Magpie, same as phone');
    await app.tap('Appearance');
    expect(theme().extension<Palette>()!.main, palettes['magpie']!.$1.main);
    await app.tap('Plum');
    expect(theme().extension<Palette>()!.main, palettes['plum']!.$1.main);
    await app.tap('Dark');
    expect(theme().brightness, Brightness.dark);
    expect(theme().extension<Palette>()!.main, palettes['plum']!.$2.main);
    await app.tap('Light');
    expect(theme().brightness, Brightness.light);
    await app.back();
    app.sees('Plum, light');
  });

  appTest('the trash restores a record or deletes it for good', (app) async {
    await app.save([record(10, id: 'a', note: 'Tea')]);
    await app.store.moveToTrash('a');
    await app.tab('Settings');
    await app.tap('Trash');
    app.sees('Tea');
    await app.button('Restore');
    app.sees('The trash is empty');
    expect(app.store.entries.single.id, 'a');

    await app.store.moveToTrash('a');
    await app.settle();
    await app.button('Delete for good');
    await app.tap('Cancel');
    expect(app.store.trash, hasLength(1));
    await app.button('Delete for good');
    await app.tap('Delete');
    expect(app.store.trash, isEmpty);
    expect(app.store.entries, isEmpty);
  });

  appTest('"Same as phone" follows the phone', (app) async {
    Brightness shown() =>
        Theme.of(app.tester.element(find.byType(Scaffold).last)).brightness;
    Future<void> phone(Brightness brightness) async {
      app.tester.platformDispatcher.platformBrightnessTestValue = brightness;
      await app.settle();
    }

    await phone(Brightness.dark);
    expect(shown(), Brightness.dark);
    await app.tab('Settings');
    await app.tap('Appearance');
    await app.tap('Light');
    expect(shown(), Brightness.light);
    await app.tap('Same as phone');
    expect(shown(), Brightness.dark);
    await phone(Brightness.light);
    expect(shown(), Brightness.light);
  });

  appTest('About shows the version of the app and its licence', (app) async {
    registerOwnLicence();
    final version = RegExp(
      r'^version: (.+)\+',
      multiLine: true,
    ).firstMatch(File('pubspec.yaml').readAsStringSync())![1];
    await app.tab('Settings');
    await app.tap('About Magpence');
    app.sees('Version $version');
    app.sees('It is free and open source, licensed under GPL-3.0.');
    await app.tap('Licences');
    await app.tap(find.widgetWithText(ListTile, 'Magpence'));
    expect(find.textContaining('GNU GENERAL PUBLIC LICENSE'), findsWidgets);
  });

  appTest('About opens the source code in the browser', (app) async {
    final messenger = app.tester.binding.defaultBinaryMessenger;
    const channel = MethodChannel('magpence/browser');
    final asked = <Object?>[];
    var hasBrowser = true;
    messenger.setMockMethodCallHandler(channel, (call) async {
      asked.add((call.method, call.arguments));
      return hasBrowser;
    });
    String? copied;
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(channel, null)
        ..setMockMethodCallHandler(SystemChannels.platform, null);
    });
    const address = 'https://github.com/sajitha-tj/magpence';
    await app.tab('Settings');
    await app.tap('About Magpence');
    await app.tap('Source code');
    expect(asked, [('open', address)]);
    expect(copied, isNull);

    hasBrowser = false;
    await app.tap('Source code');
    expect(copied, address);
    app.sees('No browser found, so the address was copied');

    // Nothing answers, as on an iPhone.
    copied = null;
    messenger.setMockMessageHandler(channel.name, (_) async => null);
    await app.tap('Source code');
    expect(copied, address);
  });
}
