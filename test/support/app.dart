import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/app.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/entry.dart';
import 'package:material_ui/material_ui.dart';

/// The moment every app test happens at, unless it says otherwise.
final testNow = DateTime(2026, 12, 28, 13, 45);

const cash = 'account-cash';
const food = 'expense-food';
const transport = 'expense-transport';
const other = 'expense-other';
const salary = 'income-salary';

/// A store with an empty database that lives in memory.
Future<AppStore> newStore() async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final store = AppStore(db);
  await store.load();
  return store;
}

/// A record in rupees. An expense for food, paid in cash, unless told
/// otherwise.
Entry record(
  num rupees, {
  String? id,
  EntryType type = EntryType.expense,
  String account = cash,
  String? to,
  String? category,
  String note = '',
  List<String> tags = const [],
  DateTime? when,
}) => Entry(
  id: id ?? newId(),
  type: type,
  amount: (rupees * 1000).round(),
  accountId: account,
  toAccountId: to,
  categoryId: switch (type) {
    EntryType.expense => category ?? food,
    EntryType.income => category ?? salary,
    EntryType.transfer => null,
  },
  note: note,
  tagIds: tags,
  when: when ?? testNow,
);

/// Tests the whole app at a fixed time, on a phone of a fixed size.
void appTest(
  String description,
  Future<void> Function(AppDriver app) body, {
  DateTime? now,
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en', 'LK'),
  String? currency = 'LKR',
}) {
  testWidgets(description, (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..localeTestValue = locale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await withClock(Clock.fixed(now ?? testNow), () async {
      final store = await newStore();
      if (currency != null) await store.setCurrency(currency);
      await tester.pumpWidget(MagpenceApp(store: store));
      await tester.pumpAndSettle();
      await body(AppDriver(tester, store));
    });
  });
}

/// Uses the app the way a person does.
class AppDriver {
  AppDriver(this.tester, this.store);

  final WidgetTester tester;
  final AppStore store;

  Future<void> settle() => tester.pumpAndSettle();

  /// Taps [what], scrolling to it first. [what] is a finder, or text that is
  /// on the screen once.
  Future<void> tap(Object what) async {
    final finder = what is Finder ? what : find.text(what as String);
    await scrollTo(finder);
    await tester.tap(finder);
    await settle();
  }

  /// Scrolls down the front list until [finder] is built and on the screen.
  Future<void> scrollTo(Finder finder) async {
    for (var i = 0; i < 40 && finder.evaluate().isEmpty; i++) {
      final lists = find.byType(Scrollable).hitTestable();
      if (lists.evaluate().isEmpty) break;
      await tester.drag(find.byType(ListView).last, const Offset(0, -200));
      await settle();
    }
    expect(finder, findsOneWidget);
    await tester.ensureVisible(finder);
    await settle();
  }

  Future<void> button(String tooltip) => tap(find.byTooltip(tooltip));

  /// Goes to one of the four main screens.
  Future<void> tab(String label) => tap(
    find.descendant(of: find.byType(BottomAppBar), matching: find.text(label)),
  );

  Future<void> add() => button('Add a transaction');

  /// Presses keys on the Add screen's own keypad.
  Future<void> keys(String keys) async {
    for (final key in keys.split('')) {
      await tester.tap(find.byKey(ValueKey('key $key')));
    }
    await settle();
  }

  /// Types into the field with this label or hint.
  Future<void> type(String field, String text) async {
    await tester.enterText(this.field(field), text);
    await settle();
  }

  Finder field(String label) => find.byWidgetPredicate(
    (w) =>
        w is TextField &&
        (w.decoration?.labelText == label || w.decoration?.hintText == label),
  );

  Future<void> back() async {
    await tester.pageBack();
    await settle();
  }

  Future<void> save(Iterable<Entry> records) async {
    for (final r in records) {
      await store.saveEntry(r);
    }
    await settle();
  }

  void sees(String text) => expect(find.text(text), findsOneWidget);
  void doesNotSee(String text) => expect(find.text(text), findsNothing);

  /// Expects [text] inside the panel that is titled [panel].
  Future<void> seesIn(String panel, String text) async {
    // The bar at the bottom has words in common with the panels.
    final title = find.byElementPredicate((e) {
      final widget = e.widget;
      return widget is Text &&
          widget.data == panel &&
          e.findAncestorWidgetOfExactType<BottomAppBar>() == null;
    });
    await scrollTo(title);
    // The innermost Material around the title is the panel itself.
    final box = find.ancestor(of: title, matching: find.byType(Material)).first;
    expect(
      find.descendant(of: box, matching: find.text(text)),
      findsWidgets,
      reason: '"$text" should be in the "$panel" panel',
    );
  }
}
