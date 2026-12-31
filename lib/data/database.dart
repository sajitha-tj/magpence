import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/entry.dart';
import '../domain/interest.dart';
import '../domain/rate.dart';
import '../domain/rate_text.dart';
import '../domain/recurring.dart';

part 'database.g.dart';

// Every row has a text ID and the time it last changed, so that records can
// be matched with rows in a spreadsheet when syncing is added.

@DataClassName('AccountRow')
class Accounts extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  IntColumn get openingBalance => integer().withDefault(const Constant(0))();
  IntColumn get position => integer()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  /// The code of its currency, or null for the one of the app. Added in
  /// version 4.
  TextColumn get currency => text().nullable()();

  /// Kept out of totals, budgets and Analytics. One in another currency always
  /// is. Added in version 4.
  BoolColumn get separate => boolean().withDefault(const Constant(false))();

  /// Whether it earns interest. What follows stays when this is turned off. All
  /// of it is explained at [Interest], and was added in version 7.
  BoolColumn get earnsInterest =>
      boolean().withDefault(const Constant(false))();
  IntColumn get interestRate => integer().nullable()();
  IntColumn get interestTax => integer().withDefault(const Constant(0))();
  IntColumn get interestMonths => integer().withDefault(const Constant(1))();
  IntColumn get interestDay => integer().nullable()();
  IntColumn get interestMonth => integer().withDefault(const Constant(12))();
  BoolColumn get interestLowest =>
      boolean().withDefault(const Constant(false))();

  /// Days, as `2026-12-28`.
  TextColumn get interestSince => text().nullable()();
  TextColumn get interestUntil => text().nullable()();

  /// The days on which a fixed deposit starts and matures, both or neither. See
  /// [Interest.term]. Added in version 8.
  TextColumn get depositStart => text().nullable()();
  TextColumn get depositEnd => text().nullable()();

  /// How interest was before that, see [Interest.earlierText]. Added in version
  /// 8.
  TextColumn get interestBefore => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('CategoryRow')
