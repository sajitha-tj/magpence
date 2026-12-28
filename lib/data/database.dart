import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

import '../domain/entry.dart';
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
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'magpence'));

  @override
  int get schemaVersion => 2;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await _addStarterRows();
    },
    onUpgrade: (m, from, _) async {
      if (from < 2) {
        await m.addColumn(entries, entries.pending);
        await m.createTable(budgets);
        await m.createTable(budgetCategories);
        await m.createTable(recurringItems);
        await m.createTable(recurringTags);
      }
    },
    beforeOpen: (_) => customStatement('PRAGMA foreign_keys = ON'),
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
    // Fixed IDs, so two phones start with the same categories.
    const expense = [
      ('food', 'Food', 'food', 0xFFF47230),
      ('groceries', 'Groceries', 'cart', 0xFF008A17),
      ('transport', 'Transport', 'bus', 0xFF257DE0),
      ('housing', 'Housing', 'house', 0xFF6A4CE2),
      ('utilities', 'Utilities', 'bolt', 0xFFD28E05),
      ('health', 'Health', 'heart', 0xFFEC4647),
      ('shopping', 'Shopping', 'bag', 0xFFE24D8B),
      ('entertainment', 'Entertainment', 'ticket', 0xFF00A888),
      ('education', 'Education', 'book', 0xFF8B6B4A),
      ('other', 'Other', 'dots', 0xFF7B838F),
    ];
    const income = [
      ('salary', 'Salary', 'case', 0xFF257DE0),
      ('freelance', 'Freelance', 'laptop', 0xFF6A4CE2),
      ('interest', 'Interest', 'percent', 0xFFD28E05),
      ('gifts', 'Gifts', 'gift', 0xFFE24D8B),
      ('other', 'Other', 'dots', 0xFF7B838F),
    ];
    await batch((b) {
      for (final (type, list) in [
        (EntryType.expense, expense),
        (EntryType.income, income),
      ]) {
        for (final (i, c) in list.indexed) {
          b.insert(
            categories,
            CategoriesCompanion.insert(
              id: '${type.name}-${c.$1}',
              type: type,
              name: c.$2,
              icon: c.$3,
              color: c.$4,
              position: i,
              updatedAt: now,
            ),
          );
        }
      }
    });
  }
}
