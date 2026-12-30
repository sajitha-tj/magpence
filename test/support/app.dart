import 'package:clock/clock.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/app.dart';
import 'package:magpence/data/database.dart';
import 'package:magpence/data/live_rates.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/budget.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/recurring.dart';
import 'package:material_ui/material_ui.dart';

/// The moment every app test happens at, unless it says otherwise.
final testNow = DateTime(2026, 12, 28, 13, 45);

const cash = 'account-cash';
const food = 'expense-food';
const transport = 'expense-transport';
const other = 'expense-other';
const salary = 'income-salary';

/// A store with an empty database that lives in memory.
Future<AppStore> newStore([AppDatabase? database, FetchText? fetch]) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  final db = database ?? AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  final store = AppStore(
    db,
    // Fails every test that uses the internet without saying so.
    fetch: fetch ?? (address) => fail('The app opened $address'),
  );
  await store.load();
  return store;
}

/// Adds an account in dollars, which is kept separate, and returns its ID.
Future<String> dollars(
  AppStore store, {
  num opening = 1605,
  double? rate = 330,
}) async {
  await store.saveAccount(
    name: 'USD savings',
    icon: 'coins',
    openingBalance: (opening * 1000).round(),
    currency: 'USD',
    separate: true,
  );
  if (rate != null) await store.setOwnRate('USD', rate);
  return store.accounts.last.id;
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
  String source = 'manual',
  num? received,
}) => Entry(
  id: id ?? newId(),
  type: type,
  amount: (rupees * 1000).round(),
  accountId: account,
  toAccountId: to,
  categoryId: switch (type) {
    EntryType.expense => category ?? food,
    EntryType.income => category ?? salary,
    EntryType.transfer => category,
  },
  toAmount: received == null ? null : (received * 1000).round(),
  note: note,
  tagIds: tags,
  when: when ?? testNow,
  source: source,
);

/// A bill in rupees, for food and from cash, each month from today unless told
/// otherwise.
Recurring bill(
  num rupees, {
  String? id,
  String note = '',
  EntryType type = EntryType.expense,
  String? category,
  String account = cash,
  List<String> tags = const [],
  DateTime? start,
  Repeat repeat = Repeat.month,
  int every = 1,
  DateTime? end,
  bool asks = false,
  bool paused = false,
  bool remind = true,
}) => Recurring(
  id: id ?? newId(),
  type: type,
  amount: (rupees * 1000).round(),
  accountId: account,
  categoryId: category ?? (type == EntryType.income ? salary : food),
  note: note,
  tagIds: tags,
  start: start ?? DateTime(testNow.year, testNow.month, testNow.day),
  repeat: repeat,
  every: every,
  end: end,
  asks: asks,
  paused: paused,
  remind: remind,
);

/// A budget in rupees for December 2026, or a template when it has a [name].
Budget budgetOf(
  num rupees, {
  String id = '2026-12',
  String? name,
  Map<String, int?> categories = const {food: null, transport: null},
  bool setAside = false,
  bool automatic = false,
}) => Budget(
  id: id,
  name: name,
  limit: (rupees * 1000).round(),
  categories: categories,
  setAside: setAside,
  automatic: automatic,
);

/// Tests the whole app at a fixed time, on a phone of a fixed size. [before]
/// happens before the app is opened.
void appTest(
  String description,
  Future<void> Function(AppDriver app) body, {
  DateTime? now,
  Size size = const Size(390, 844),
  double textScale = 1,
  Locale locale = const Locale('en', 'LK'),
  String? currency = 'LKR',
  FetchText? fetch,
  Future<void> Function(AppStore store)? before,
}) {
  // A tap that misses its target fails the test.
  WidgetController.hitTestWarningShouldBeFatal = true;
  testWidgets(description, (tester) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..localeTestValue = locale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    await withClock(Clock.fixed(now ?? testNow), () async {
      final db = AppDatabase(NativeDatabase.memory());
      final store = await newStore(db, fetch);
      if (currency != null) await store.setCurrency(currency);
      await before?.call(store);
      await tester.pumpWidget(MagpenceApp(store: store));
      await tester.pumpAndSettle();
      await body(AppDriver(tester, store, db));
    });
  });
}

/// Uses the app the way a person does.
class AppDriver {
  AppDriver(this.tester, this.store, this.db);

  final WidgetTester tester;
  final AppStore store;
  final AppDatabase db;

  Future<void> settle() => tester.pumpAndSettle();

  /// Taps [what], scrolling to it first. [what] is a finder, or text that is
  /// on the screen once.
  Future<void> tap(Object what) async {
    final finder = what is Finder ? what : find.text(what as String);
    await scrollTo(finder);
    await tester.tap(finder);
    await settle();
  }

  /// The front list, or the page itself where that is made of slivers.
  Finder get page {
    final lists = find.byType(ListView);
    return (lists.evaluate().isEmpty ? find.byType(CustomScrollView) : lists)
        .last;
  }

  /// Scrolls down the front list until [finder] is built and on the screen.
  Future<void> scrollTo(Finder finder) async {
    for (var i = 0; i < 40 && finder.evaluate().isEmpty; i++) {
      final lists = find.byType(Scrollable).hitTestable();
      if (lists.evaluate().isEmpty) break;
      await tester.drag(page, const Offset(0, -200));
      await settle();
    }
    expect(finder, findsOneWidget);
    await tester.ensureVisible(finder);
    await settle();
  }

  /// Opens the record that shows [text], and then its edit screen.
  Future<void> edit(String text) async {
    await tap(text);
    await tap(find.widgetWithText(FilledButton, 'Edit'));
    sees('Edit transaction');
  }

  /// Presses a button twice, the second time before the first one's work is
  /// done. Two taps are too far apart for that, as the test database is quick.
  Future<void> doubleTap(Object what) async {
    final finder = what is Finder ? what : find.text(what as String);
    await scrollTo(finder);
    final button = find.ancestor(
      of: finder,
      matching: find.bySubtype<ButtonStyleButton>(),
      matchRoot: true,
    );
    final press = tester.widget<ButtonStyleButton>(button.first).onPressed!;
    press();
    press();
    await settle();
  }

  /// Adds an account and returns its ID.
  Future<String> addAccount(String name, {num opening = 0}) async {
    await store.saveAccount(
      name: name,
      icon: 'bank',
      openingBalance: (opening * 1000).round(),
    );
    await settle();
    return store.accounts.last.id;
  }

  /// Adds an account in dollars, which is kept separate, and returns its ID.
  Future<String> addDollars({num opening = 1605, double? rate = 330}) async {
    final id = await dollars(store, opening: opening, rate: rate);
    await settle();
    return id;
  }

  Future<void> button(String tooltip) => tap(find.byTooltip(tooltip));

  /// Goes to one of the four main screens.
  Future<void> tab(String label) => tap(
    find.descendant(of: find.byType(BottomAppBar), matching: find.text(label)),
  );

  /// Opens the accounts, which are reached from Settings.
  Future<void> accounts() async {
    await tab('Settings');
    await tap('Accounts');
  }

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
