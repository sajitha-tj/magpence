import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/ui/theme.dart';
import 'package:magpence/ui/widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

/// How things line up and are spaced, which no other test would miss.
void main() {
  appTest('the page shows behind the bar at the bottom of the phone', (
    app,
  ) async {
    final bars = SystemChrome.latestStyle!;
    expect(bars.systemNavigationBarColor, Colors.transparent);
    expect(bars.systemNavigationBarContrastEnforced, isFalse);
  });

  appTest(
    'Edit ends in line with the amounts of the budget card',
    before: (store) async {
      await store.saveBudget(budgetOf(60000));
      await store.saveEntry(record(500));
    },
    (app) async {
      final card = app.tester.getRect(
        find.ancestor(of: find.text('Edit'), matching: find.byType(Panel)),
      );
      expect(app.tester.getRect(find.text('Edit')).right, card.right - 20);
    },
  );

  appTest(
    'Set a budget starts in line with the title when it is below it',
    size: const Size(360, 740),
    textScale: 1.6,
    (app) async {
      expect(
        app.tester.getRect(find.text('Set a budget')).left,
        app.tester.getRect(find.text('December spending')).left,
      );
    },
  );

  appTest('the names at the bottom are close to one size', textScale: 1.6, (
    app,
  ) async {
    // The test font is too wide to compare the names themselves.
    final name = app.tester.widget<Text>(
      find.descendant(
        of: find.byType(BottomAppBar),
        matching: find.text('Settings'),
      ),
    );
    expect(name.textScaler!.scale(10), 11.5);
  });

  for (final (name, scale) in [('ordinary', 1.0), ('large', 1.3)]) {
    appTest(
      'a long account name has room around it in $name text',
      size: const Size(360, 740),
      textScale: scale,
      before: (store) => store.saveAccount(
        name: 'Pebble Bank of the North Pole',
        icon: 'bank',
        openingBalance: 3000000000000000,
      ),
      (app) async {
        await app.tab('Settings');
        await app.tap('Accounts');
        final row = find.ancestor(
          of: find.text('Pebble Bank of the North Pole'),
          matching: find.byType(LinkRow),
        );
        final line = app.tester.getRect(row);
        final title = app.tester.getRect(
          find.text('Pebble Bank of the North Pole'),
        );
        expect(title.top - line.top, greaterThanOrEqualTo(8));
        expect(line.bottom - title.bottom, greaterThanOrEqualTo(8));
        // In large text the balance is below it, not beside it.
        if (scale > 1) {
          expect(title.width, greaterThan(line.width * 0.6));
        }
      },
    );
  }

  appTest(
    'a budget on the last day of the month is for today',
    before: (store) async {
      await store.saveBudget(budgetOf(60000));
    },
    now: DateTime(2026, 12, 31, 9),
    (app) async {
      await app.tap('Edit');
      expect(find.textContaining('Rs 60,000 for today'), findsOneWidget);
      expect(find.textContaining('a day until'), findsNothing);
    },
  );

  appTest(
    'removing an account is red, as every Remove is',
    before: (store) async {
      await store.saveAccount(name: 'Spare', icon: 'bank', openingBalance: 0);
    },
    (app) async {
      await app.tab('Settings');
      await app.tap('Accounts');
      await app.tap('Spare');
      final button = app.tester.widget<TextButton>(
        find.widgetWithText(TextButton, 'Remove account'),
      );
      final context = app.tester.element(find.text('Remove account'));
      expect(
        button.style!.foregroundColor!.resolve({}),
        context.colors.expense,
      );
    },
  );

  for (final (records, says) in [
    (0, '1 recurring uses it. What should happen to that one?'),
    (1, '1 record and 1 recurring use it. What should happen to them?'),
    (2, '2 records and 1 recurring use it. What should happen to them?'),
  ]) {
    appTest(
      'counts what uses a category, with $records records',
      before: (store) async {
        await store.saveRecurring(
          bill(900, category: transport, start: DateTime(2027, 1, 9)),
        );
        for (var i = 0; i < records; i++) {
          await store.saveEntry(record(100, category: transport));
        }
      },
      (app) async {
        await app.tab('Settings');
        await app.tap('Categories');
        await app.tap('Transport');
        await app.tap('Remove category');
        app.sees(says);
      },
    );
  }

  appTest(
    'Income and Expenses are level when only one amount has to shrink',
    size: const Size(360, 740),
    before: (store) async {
      await store.saveEntry(record(200000000000, type: EntryType.income));
      await store.saveEntry(record(5));
    },
    (app) async {
      double top(String label) =>
          app.tester.getRect(find.text(label).first).top;
      await app.scrollTo(find.text('Income'));
      expect(top('Income'), top('Expenses'));
      await app.tab('Analytics');
      expect(top('Income'), top('Expenses'));
    },
  );

  for (final (name, palette, brightness) in [
    for (final MapEntry(:key, value: (light, dark)) in palettes.entries) ...[
      (key, light, Brightness.light),
      (key, dark, Brightness.dark),
    ],
  ]) {
    test(
      'the pickers use the colours of the app, $name ${brightness.name}',
      () {
        final scheme = buildTheme(palette, brightness).colorScheme;
        expect(scheme.surfaceContainerHigh, palette.card);
        expect(scheme.tertiaryContainer, palette.tint);
        expect(scheme.onTertiaryContainer, palette.link);
      },
    );

    test('a message stands out on the cards, $name ${brightness.name}', () {
      final shape = buildTheme(palette, brightness).snackBarTheme.shape;
      final edge = (shape! as RoundedRectangleBorder).side;
      expect(edge.style, BorderStyle.solid);
      expect(edge.color, isNot(palette.ink));
      expect(edge.color, isNot(palette.hero));
    });
  }
}
