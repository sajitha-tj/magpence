import 'dart:math';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../domain/currencies.dart';
import '../domain/entry.dart';
import 'database.dart';

/// How long a deleted record can still be brought back.
const trashDays = 30;

String newId() {
  final random = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// Everything the screens show, read from the phone's database. Each change is
/// saved first, and the screens then update from what was saved.
class AppStore extends ChangeNotifier {
  AppStore(this._db);

  final AppDatabase _db;

  /// All accounts, categories and tags, archived ones included.
  List<AccountRow> accounts = const [];
  List<CategoryRow> categories = const [];
  List<TagRow> tags = const [];

  /// Records, newest first.
  List<Entry> entries = const [];

  /// Deleted records, the most recently deleted first.
  List<Entry> trash = const [];

  Map<String, String> _settings = const {};
  Map<String, int> _balances = const {};
  Map<String, AccountRow> _accountById = const {};
  Map<String, CategoryRow> _categoryById = const {};
  Map<String, TagRow> _tagById = const {};

  Future<void> load() async {
    final limit = clock.now().subtract(const Duration(days: trashDays));
    await (_db.delete(
      _db.entries,
    )..where((e) => e.deletedAt.isSmallerThanValue(limit))).go();
    await _refresh();
  }

  Future<void> _refresh() async {
    accounts = await (_db.select(
      _db.accounts,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    categories = await (_db.select(
      _db.categories,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    tags = await _db.select(_db.tags).get()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _settings = {
      for (final s in await _db.select(_db.settings).get()) s.key: s.value,
    };

    final tagIds = <String, List<String>>{};
    for (final t in await _db.select(_db.entryTags).get()) {
      (tagIds[t.entryId] ??= []).add(t.tagId);
    }
    final all = [
      for (final r in await _db.select(_db.entries).get())
        Entry(
          id: r.id,
          type: r.type,
          amount: r.amount,
          accountId: r.accountId,
          toAccountId: r.toAccountId,
          categoryId: r.categoryId,
          when: DateTime.parse(r.localTime),
          note: r.note,
          tagIds: tagIds[r.id] ?? const [],
          source: r.source,
          deletedAt: r.deletedAt,
        ),
    ];
    entries = all.where((e) => e.deletedAt == null).toList()
      ..sort((a, b) {
        final byTime = b.when.compareTo(a.when);
        return byTime != 0 ? byTime : b.id.compareTo(a.id);
      });
    trash = all.where((e) => e.deletedAt != null).toList()
      ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));

    _accountById = {for (final a in accounts) a.id: a};
    _categoryById = {for (final c in categories) c.id: c};
    _tagById = {for (final t in tags) t.id: t};
    final balances = {for (final a in accounts) a.id: a.openingBalance};
    for (final e in entries) {
      balances[e.accountId] =
          (balances[e.accountId] ?? 0) + e.effectOn(e.accountId);
      final to = e.toAccountId;
      if (to != null && to != e.accountId) {
        balances[to] = (balances[to] ?? 0) + e.effectOn(to);
      }
    }
    _balances = balances;
    notifyListeners();
  }

  // Looking things up

  AccountRow? account(String? id) => _accountById[id];
  CategoryRow? category(String? id) => _categoryById[id];
  TagRow? tag(String id) => _tagById[id];
  int balanceOf(String accountId) => _balances[accountId] ?? 0;

  List<AccountRow> get activeAccounts =>
      accounts.where((a) => !a.archived).toList();

  List<CategoryRow> activeCategories(EntryType type) =>
      categories.where((c) => c.type == type && !c.archived).toList();

  /// The words of an entry that a search looks through.
  String searchText(Entry e) => [
    e.note,
    category(e.categoryId)?.name ?? '',
    for (final id in e.tagIds) tag(id)?.name ?? '',
  ].join(' ');

  // Records

  Future<void> saveEntry(Entry e) async {
    await _db.transaction(() async {
      await _db
          .into(_db.entries)
          .insertOnConflictUpdate(
            EntriesCompanion.insert(
              id: e.id,
              type: e.type,
              amount: e.amount,
              accountId: e.accountId,
              toAccountId: Value(e.toAccountId),
              categoryId: Value(e.categoryId),
              localTime: _localTime(e.when),
              note: Value(e.note),
              source: Value(e.source),
              updatedAt: clock.now(),
              deletedAt: Value(e.deletedAt),
            ),
          );
      await (_db.delete(
        _db.entryTags,
      )..where((t) => t.entryId.equals(e.id))).go();
      for (final tagId in e.tagIds.toSet()) {
        await _db
            .into(_db.entryTags)
            .insert(EntryTagsCompanion.insert(entryId: e.id, tagId: tagId));
      }
      await _put('lastAccount', e.accountId);
    });
    await _refresh();
  }

  Future<void> moveToTrash(String entryId) =>
      _setDeletedAt(entryId, clock.now());

  Future<void> restore(String entryId) => _setDeletedAt(entryId, null);

  Future<void> _setDeletedAt(String entryId, DateTime? at) async {
    await (_db.update(_db.entries)..where((e) => e.id.equals(entryId))).write(
      EntriesCompanion(deletedAt: Value(at), updatedAt: Value(clock.now())),
    );
    await _refresh();
  }

  /// Deletes a record for good.
  Future<void> deleteForever(String entryId) async {
    await (_db.delete(_db.entries)..where((e) => e.id.equals(entryId))).go();
    await _refresh();
  }

  // Accounts

  Future<void> saveAccount({
    String? id,
    required String name,
    required String icon,
    required int openingBalance,
  }) async {
    final now = clock.now();
    if (id == null) {
      await _db
          .into(_db.accounts)
          .insert(
            AccountsCompanion.insert(
              id: newId(),
              name: name,
              icon: icon,
              openingBalance: Value(openingBalance),
              position: _nextPosition(accounts.map((a) => a.position)),
              updatedAt: now,
            ),
          );
    } else {
      await _writeAccount(
        id,
        AccountsCompanion(
          name: Value(name),
          icon: Value(icon),
          openingBalance: Value(openingBalance),
        ),
      );
    }
    await _refresh();
  }

  Future<void> setAccountArchived(String id, bool archived) async {
    await _writeAccount(id, AccountsCompanion(archived: Value(archived)));
    await _refresh();
  }

  /// Whether any record, in the trash or not, uses this account.
  bool accountInUse(String id) => [
    ...entries,
    ...trash,
  ].any((e) => e.accountId == id || e.toAccountId == id);

  /// Removes an account that no record uses.
  Future<void> removeAccount(String id) async {
    await (_db.delete(_db.accounts)..where((a) => a.id.equals(id))).go();
    await _refresh();
  }

  Future<void> _writeAccount(String id, AccountsCompanion change) =>
      (_db.update(_db.accounts)..where((a) => a.id.equals(id))).write(
        change.copyWith(updatedAt: Value(clock.now())),
      );

  // Categories

  Future<void> saveCategory({
    String? id,
    required EntryType type,
    required String name,
    required String icon,
    required int color,
  }) async {
    if (id == null) {
      await _db
          .into(_db.categories)
          .insert(
            CategoriesCompanion.insert(
              id: newId(),
              type: type,
              name: name,
              icon: icon,
              color: color,
              position: _nextPosition(categories.map((c) => c.position)),
              updatedAt: clock.now(),
            ),
          );
    } else {
      await _writeCategory(
        id,
        CategoriesCompanion(
          name: Value(name),
          icon: Value(icon),
          color: Value(color),
        ),
      );
    }
    await _refresh();
  }

  Future<void> reorderCategories(List<String> ids) async {
    await _db.transaction(() async {
      for (final (i, id) in ids.indexed) {
        await _writeCategory(id, CategoriesCompanion(position: Value(i)));
      }
    });
    await _refresh();
  }

  Future<void> setCategoryArchived(String id, bool archived) async {
    await _writeCategory(id, CategoriesCompanion(archived: Value(archived)));
    await _refresh();
  }

  /// How many records use this category, the ones in the trash included.
  int categoryUses(String id) =>
      [...entries, ...trash].where((e) => e.categoryId == id).length;

  /// Removes a category. Its records go to [moveTo], which must be given when
  /// there are some.
  Future<void> removeCategory(String id, {String? moveTo}) async {
    await _db.transaction(() async {
      if (moveTo != null) {
        await (_db.update(
          _db.entries,
        )..where((e) => e.categoryId.equals(id))).write(
          EntriesCompanion(
            categoryId: Value(moveTo),
            updatedAt: Value(clock.now()),
          ),
        );
      }
      await (_db.delete(_db.categories)..where((c) => c.id.equals(id))).go();
    });
    await _refresh();
  }

  Future<void> _writeCategory(String id, CategoriesCompanion change) =>
      (_db.update(_db.categories)..where((c) => c.id.equals(id))).write(
        change.copyWith(updatedAt: Value(clock.now())),
      );

  // Tags

  /// Adds a tag and returns its ID. A name that exists already, in any mix of
  /// capitals, returns the tag that has it.
  Future<String> addTag(String name) async {
    for (final t in tags) {
      if (t.name.toLowerCase() == name.toLowerCase()) return t.id;
    }
    final id = newId();
    await _db
        .into(_db.tags)
        .insert(
          TagsCompanion.insert(id: id, name: name, updatedAt: clock.now()),
        );
    await _refresh();
    return id;
  }

  Future<void> renameTag(String id, String name) async {
    await (_db.update(_db.tags)..where((t) => t.id.equals(id))).write(
      TagsCompanion(name: Value(name), updatedAt: Value(clock.now())),
    );
    await _refresh();
  }

  /// Removes a tag, and takes it off every record that has it.
  Future<void> removeTag(String id) async {
    final tagged = [
      for (final e in [...entries, ...trash])
        if (e.tagIds.contains(id)) e.id,
    ];
    await _db.transaction(() async {
      await (_db.update(_db.entries)..where((e) => e.id.isIn(tagged))).write(
        EntriesCompanion(updatedAt: Value(clock.now())),
      );
      await (_db.delete(_db.tags)..where((t) => t.id.equals(id))).go();
    });
    await _refresh();
  }

  int tagUses(String id) => entries.where((e) => e.tagIds.contains(id)).length;

  // Settings

  /// False until a currency has been picked, which happens on first opening.
  bool get isSetUp => _settings.containsKey('currency');
  Currency get currency => currencyByCode(_settings['currency']);
  String get theme => _settings['theme'] ?? 'magpie';

  /// `system`, `light` or `dark`.
  String get brightness => _settings['brightness'] ?? 'system';

  /// The account to start a new record with.
  AccountRow get defaultAccount {
    final last = account(_settings['lastAccount']);
    return last != null && !last.archived ? last : activeAccounts.first;
  }

  Future<void> setCurrency(String code) => _set('currency', code);
  Future<void> setTheme(String name) => _set('theme', name);
  Future<void> setBrightness(String value) => _set('brightness', value);

  Future<void> _set(String key, String value) async {
    await _put(key, value);
    await _refresh();
  }

  Future<void> _put(String key, String value) => _db
      .into(_db.settings)
      .insertOnConflictUpdate(SettingsCompanion.insert(key: key, value: value));

  int _nextPosition(Iterable<int> positions) =>
      positions.fold(-1, (a, b) => max(a, b)) + 1;

  String _localTime(DateTime d) {
    String two(int n) => n.toString().padLeft(2, '0');
    return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}'
        'T${two(d.hour)}:${two(d.minute)}';
  }
}
