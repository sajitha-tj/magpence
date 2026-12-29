import '../domain/entry.dart';
import '../domain/sheet.dart';
import 'store.dart';

/// One record that an import would add.
class PlannedRecord {
  const PlannedRecord(
    this._source,
    this.accountId,
    this._toId,
    this._categoryId,
    this._tagIds,
    this.id,
  );

  final SheetRecord _source;

  // Null for one that the import has to add first.
  final String? accountId;
  final String? _toId;
  final String? _categoryId;
  final Map<String, String?> _tagIds;

  /// The ID it had in Magpence before, or null for a new one.
  final String? id;

  EntryType get type => _source.type;
  int get amount => _source.amount;
  DateTime get when => _source.when;

  Entry toEntry({
    required String id,
    required String? Function(String name) account,
    required String? Function(EntryType type, String name) category,
    required String? Function(String name) tag,
  }) => Entry(
    id: id,
    type: type,
    amount: amount,
    accountId: accountId ?? account(_source.account!)!,
    toAccountId: _source.toAccount == null
        ? null
        : _toId ?? account(_source.toAccount!)!,
    categoryId: type == EntryType.transfer
        ? null
        : _categoryId ?? category(type, _source.category!)!,
    when: when,
    note: _source.note,
    tagIds: [
      for (final MapEntry(key: name, value: id) in _tagIds.entries)
        id ?? tag(name)!,
    ],
  );
}

/// What an import would do, worked out before anything is saved.
class ImportPlan {
  const ImportPlan({
    required this.fresh,
    required this.likely,
    required this.known,
    required this.different,
    required this.problems,
    required this.newAccounts,
    required this.newCategories,
    required this.newTags,
    this.addLikely = false,
  });

  /// Compares what a file holds with what is in the app.
  factory ImportPlan.of(
    AppStore store,
    SheetReading reading, {
    bool addLikely = false,
  }) {
    final accounts = <String, String>{};
    // An account that is in use goes before an archived one with its name.
    for (final a in [
      ...store.accounts.where((a) => a.archived),
      ...store.activeAccounts.reversed,
    ]) {
      accounts[nameKey(a.name)] = a.id;
    }
    final categories = <(EntryType, String), String>{};
    for (final c in [
      ...store.categories.where((c) => c.archived),
      ...store.categories.where((c) => !c.archived).toList().reversed,
    ]) {
      categories[(c.type, nameKey(c.name))] = c.id;
    }
    final tags = {for (final t in store.tags) nameKey(t.name): t.id};
    final byId = {
      for (final e in store.entries.followedBy(store.pending)) e.id: e,
    };

    // Each record in the app can stand for one row at most, so that a file
    // with two equal coffees still adds the second.
    String keyOf(EntryType type, int amount, DateTime d) =>
        '${type.name} $amount ${d.year}-${d.month}-${d.day}';
    final alike = <String, List<Entry>>{};
    for (final e in store.entries) {
      (alike[keyOf(e.type, e.amount, e.when)] ??= []).add(e);
    }
    for (final r in reading.records) {
      if (r.id != null) {
        alike[keyOf(r.type, r.amount, r.when)]?.removeWhere(
          (e) => e.id == r.id,
        );
      }
    }

    final fresh = <PlannedRecord>[], likely = <PlannedRecord>[];
    var known = 0, different = 0;
    final newAccounts = <String, String>{};
    final newCategories = <(EntryType, String), String>{};
    final newTags = <String, String>{};
    for (final r in reading.records) {
      final categoryName = r.category;
      final planned = PlannedRecord(
        r,
        r.account == null
            ? store.defaultAccount.id
            : accounts[nameKey(r.account!)],
        r.toAccount == null ? null : accounts[nameKey(r.toAccount!)],
        r.type == EntryType.transfer
            ? null
            : categoryName == null
            ? _otherCategory(store, r.type)
            : categories[(r.type, nameKey(categoryName))],
        {for (final t in r.tags) t: tags[nameKey(t)]},
        r.id,
      );
      final same = byId[r.id];
      if (same != null) {
        _matches(store, same, planned, r) ? known++ : different++;
        continue;
      }
      final twins = r.id != null
          ? null
          : alike[keyOf(r.type, r.amount, r.when)];
      final twin = twins?.indexWhere(
        (e) =>
            (!r.hasTime ||
                (e.when.hour == r.when.hour &&
                    e.when.minute == r.when.minute)) &&
            (r.note.isEmpty || nameKey(e.note) == nameKey(r.note)),
      );
      final isLikely = twin != null && twin >= 0;
      if (isLikely) twins!.removeAt(twin);
      (isLikely ? likely : fresh).add(planned);
      if (isLikely && !addLikely) continue;
      for (final name in [r.account, r.toAccount]) {
        if (name != null && !accounts.containsKey(nameKey(name))) {
          newAccounts.putIfAbsent(nameKey(name), () => name);
        }
      }
      if (planned._categoryId == null && r.type != EntryType.transfer) {
        newCategories.putIfAbsent((
          r.type,
          nameKey(categoryName!),
        ), () => categoryName);
      }
      for (final t in r.tags) {
        if (!tags.containsKey(nameKey(t))) {
          newTags.putIfAbsent(nameKey(t), () => t);
        }
      }
    }
    return ImportPlan(
      fresh: fresh,
      likely: likely,
      known: known,
      different: different,
      problems: reading.problems,
      newAccounts: [...newAccounts.values],
      newCategories: [
        for (final MapEntry(key: (type, _), :value) in newCategories.entries)
          (type, value),
      ],
      newTags: [...newTags.values],
      addLikely: addLikely,
    );
  }

  final List<PlannedRecord> fresh;

  /// Rows without an ID that look like a record in the app.
  final List<PlannedRecord> likely;

  /// How many are in the app already, just as in the file.
  final int known;

  /// How many are in the app already, but not as in the file.
  final int different;
  final List<(int, String)> problems;
  final List<String> newAccounts;
  final List<(EntryType, String)> newCategories;
  final List<String> newTags;
  final bool addLikely;

  List<PlannedRecord> get toAdd => [...fresh, if (addLikely) ...likely];

  Totals get totals {
    var income = 0, expense = 0;
    for (final r in toAdd) {
      if (r.type == EntryType.income) income += r.amount;
      if (r.type == EntryType.expense) expense += r.amount;
    }
    return Totals(income, expense);
  }
}

/// The category for a row without one: Other, or else the last in the list.
String _otherCategory(AppStore store, EntryType type) {
  final all = store.activeCategories(type);
  final other = all.where((c) => nameKey(c.name) == 'other').firstOrNull;
  if (other != null) return other.id;
  return all.isNotEmpty
      ? all.last.id
      : store.categories.lastWhere((c) => c.type == type).id;
}

bool _matches(AppStore store, Entry e, PlannedRecord p, SheetRecord r) =>
    e.type == p.type &&
    e.amount == p.amount &&
    e.when == p.when &&
    e.note.trim() == r.note &&
    nameKey(store.account(e.accountId)!.name) ==
        nameKey(r.account ?? store.account(e.accountId)!.name) &&
    nameKey(store.account(e.toAccountId)?.name ?? '') ==
        nameKey(r.toAccount ?? '') &&
    (r.category == null ||
        nameKey(store.category(e.categoryId)?.name ?? '') ==
            nameKey(r.category!)) &&
    {for (final id in e.tagIds) nameKey(store.tag(id)!.name)}
        .difference({for (final t in r.tags) nameKey(t)})
        .isEmpty &&
    e.tagIds.length == r.tags.length;