class Categories extends Table {
  TextColumn get id => text()();
  TextColumn get type => textEnum<EntryType>()();
  TextColumn get name => text()();
  TextColumn get icon => text()();
  IntColumn get color => integer()();
  IntColumn get position => integer()();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('TagRow')
class Tags extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('EntryRow')
@TableIndex(name: 'entries_local_time', columns: {#localTime})
class Entries extends Table {
  TextColumn get id => text()();
  TextColumn get type => textEnum<EntryType>()();
  IntColumn get amount => integer()();
  TextColumn get accountId => text().references(Accounts, #id)();
  TextColumn get toAccountId => text().nullable().references(Accounts, #id)();
  TextColumn get categoryId => text().nullable().references(Categories, #id)();

  /// The clock time where it happened, as `2026-12-28T13:45`. It has no time
  /// zone, so a record keeps its date when the phone travels.
  TextColumn get localTime => text()();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get source => text().withDefault(const Constant('manual'))();
  DateTimeColumn get updatedAt => dateTime()();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  /// Waits for approval. Added in version 2.
  BoolColumn get pending => boolean().withDefault(const Constant(false))();

  /// What arrived, for a transfer between two currencies. Added in version 4.
  IntColumn get toAmount => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('EntryTagRow')
class EntryTags extends Table {
  TextColumn get entryId =>
      text().references(Entries, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {entryId, tagId};
}

/// Budgets for a month, with the month as the ID, and templates.
@DataClassName('BudgetRow')
class Budgets extends Table {
  TextColumn get id => text()();

  /// Set for templates only.
  TextColumn get name => text().nullable()();
  IntColumn get spendingLimit => integer()();
  BoolColumn get setAside => boolean().withDefault(const Constant(false))();
  BoolColumn get automatic => boolean().withDefault(const Constant(false))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('BudgetCategoryRow')
class BudgetCategories extends Table {
  TextColumn get budgetId =>
      text().references(Budgets, #id, onDelete: KeyAction.cascade)();
  TextColumn get categoryId =>
      text().references(Categories, #id, onDelete: KeyAction.cascade)();
  IntColumn get spendingLimit => integer().nullable()();

  @override
  Set<Column> get primaryKey => {budgetId, categoryId};
}

/// Dates here are days, as `2026-12-28`.
@DataClassName('RecurringRow')
class RecurringItems extends Table {
  TextColumn get id => text()();
  TextColumn get type => textEnum<EntryType>()();
  IntColumn get amount => integer()();
  TextColumn get accountId => text().references(Accounts, #id)();

  /// See [Recurring.categoryId], as a transfer has to have one here too.
  TextColumn get categoryId => text().references(Categories, #id)();
  TextColumn get note => text().withDefault(const Constant(''))();
  TextColumn get startDate => text()();
  TextColumn get repeat => textEnum<Repeat>()();
  IntColumn get every => integer().withDefault(const Constant(1))();
  TextColumn get endDate => text().nullable()();
  BoolColumn get asks => boolean().withDefault(const Constant(false))();
  BoolColumn get paused => boolean().withDefault(const Constant(false))();
  TextColumn get addedUntil => text().nullable()();
  DateTimeColumn get updatedAt => dateTime()();

  /// Whether a bill is in the reminders of bills. Added in version 6.
  BoolColumn get remind => boolean().withDefault(const Constant(true))();

  /// Set for transfers only. Added in version 8.
  TextColumn get toAccountId => text().nullable().references(Accounts, #id)();

  @override
  Set<Column> get primaryKey => {id};
}

@DataClassName('RecurringTagRow')
class RecurringTags extends Table {
  TextColumn get recurringId =>
      text().references(RecurringItems, #id, onDelete: KeyAction.cascade)();
  TextColumn get tagId =>
      text().references(Tags, #id, onDelete: KeyAction.cascade)();

  @override
  Set<Column> get primaryKey => {recurringId, tagId};
}

@DataClassName('SettingRow')
class Settings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// What one unit of a currency is worth in [base]. Added in version 4.
@DataClassName('ExchangeRateRow')
class ExchangeRates extends Table {
  TextColumn get currency => text()();
  TextColumn get base => text()();

  /// The one that the person typed.
  RealColumn get typed => real().nullable()();
  DateTimeColumn get typedAt => dateTime().nullable()();

  /// The one that was looked up last, with its day as `2026-12-28`.
  RealColumn get live => real().nullable()();
  TextColumn get liveDate => text().nullable()();
  DateTimeColumn get fetchedAt => dateTime().nullable()();

  /// When a site last answered, also when the answer was of no use.
  DateTimeColumn get askedAt => dateTime().nullable()();

  /// The address of the person's bank, and where the rate is in its answer.
  /// See [FoundRate.path].
  TextColumn get address => text().nullable()();
  TextColumn get path => text().nullable()();

  /// What the bank's number is for. Added in version 5.
  TextColumn get unit =>
      textEnum<RateUnit>().withDefault(const Constant('one'))();

  /// Whether only the person's own rate is used, and nothing is looked up.
  /// Added in version 5.
  BoolColumn get ownOnly => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {currency, base};
}

/// What was in the app before a restore or an import, so that it can be undone.
/// Added in version 3.
@DataClassName('KeptCopyRow')
@TableIndex(name: 'kept_copies_made_at', columns: {#madeAt})
class KeptCopies extends Table {
  TextColumn get id => text()();

  /// `restore` or `import`.
  TextColumn get reason => text()();
  DateTimeColumn get madeAt => dateTime()();
  IntColumn get records => integer()();

  /// The same text as in a backup file.
  TextColumn get content => text()();

  @override
  Set<Column> get primaryKey => {id};
}

typedef StarterCategory = ({String id, String name, String icon, int color});

/// The categories that a new phone starts with, in their order. Two phones
/// give each the same ID. Never change one, as records point to it.
const Map<EntryType, List<StarterCategory>> starterCategories = {
  EntryType.expense: [
    (id: 'food', name: 'Food', icon: 'food', color: 0xFFF47230),
    (id: 'groceries', name: 'Groceries', icon: 'cart', color: 0xFF008A17),
    (id: 'transport', name: 'Transport', icon: 'bus', color: 0xFF257DE0),
    (id: 'housing', name: 'Rent', icon: 'house', color: 0xFF6A4CE2),
    (id: 'utilities', name: 'Utilities', icon: 'bolt', color: 0xFFD28E05),
    (id: 'home', name: 'Home', icon: 'sofa', color: 0xFF8AA000),
    (id: 'health', name: 'Health', icon: 'heart', color: 0xFFEC4647),
    (id: 'shopping', name: 'Shopping', icon: 'bag', color: 0xFFE24D8B),
    (
      id: 'entertainment',
      name: 'Entertainment',
      icon: 'ticket',
      color: 0xFF00A888,
    ),
    (
      id: 'subscriptions',
      name: 'Subscriptions',
      icon: 'play',
      color: 0xFFB03FC4,
    ),
    (id: 'travel', name: 'Travel', icon: 'plane', color: 0xFF1AA7D8),
    (id: 'education', name: 'Education', icon: 'book', color: 0xFF8B6B4A),
    (id: 'other', name: 'Other', icon: 'dots', color: 0xFF7B838F),
  ],
  EntryType.income: [
    (id: 'salary', name: 'Salary', icon: 'case', color: 0xFF257DE0),
    (id: 'freelance', name: 'Freelance', icon: 'laptop', color: 0xFF6A4CE2),
    (id: 'interest', name: 'Interest', icon: 'percent', color: 0xFFD28E05),
    (id: 'gifts', name: 'Gifts', icon: 'gift', color: 0xFFE24D8B),
    (id: 'other', name: 'Other', icon: 'dots', color: 0xFF7B838F),
  ],
};

@DriftDatabase(
  tables: [
    Accounts,
    Categories,
    Tags,
    Entries,
    EntryTags,
    Budgets,
    BudgetCategories,
    RecurringItems,
    RecurringTags,
    Settings,
    ExchangeRates,
    KeptCopies,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'magpence'));

  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => _allOrNothing(() async {
      await m.createAll();
      await _addStarterRows();
    }),
    onUpgrade: (m, from, _) => _allOrNothing(() async {
      if (from < 2) {
        await m.addColumn(entries, entries.pending);
        await m.createTable(budgets);
        await m.createTable(budgetCategories);
        await m.createTable(recurringItems);
        await m.createTable(recurringTags);
      }
      if (from < 3) {
        await m.createTable(keptCopies);
        await m.createIndex(keptCopiesMadeAt);
        await _renameHousing();
      }
      if (from < 4) {
        await m.addColumn(accounts, accounts.currency);
        await m.addColumn(accounts, accounts.separate);
        await m.addColumn(entries, entries.toAmount);
        await m.createTable(exchangeRates);
      }
      if (from == 4) {
        await m.addColumn(exchangeRates, exchangeRates.unit);
        await m.addColumn(exchangeRates, exchangeRates.ownOnly);
      }
      // Version 1 has just been given the whole table.
      if (from >= 2 && from < 6) {
        await m.addColumn(recurringItems, recurringItems.remind);
      }
      if (from < 7) {
        for (final column in [
          accounts.earnsInterest,
          accounts.interestRate,
          accounts.interestTax,
          accounts.interestMonths,
          accounts.interestDay,
          accounts.interestMonth,
          accounts.interestLowest,
          accounts.interestSince,
          accounts.interestUntil,
        ]) {
          await m.addColumn(accounts, column);
        }
      }
      if (from < 8) {
        await m.addColumn(accounts, accounts.depositStart);
        await m.addColumn(accounts, accounts.depositEnd);
        await m.addColumn(accounts, accounts.interestBefore);
        if (from >= 2) {
          await m.addColumn(recurringItems, recurringItems.toAccountId);
        }
      }
    }),
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
  );

  /// Runs [steps] and writes down the new version in one transaction, so that a
  /// phone that stops halfway finds the database as it was. Drift only writes
  /// the version afterwards, which then changes nothing.
  Future<void> _allOrNothing(Future<void> Function() steps) =>
      transaction(() async {
        await steps();
        await customStatement('PRAGMA user_version = $schemaVersion');
      });

  /// Version 3 calls this category Rent. One that the person has named
  /// themselves keeps its name, and nobody ends up with two called Rent.
  Future<void> _renameHousing() => customStatement(
    "UPDATE categories SET name = 'Rent', updated_at = ? "
    "WHERE id = 'expense-housing' AND name = 'Housing' AND NOT EXISTS "
    "(SELECT 1 FROM categories WHERE type = 'expense' "
    "AND lower(trim(name)) = 'rent')",
    [clock.now().millisecondsSinceEpoch ~/ 1000],
  );

  Future<void> _addStarterRows() async {
    final now = clock.now();
    await into(accounts).insert(
      AccountsCompanion.insert(
        id: 'account-cash',
        name: 'Cash',
        icon: 'wallet',
        position: 0,
        updatedAt: now,
      ),
    );
    await batch((b) {
      for (final MapEntry(key: type, value: list)
          in starterCategories.entries) {
        for (final (i, c) in list.indexed) {
          b.insert(
            categories,
            CategoriesCompanion.insert(
              id: '${type.name}-${c.id}',
              type: type,
              name: c.name,
              icon: c.icon,
              color: c.color,
              position: i,
              updatedAt: now,
            ),
          );
        }
      }
    });
  }
}
