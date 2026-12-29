import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/sheet.dart';
import 'database.dart';
import 'store.dart';

/// One record that an import would add.
class PlannedRecord {
  const PlannedRecord(
    this._source,
    this.accountId,
    this._toId,
    this._categoryId,
    this._tagIds,
    this.id, {
    required this.counts,
    this.toAmount,
  });

  final SheetRecord _source;

  // Null for one that the import has to add first.
  final String? accountId;
  final String? _toId;
  final String? _categoryId;
  final Map<String, String?> _tagIds;

  /// The ID it had in Magpence before, or null for a new one.
  final String? id;

  /// What it counts as, or null when it is neither income nor an expense.
  final EntryType? counts;

  /// What arrives, when that is in another currency.
  final int? toAmount;

  /// The amount that counts.
  int get countedAmount =>
      type == EntryType.transfer && counts == EntryType.income
      ? toAmount ?? amount
      : amount;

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
    toAmount: toAmount,
    // One in a separate account has a category too, but counts as nothing.
    categoryId: switch (type == EntryType.transfer ? counts : type) {
      null => null,
      final kind => _categoryId ?? category(kind, _source.category!)!,
    },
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
    this.separate = const {},
    this.locked = const [],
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
      for (final e in store.records.followedBy(store.waiting)) e.id: e,
    };
    final inTrash = {for (final e in store.trash) e.id: e};

    // Each record in the app can stand for one row at most, so that a file
    // with two equal coffees still adds the second.
    String keyOf(EntryType type, int amount, DateTime d) =>
        '${type.name} $amount ${d.year}-${d.month}-${d.day}';
    final alike = <String, List<Entry>>{};
    for (final e in store.records) {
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
    // The new accounts that are kept separate, with their currency.
    final separate = <String, String?>{};
    final problems = [...reading.problems];
    final locked = <String, AccountRow>{};
    final own = store.currency.code;
    for (final r in reading.records) {
      final categoryName = r.category;
      final transfer = r.type == EntryType.transfer;

      // Whether an account is kept separate, and its currency.
      (bool, String) kindOf(String? name, String? currency) {
        final key = nameKey(name ?? '');
        final id = name == null ? store.defaultAccount.id : accounts[key];
        if (id != null) {
          return (store.isSeparate(id), store.currencyOf(id).code);
        }
        if (separate.containsKey(key)) return (true, separate[key] ?? own);
        if (newAccounts.containsKey(key) || !r.separate.contains(key)) {
          return (false, own);
        }
        return (true, currency ?? own);
      }

      final (fromSeparate, from) = kindOf(r.account, r.currency);
      final (toSeparate, to) = transfer
          ? kindOf(r.toAccount, r.receivedCurrency)
          : (false, from);
      final wrong = _problemWith(
        r,
        own,
        from: (r.account, fromSeparate, from),
        to: transfer ? (r.toAccount, toSeparate, to) : null,
      );
      if (wrong != null) {
        problems.add((r.row, wrong));
        continue;
      }
      final counts = !transfer
          ? (fromSeparate ? null : r.type)
          : fromSeparate == toSeparate
          ? null
          : fromSeparate
          ? EntryType.income
          : EntryType.expense;
      final categoryType = transfer ? counts : r.type;
      final planned = PlannedRecord(
        r,
        r.account == null
            ? store.defaultAccount.id
            : accounts[nameKey(r.account!)],
        r.toAccount == null ? null : accounts[nameKey(r.toAccount!)],
        categoryType == null
            ? null
            : categoryName == null
            ? store.otherCategory(categoryType)
            : categories[(categoryType, nameKey(categoryName))],
        {for (final t in r.tags) t: tags[nameKey(t)]},
        r.id,
        counts: counts,
        toAmount: from == to ? null : r.received,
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
      final archived = {
        for (final id in [planned.accountId, planned._toId])
          if (store.account(id) case final a? when a.archived) a.id: a,
        // It would come out of the trash.
        if (inTrash[r.id] case final e?)
          for (final a in store.archivedIn(e)) a.id: a,
      };
      if (archived.isNotEmpty) {
        locked.addAll(archived);
        final names = archived.values.map((a) => a.name).join(' and ');
        isLikely
            ? known++
            : problems.add((
                r.row,
                '$names ${archived.length == 1 ? 'is' : 'are'} archived',
              ));
        continue;
      }
      (isLikely ? likely : fresh).add(planned);
      if (isLikely && !addLikely) continue;
      for (final name in [r.account, r.toAccount]) {
        if (name != null && !accounts.containsKey(nameKey(name))) {
          newAccounts.putIfAbsent(nameKey(name), () => name);
          final (isSeparate, code) = name == r.account
              ? (fromSeparate, from)
              : (toSeparate, to);
          if (isSeparate) separate[nameKey(name)] = code == own ? null : code;
        }
      }
      if (planned._categoryId == null && categoryType != null) {
        newCategories.putIfAbsent((
          categoryType,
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
      problems: problems..sort((a, b) => a.$1.compareTo(b.$1)),
      newAccounts: [...newAccounts.values],
      newCategories: [
        for (final MapEntry(key: (type, _), :value) in newCategories.entries)
          (type, value),
      ],
      newTags: [...newTags.values],
      separate: separate,
      locked: [...locked.values],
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

  /// The archived accounts that rows are left out for.
  final List<AccountRow> locked;
  final List<String> newAccounts;

  /// The new accounts that are kept separate, by [nameKey], with their currency
  /// where that isn't the one of the app.
  final Map<String, String?> separate;
  final List<(EntryType, String)> newCategories;
  final List<String> newTags;
  final bool addLikely;

  List<PlannedRecord> get toAdd => [...fresh, if (addLikely) ...likely];

  Totals get totals {
    var income = 0, expense = 0;
    for (final r in toAdd) {
      if (r.counts == EntryType.income) income += r.countedAmount;
      if (r.counts == EntryType.expense) expense += r.countedAmount;
    }
    return Totals(income, expense);
  }
}

/// Why a row can't be added because of the currencies in it, or null.
String? _problemWith(
  SheetRecord r,
  String own, {
  required (String?, bool, String) from,
  required (String?, bool, String)? to,
}) {
  for (final (side, given) in [(from, r.currency), (to, r.receivedCurrency)]) {
    if (side == null) continue;
    final (name, separate, currency) = side;
    if (!currencies.any((c) => c.code == currency)) {
      return 'The currency is “$currency”';
    }
    // An ordinary account takes the amounts as they are, whatever currency the
    // file is in. The app says so before anything is added.
    final marked = r.separate.contains(nameKey(name ?? ''));
    if (given != null && given != currency && (currency != own || marked)) {
      return 'The amount is in $given, and $name is in $currency';
    }
  }
  if (to != null && from.$3 != to.$3 && r.received == null) {
    return 'It doesn’t say how much arrived in ${to.$1}';
  }
  return null;
}

bool _matches(AppStore store, Entry e, PlannedRecord p, SheetRecord r) =>
    e.type == p.type &&
    e.amount == p.amount &&
    e.toAmount == p.toAmount &&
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
