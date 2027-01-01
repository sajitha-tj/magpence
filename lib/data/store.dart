import 'dart:async';
import 'dart:io' show SocketException;
import 'dart:math';

import 'package:clock/clock.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../domain/budget.dart';
import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/home_cards.dart';
import '../domain/interest.dart';
import '../domain/rate.dart';
import '../domain/rate_text.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import '../domain/recurring.dart';
import '../domain/reminders.dart';
import '../domain/sheet.dart';
import 'backup.dart';
import 'database.dart';
import 'import_plan.dart';
import 'live_rates.dart';

/// How long a deleted record can still be brought back.
const trashDays = 30;

String newId() {
  final random = Random.secure();
  return [
    for (var i = 0; i < 16; i++)
      random.nextInt(256).toRadixString(16).padLeft(2, '0'),
  ].join();
}

/// What was in the app before a restore or an import.
class KeptCopy {
  const KeptCopy({
    required this.id,
    required this.beforeImport,
    required this.madeAt,
    required this.records,
  });

  final String id;

  /// Made before an import, and not before a restore.
  final bool beforeImport;
  final DateTime madeAt;
  final int records;
}

/// Everything the screens show, read from the phone's database. Each change is
/// saved first, and the screens then update from what was saved.
class AppStore extends ChangeNotifier {
  AppStore(this._db, {this.fetch = fetchText});

  final AppDatabase _db;

  /// Opens a page on the internet. Tests put their own in its place.
  final FetchText fetch;

  /// All accounts, categories and tags, archived ones included.
  List<AccountRow> accounts = const [];
  List<CategoryRow> categories = const [];
  List<TagRow> tags = const [];

  /// Every record as it was saved, newest first, those of separate accounts
  /// included.
  List<Entry> records = const [];

  /// What counts as income and spending, newest first. Records of separate
  /// accounts are left out, and money moved between one of those and an
  /// ordinary account is an income or an expense.
  List<Entry> entries = const [];

  /// Records that wait for approval, the oldest first, those of archived
  /// accounts included.
  List<Entry> waiting = const [];

  /// The ones that can be approved now.
  List<Entry> pending = const [];

  /// Every record there is, by its ID.
  Map<String, Entry> _byId = const {};

  /// Bills and income that repeat, by name.
  List<Recurring> recurring = const [];

  /// Budgets to start a month from, by name.
  List<Budget> templates = const [];

  /// Deleted records, the most recently deleted first.
  List<Entry> trash = const [];

  /// What was in the app before each restore and import, the newest first.
  List<KeptCopy> keptCopies = const [];

  Map<String, String> _settings = const {};
  Map<String, int> _balances = const {};
  Map<String, AccountRow> _accountById = const {};
  Map<String, CategoryRow> _categoryById = const {};
  Map<String, TagRow> _tagById = const {};
  Map<String, Budget> _budgets = const {};
  Map<String, ExchangeRateRow> _rates = const {};

  Future<void> load() async {
    final limit = clock.now().subtract(const Duration(days: trashDays));
    await (_db.delete(
      _db.entries,
    )..where((e) => e.deletedAt.isSmallerThanValue(limit))).go();
    await (_db.delete(
      _db.keptCopies,
    )..where((c) => c.madeAt.isSmallerThanValue(limit))).go();
    await _refresh();
    await catchUp();
  }

  /// Adds the recurring records and the interest that are due, and starts a new
  /// month with the automatic budget. The app calls this whenever it is opened.
  Future<void> catchUp() async {
    unawaited(refreshRates());
    await _addAllDue();
  }

  /// The app can have been open since the day before, so whatever ends interest
  /// does this first. It would be too late after that.
  Future<void> _addAllDue() async {
    await _seeTime();
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);
    final due = [
      for (final r in recurring)
        if (!hasStopped(r) && (r.addedUntil?.isBefore(today) ?? true)) r,
    ];
    for (final r in due) {
      // One that fails is tried again the next time, and never keeps the app
      // from opening.
      try {
        await _db.transaction(() => _addDue(r, today));
      } catch (e) {
        _logFailure('Recurring', e);
      }
    }
    final month = budgetId(now);
    final template = _settings['budgetMonth'] == month
        ? null
        : templates.where((t) => t.automatic).firstOrNull;
    if (template != null) {
      await _db.transaction(() async {
        if (budget(month) == null) await _putBudget(template.forMonth(month));
        await _put('budgetMonth', month);
      });
    }
    if (due.isNotEmpty || template != null) await _refresh();
    // After the ones above, as they change what the accounts held.
    await _addInterest();
  }

  static Entry _entryOf(EntryRow r, [List<String> tagIds = const []]) => Entry(
    id: r.id,
    type: r.type,
    amount: r.amount,
    accountId: r.accountId,
    toAccountId: r.toAccountId,
    categoryId: r.categoryId,
    when: DateTime.parse(r.localTime),
    note: r.note,
    tagIds: tagIds,
    source: r.source,
    pending: r.pending,
    deletedAt: r.deletedAt,
    toAmount: r.toAmount,
  );

  /// All categories. Only a backup that someone changed has none for income or
  /// for expenses, and then these bring the ones back that nothing works
  /// without.
  Future<List<CategoryRow>> _readCategories() async {
    final read = _db.select(_db.categories)
      ..orderBy([(t) => OrderingTerm.asc(t.position)]);
    final all = await read.get();
    final missing = [
      for (final MapEntry(key: type, value: list) in starterCategories.entries)
        if (!all.any((c) => c.type == type))
          for (final (n, c) in list.indexed)
            if (c.id == 'other' || '${type.name}-${c.id}' == _interestCategory)
              CategoriesCompanion.insert(
                // One of the other kind can have the id.
                id: all.any((o) => o.id == '${type.name}-${c.id}')
                    ? newId()
                    : '${type.name}-${c.id}',
                type: type,
                name: c.name,
                icon: c.icon,
                color: c.color,
                position: n,
                updatedAt: clock.now(),
              ),
    ];
    if (missing.isEmpty) return all;
    await _db.batch((b) => b.insertAll(_db.categories, missing));
    return read.get();
  }

  Future<void> _refresh() async {
    accounts = await (_db.select(
      _db.accounts,
    )..orderBy([(t) => OrderingTerm.asc(t.position)])).get();
    categories = await _readCategories();
    tags = await _db.select(_db.tags).get()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    _settings = {
      for (final s in await _db.select(_db.settings).get()) s.key: s.value,
    };

    final copies = _db.keptCopies;
    final read = _db.selectOnly(copies)
      ..addColumns([copies.id, copies.reason, copies.madeAt, copies.records])
      ..orderBy([OrderingTerm.desc(copies.madeAt)]);
    keptCopies = [
      for (final c in await read.get())
        KeptCopy(
          id: c.read(copies.id)!,
          beforeImport: c.read(copies.reason) == 'import',
          madeAt: c.read(copies.madeAt)!,
          records: c.read(copies.records)!,
        ),
    ];

    final tagIds = <String, List<String>>{};
    for (final t in await _db.select(_db.entryTags).get()) {
      (tagIds[t.entryId] ??= []).add(t.tagId);
    }
    for (final t in await _db.select(_db.recurringTags).get()) {
      (tagIds[t.recurringId] ??= []).add(t.tagId);
    }
    final all = [
      for (final r in await _db.select(_db.entries).get())
        _entryOf(r, tagIds[r.id] ?? const []),
    ];
    records = all.where((e) => e.deletedAt == null && !e.pending).toList()
      ..sort((a, b) {
        final byTime = b.when.compareTo(a.when);
        return byTime != 0 ? byTime : b.id.compareTo(a.id);
      });
    _accountById = {for (final a in accounts) a.id: a};
    await _workOutWaiting(all);
    waiting =
        all
            .where(
              (e) =>
                  e.deletedAt == null &&
                  e.pending &&
                  (e.amount > 0 || !e.isInterest),
            )
            .toList()
          ..sort((a, b) => a.when.compareTo(b.when));
    trash = all.where((e) => e.deletedAt != null).toList()
      ..sort((a, b) => b.deletedAt!.compareTo(a.deletedAt!));

    _categoryById = {for (final c in categories) c.id: c};
    _tagById = {for (final t in tags) t.id: t};
    _byId = {for (final e in all) e.id: e};
    pending = waiting.where((e) => !isLocked(e)).toList();
    entries = [for (final e in records) ?_counted(e)];
    _rates = {
      for (final r in await _db.select(_db.exchangeRates).get())
        if (r.base == currency.code) r.currency: r,
    };
    recurring =
        [
          for (final r in await _db.select(_db.recurringItems).get())
            Recurring(
              id: r.id,
              type: r.type,
              amount: r.amount,
              accountId: r.accountId,
              toAccountId: r.toAccountId,
              categoryId: r.categoryId,
              note: r.note,
              tagIds: tagIds[r.id] ?? const [],
              start: DateTime.parse(r.startDate),
              repeat: r.repeat,
              every: r.every,
              end: r.endDate == null ? null : DateTime.parse(r.endDate!),
              asks: r.asks,
              paused: r.paused,
              remind: r.remind,
              addedUntil: r.addedUntil == null
                  ? null
                  : DateTime.parse(r.addedUntil!),
            ),
        ]..sort(
          (a, b) => nameOf(a).toLowerCase().compareTo(nameOf(b).toLowerCase()),
        );

    final limits = <String, Map<String, int?>>{};
    for (final c in await _db.select(_db.budgetCategories).get()) {
      (limits[c.budgetId] ??= {})[c.categoryId] = c.spendingLimit;
    }
    final budgets = [
      for (final b in await _db.select(_db.budgets).get())
        Budget(
          id: b.id,
          name: b.name,
          limit: b.spendingLimit,
          categories: limits[b.id] ?? const {},
          setAside: b.setAside,
          automatic: b.automatic,
        ),
    ];
    templates = budgets.where((b) => b.isTemplate).toList()
      ..sort((a, b) => a.name!.toLowerCase().compareTo(b.name!.toLowerCase()));
    _budgets = {
      for (final b in budgets)
        if (!b.isTemplate) b.id: b,
    };

    final balances = {for (final a in accounts) a.id: a.openingBalance};
    for (final e in records) {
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

  /// How many budgets there are, templates included.
  int get budgetCount => _budgets.length + templates.length;

  /// The budget of a month, from an ID that [budgetId] made.
  Budget? budget(String month) => _budgets[month];

  /// How the month that [date] is in is going, or null without a budget.
  BudgetStatus? budgetStatus(DateTime date) {
    final b = budget(budgetId(date));
    return b == null ? null : statusOf(b, date);
  }

  BudgetStatus statusOf(Budget b, DateTime month) => BudgetStatus(
    b,
    year: month.year,
    month: month.month,
    now: clock.now(),
    entries: entries,
    pending: pendingCounted,
    recurring: recurringCounted,
  );

  /// How the records that wait will count, without the ones that won't.
  Iterable<Entry> get pendingCounted => pending.map(_counted).nonNulls;

  /// What a recurring record is called: its note, or else its category or where
  /// it goes.
  String nameOf(Recurring r) =>
      _nameOf(r.note, r.type, r.categoryId, r.toAccountId);

  /// The same for a record.
  String nameOfEntry(Entry e) =>
      _nameOf(e.note, e.type, e.categoryId, e.toAccountId);

  String _nameOf(String note, EntryType type, String? categoryId, String? to) =>
      note.isNotEmpty
      ? note
      : type == EntryType.transfer
      ? 'Transfer to ${account(to)?.name ?? ''}'
      : category(categoryId)?.name ?? '';

  int balanceOf(String accountId) => _balances[accountId] ?? 0;

  List<AccountRow> get activeAccounts =>
      accounts.where((a) => !a.archived).toList();

  /// The accounts in use that count. There is always at least one.
  List<AccountRow> get ordinaryAccounts =>
      activeAccounts.where((a) => !a.separate).toList();

  /// The accounts in use that are kept separate.
  List<AccountRow> get separateAccounts =>
      activeAccounts.where((a) => a.separate).toList();

  /// The archived accounts that [e] is in, on either side. While there is one,
  /// nothing can change the record.
  List<AccountRow> archivedIn(Entry e) => [
    for (final id in {
      (e.original ?? e).accountId,
      ?(e.original ?? e).toAccountId,
    })
      if (account(id) case final a? when a.archived) a,
  ];

  bool isLocked(Entry e) => archivedIn(e).isNotEmpty;

  /// Refuses to change the record [id] while an account of it is archived, or
  /// to change it into [next] when that is in one. The screens never ask for
  /// that. This reads the database, in the transaction of the change, since an
  /// account can be archived just before it.
  Future<void> _checkOpen(String id, [Entry? next]) async {
    final archived = {
      for (final a in await (_db.select(
        _db.accounts,
      )..where((a) => a.archived.equals(true))).get())
        a.id,
    };
    if (archived.isEmpty) return;
    final old = await (_db.select(
      _db.entries,
    )..where((e) => e.id.equals(id))).getSingleOrNull();
    if ({
      old?.accountId,
      old?.toAccountId,
      next?.accountId,
      next?.toAccountId,
    }.any(archived.contains)) {
      throw StateError('The account of this record is archived');
    }
  }

  Future<bool> _isArchived(String? accountId) async =>
      (await (_db.select(
            _db.accounts,
          )..where((a) => a.id.equalsNullable(accountId))).getSingleOrNull())
          ?.archived ??
      false;

  /// Whether a recurring record adds nothing now: it is paused, or an account
  /// of it is archived.
  bool hasStopped(Recurring r) => r.paused || stoppedBy(r) != null;

  /// The archived account that a recurring record is in, on either side.
  AccountRow? stoppedBy(Recurring r) => [
    account(r.accountId),
    account(r.toAccountId),
  ].nonNulls.where((a) => a.archived).firstOrNull;

  static bool _isIn(Recurring r, String accountId) =>
      r.accountId == accountId || r.toAccountId == accountId;

  bool isSeparate(String? id) => account(id)?.separate ?? false;

  Currency currencyOf(String? accountId) {
    final code = account(accountId)?.currency;
    return code == null ? currency : currencyByCode(code);
  }

  /// Whether money moved from one account to another counts as income, as an
  /// expense or, when this is null, as neither.
  EntryType? countsAs(String? from, String? to) =>
      isSeparate(from) == isSeparate(to)
      ? null
      : isSeparate(from)
      ? EntryType.income
      : EntryType.expense;

  /// The category of a recurring record, or null for a transfer that counts as
  /// neither income nor spending.
  String? categoryOf(Recurring r) {
    if (r.type != EntryType.transfer) return r.categoryId;
    final counts = countsAs(r.accountId, r.toAccountId);
    return counts == null ? null : _fitting(r.categoryId, counts);
  }

  /// The category [id] if it is one for [type]. An account can become separate
  /// after it was picked.
  String _fitting(String? id, EntryType type) =>
      category(id)?.type == type ? id! : otherCategory(type);

  /// What repeats and adds records now, as the income and the spending that it
  /// counts as. A transfer whose amount nobody knows is left out.
  Iterable<Recurring> get recurringCounted sync* {
    for (final r in recurring) {
      if (hasStopped(r)) continue;
      if (r.type != EntryType.transfer) {
        if (!isSeparate(r.accountId)) yield r;
        continue;
      }
      final type = countsAs(r.accountId, r.toAccountId);
      if (type == null) continue;
      final isIncome = type == EntryType.income;
      final amount = isIncome ? r.amount : sentFor(r);
      if (amount == null) continue;
      yield Recurring(
        id: r.id,
        type: type,
        amount: amount,
        accountId: isIncome ? r.toAccountId! : r.accountId,
        categoryId: categoryOf(r)!,
        note: r.note,
        tagIds: r.tagIds,
        start: r.start,
        repeat: r.repeat,
        every: r.every,
        end: r.end,
        asks: asksFirst(r),
        remind: false,
        addedUntil: r.addedUntil,
      );
    }
  }

  /// What has to be sent for the amount of a recurring transfer to arrive, with
  /// the rates of now. Null when one is missing.
  int? sentFor(Recurring r) =>
      converted(r.amount, currencyOf(r.toAccountId), currencyOf(r.accountId));

  /// Whether the records of [r] wait. They always do when nobody knows how much
  /// has to be sent.
  bool asksFirst(Recurring r) =>
      r.asks || r.type == EntryType.transfer && sentFor(r) == null;

  /// Whether the amounts of a transfer that waits have to be filled in first.
  /// The currency of the app can have changed since it was added.
  bool needsAmounts(Entry e) =>
      e.type == EntryType.transfer &&
      (e.amount <= 0 ||
          e.toAmount == null &&
              currencyOf(e.accountId).code != currencyOf(e.toAccountId).code);

  /// How a record counts, or null when it doesn't.
  Entry? _counted(Entry e) {
    if (e.type != EntryType.transfer) return isSeparate(e.accountId) ? null : e;
    final type = countsAs(e.accountId, e.toAccountId);
    if (type == null) return isSeparate(e.accountId) ? null : e;
    return e.asCounted(type, _fitting(e.categoryId, type));
  }

  /// The category for a record without one: Other, or else the last one.
  String otherCategory(EntryType type) {
    final all = activeCategories(type);
    return all
            .where((c) => c.name.trim().toLowerCase() == 'other')
            .firstOrNull
            ?.id ??
        (all.isNotEmpty
                ? all.last
                : categories.lastWhere((c) => c.type == type))
            .id;
  }

  List<CategoryRow> activeCategories(EntryType type) =>
      categories.where((c) => c.type == type && !c.archived).toList();

  /// The words of an entry that a search looks through.
  String searchText(Entry e) => [
    e.note,
    category(e.categoryId)?.name ?? '',
    for (final id in e.tagIds) tag(id)?.name ?? '',
  ].join(' ');

  // Records

  /// Saves a record. [closes] is a deposit that has matured, whose question is
  /// answered with it.
  Future<void> saveEntry(Entry e, {String? closes}) async {
    if (closes != null) await _addAllDue();
    await _db.transaction(() async {
      await _putEntry(e);
      if (closes != null) await _setEarning(closes, false);
      if (!isSeparate(e.accountId)) await _put('lastAccount', e.accountId);
      final counts = e.type == EntryType.transfer
          ? countsAs(e.accountId, e.toAccountId)
          : null;
      if (counts != null && e.categoryId != null) {
        await _put('moved.${counts.name}', e.categoryId!);
      }
    });
    await _refresh();
  }

  Future<void> _putEntry(Entry e) async {
    // Neither into an archived account, nor out of one.
    await _checkOpen(e.id, e);
    await _seeTime();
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
            pending: Value(e.pending),
            toAmount: Value(e.toAmount),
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
  }

  /// Counts a record that waited for approval.
  Future<void> approve(String entryId) => _setPending(entryId, false);

  /// Takes the approval back.
  Future<void> unapprove(String entryId) => _setPending(entryId, true);

  /// What waits in an account besides interest, and could be approved now.
  List<Entry> waitingIn(String id) => [
    for (final e in pending)
      if (!e.isInterest &&
          !isToCome(e) &&
          (e.accountId == id || e.toAccountId == id))
        e,
  ];

  /// Saves a record that waits or waited, as with [saveEntry]. New records don't
  /// start with its account after that.
  Future<void> saveWaiting(Entry e) async {
    await _db.transaction(() => _putEntry(e));
    await _refresh();
  }

  Future<void> _setPending(String entryId, bool pending) =>
      setAllPending([entryId], pending);

  /// Approves several records, or takes that back. Either all of them or none.
  Future<void> setAllPending(Iterable<String> ids, bool pending) async {
    if (!pending && ids.any((id) => (_byId[id]?.amount ?? 1) <= 0)) {
      throw StateError('This record has no amount yet');
    }
    await _db.transaction(() async {
      for (final id in ids) {
        await _checkOpen(id);
        await (_db.update(_db.entries)..where((e) => e.id.equals(id))).write(
          EntriesCompanion(
            pending: Value(pending),
            updatedAt: Value(clock.now()),
          ),
        );
      }
    });
    await _refresh();
  }

  Future<void> moveToTrash(String entryId) =>
      _setDeletedAt(entryId, clock.now());

  Future<void> restore(String entryId) => _setDeletedAt(entryId, null);

  Future<void> _setDeletedAt(String entryId, DateTime? at) async {
    await _db.transaction(() async {
      await _checkOpen(entryId);
      await (_db.update(_db.entries)..where((e) => e.id.equals(entryId))).write(
        EntriesCompanion(deletedAt: Value(at), updatedAt: Value(clock.now())),
      );
    });
    await _refresh();
  }

  /// Deletes a record for good. One in the trash counts nowhere, so that is
  /// possible in an archived account too. [reopens] is a deposit whose question
  /// was answered with it.
  Future<void> deleteForever(String entryId, {String? reopens}) async {
    final e = _byId[entryId];
    await _db.transaction(() async {
      if (e?.deletedAt == null) await _checkOpen(entryId);
      await (_db.delete(_db.entries)..where((e) => e.id.equals(entryId))).go();
      if (reopens != null) await _setEarning(reopens, true);
    });
    await _refresh();
  }

  // The yearly check of the balances

  /// The year to ask about, or null when there is nothing to ask. Home asks in
  /// January about the year before, until the person has answered.
  int? get yearToCheck {
    final now = clock.now();
    if (now.month != DateTime.january || _checkedYear == '${now.year - 1}') {
      return null;
    }
    return records.any((e) => e.when.year < now.year) ? now.year - 1 : null;
  }

  String? get _checkedYear => _settings['checkedYear'];

  /// The latest time that this phone's clock has shown. After flying west the
  /// clock is behind it for some hours, and records from just before the flight
  /// have a time that is still to come.
  DateTime get _latestTime {
    final now = clock.now();
    final seen = DateTime.tryParse(_settings[_seenTimeKey] ?? '');
    // Further ahead than any time zone, so the clock was wrong back then.
    if (seen == null || seen.difference(now) > const Duration(hours: 26)) {
      return now;
    }
    return seen.isAfter(now) ? seen : now;
  }

  static const _seenTimeKey = 'seenTime';

  Future<void> _seeTime() async {
    final latest = _localTime(_latestTime);
    if (_settings[_seenTimeKey] == latest) return;
    await _put(_seenTimeKey, latest);
    _settings = {..._settings, _seenTimeKey: latest};
  }

  /// Whether a record is about something that is still to come.
  bool isToCome(Entry e) => e.when.isAfter(_latestTime);

  /// What an account holds now, without the records that have a later date.
  int balanceNow(String accountId) {
    return records
        .where((e) => !isToCome(e))
        .fold(
          account(accountId)?.openingBalance ?? 0,
          (sum, e) => sum + e.effectOn(accountId),
        );
  }

  /// How much more an account really has than its records say, in its own
  /// currency.
  int unrecorded(String accountId, int real) {
    final currency = currencyOf(accountId);
    // Compared as it is shown, since the currency can have fewer decimals than
    // an amount that was saved before it was picked.
    final shown = parseAmount(
      editableNumber(balanceNow(accountId), currency),
      currency,
    );
    return real - (shown ?? balanceNow(accountId));
  }

  /// The records that make the balances of [year] right, given what the
  /// accounts [really] have. They go at the very end of that year.
  List<Entry> recordsForCheck(int year, Map<String, int> really) => [
    for (final MapEntry(key: id, value: real) in really.entries)
      if (unrecorded(id, real) case final amount when amount != 0)
        if (amount > 0 ? EntryType.income : EntryType.expense case final type)
          Entry(
            id: newId(),
            type: type,
            amount: amount.abs(),
            accountId: id,
            categoryId: otherCategory(type),
            when: DateTime(year, 12, 31, 23, 59),
            note: 'Unrecorded amounts in $year',
          ),
  ];

  /// Ends the check of [year] and adds [found]. Both are saved together, and
  /// nothing is added when the check has ended already.
  Future<void> finishCheck(int year, [List<Entry> found = const []]) async {
    await _db.transaction(() async {
      final last = await (_db.select(
        _db.settings,
      )..where((s) => s.key.equals('checkedYear'))).getSingleOrNull();
      if (last?.value == '$year') return;
      for (final e in found) {
        await _putEntry(e);
      }
      await _put('checkedYear', '$year');
    });
    await _refresh();
  }

  /// Asks again after the check was skipped.
  Future<void> reopenCheck() => _set('checkedYear', '');

  // Accounts

  Future<void> saveAccount({
    String? id,
    required String name,
    required String icon,
    required int openingBalance,
    String? currency,
    bool separate = false,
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
              currency: Value(currency),
              separate: Value(separate),
            ),
          );
    } else {
      await _db.transaction(() async {
        if (await _isArchived(id)) throw StateError('This account is archived');
        await _writeAccount(
          id,
          AccountsCompanion(
            name: Value(name),
            icon: Value(icon),
            openingBalance: Value(openingBalance),
            currency: Value(currency),
            separate: Value(separate),
          ),
        );
      });
    }
    await _refresh();
    unawaited(refreshRates(currency));
  }

  /// Archives an account, which locks its records. What repeats in it stops,
  /// or goes on in the account [moveTo] together with what waits for approval.
  /// Interest that waits stays, as the bank paid it into this one, and so does a
  /// transfer from or to [moveTo] itself.
  Future<void> archiveAccount(String id, {String? moveTo}) async {
    // Else this comes before anything that is saved in the same moment.
    if (account(id) case final a? when _isDue(a, _byId.values, _today)) {
      await _addAllDue();
    }
    await _db.transaction(() async {
      if (moveTo != null) {
        for (final e in waiting) {
          final from = e.accountId, to = e.toAccountId;
          if (e.isInterest || !_canMove(id, moveTo, from, to)) continue;
          // One that is in another archived account as well is locked.
          if (isLocked(e)) continue;
          await _putEntry(
            e.copyWith(
              accountId: from == id ? moveTo : null,
              toAccountId: to == id ? moveTo : null,
            ),
          );
        }
        for (final r in recurring) {
          final from = r.accountId, to = r.toAccountId;
          if (!_canMove(id, moveTo, from, to)) continue;
          await _putRecurring(
            r.copyWith(
              accountId: from == id ? moveTo : null,
              toAccountId: to == id ? moveTo : null,
            ),
          );
        }
      }
      await _writeAccount(id, const AccountsCompanion(archived: Value(true)));
    });
    await _refresh();
  }

  /// Whether what is between [from] and [to] can go from the account [id] to
  /// [moveTo], which would else be on both sides.
  static bool _canMove(String id, String moveTo, String from, String? to) =>
      from == id && to != moveTo || to == id && from != moveTo;

  /// How many transfers stay in the account [id] when what repeats and waits in
  /// it moves to [moveTo], as they are between the two.
  int transfersBetween(String id, String moveTo) {
    bool isBetween(String from, String? to) =>
        from == id && to == moveTo || to == id && from == moveTo;
    return recurring
            .where((r) => isBetween(r.accountId, r.toAccountId))
            .length +
        waiting.where((e) => isBetween(e.accountId, e.toAccountId)).length;
  }

  /// Takes accounts out of the archive. What repeats in them goes on from
  /// today, without the dates that were missed, and so does interest.
  Future<void> useAgain(Iterable<String> ids) async {
    final now = clock.now();
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    await _db.transaction(() async {
      for (final id in ids) {
        for (final r in recurring.where((r) => _isIn(r, id))) {
          if (!r.paused && (r.addedUntil?.isBefore(yesterday) ?? true)) {
            await _putRecurring(r.copyWith(addedUntil: yesterday));
          }
        }
        final a = account(id);
        final done = _dateOf(a?.interestUntil);
        final isDone =
            done != null && !done.isBefore(yesterday) && done.isBefore(_today);
        // Nothing is missed of a deposit that starts later.
        final i = _interestIn(a), start = i?.term?.start;
        final from =
            start != null && start.isAfter(_today) && i!.earlier == null
            ? DateTime(start.year, start.month, start.day - 1)
            : yesterday;
        await _writeAccount(
          id,
          AccountsCompanion(
            archived: const Value(false),
            interestUntil: a != null && a.earnsInterest && !isDone
                ? Value(_localDate(from))
                : const Value.absent(),
          ),
        );
      }
    });
    await _refresh();
    await catchUp();
  }

  /// How many recurring records there are in an account, and how many records
  /// that wait for approval, other than interest.
  (int, int) repeatsIn(String id) => (
    recurring.where((r) => _isIn(r, id)).length,
    waiting
        .where(
          (e) => (e.accountId == id || e.toAccountId == id) && !e.isInterest,
        )
        .length,
  );

  /// Whether any record uses this account, deleted and recurring ones too.
  bool accountInUse(String id) =>
      _all.any((e) => e.accountId == id || e.toAccountId == id) ||
      recurring.any((r) => _isIn(r, id));

  /// Every record there is: the ones that count, wait or are in the trash.
  Iterable<Entry> get _all => _byId.values;

  // Interest

  /// How the interest of an account was set up, also when that is off now. Null
  /// when it never was, or makes no sense.
  Interest? savedInterest(String? id) => _interestIn(account(id));

  /// How an account earns interest now, or null when it doesn't.
  Interest? interestOf(String? id) => _activeInterest(account(id));

  static Interest? _activeInterest(AccountRow? a) =>
      a != null && a.earnsInterest && !a.archived ? _interestIn(a) : null;

  static Interest? _interestIn(AccountRow? a) => a == null
      ? null
      : Interest.orNull(
          rate: a.interestRate,
          tax: a.interestTax,
          months: a.interestMonths,
          day: a.interestDay,
          month: a.interestMonth,
          lowest: a.interestLowest,
          since: _dateOf(a.interestSince),
          doneUntil: _dateOf(a.interestUntil),
          start: _dateOf(a.depositStart),
          end: _dateOf(a.depositEnd),
          earlier: a.interestBefore == null
              ? null
              : parseEarlier(a.interestBefore!),
        );

  static DateTime? _dateOf(String? text) {
    final d = DateTime.tryParse(text ?? '');
    return d == null ? null : DateTime(d.year, d.month, d.day);
  }

  /// Today for interest. A phone that goes back a few hours, as after a flight
  /// to the west, keeps the day that it had, so that nothing comes and goes.
  DateTime get _today {
    final now = _latestTime;
    return DateTime(now.year, now.month, now.day);
  }

  /// What the choices in [i] become when they are saved for an account.
  Interest nextInterest(String id, Interest i) =>
      i.following(savedInterest(id), _today, wereOn: interestOf(id) != null);

  /// Turns the interest of an account on, or changes it. Null turns it off, and
  /// what waits for approval stays as it is.
  Future<void> saveInterest(String id, Interest? choices) async {
    await _addAllDue();
    await _db.transaction(() async {
      final now = await _readAccount(id);
      if (now == null || now.archived) {
        throw StateError('This account is archived');
      }
      final i = choices?.following(
        _interestIn(now),
        _today,
        wereOn: _activeInterest(now) != null,
      );
      await _writeAccount(
        id,
        i == null
            ? const AccountsCompanion(earnsInterest: Value(false))
            : AccountsCompanion(
                earnsInterest: const Value(true),
                interestRate: Value(i.rate),
                interestTax: Value(i.tax),
                interestMonths: Value(i.months),
                interestDay: Value(i.day),
                interestMonth: Value(i.month),
                interestLowest: Value(i.lowest),
                interestSince: Value(_localDate(i.since)),
                interestUntil: Value(
                  i.doneUntil == null ? null : _localDate(i.doneUntil!),
                ),
                depositStart: Value(
                  i.term == null ? null : _localDate(i.term!.start),
                ),
                depositEnd: Value(
                  i.term == null ? null : _localDate(i.term!.end),
                ),
                interestBefore: Value(i.earlierText),
              ),
      );
    });
    await _refresh();
    await _seeTime();
    await _addInterest();
  }

  /// The deposits that are over, until the person says what happened to them.
  List<AccountRow> get maturedDeposits => [
    for (final a in activeAccounts)
      if (hasMatured(a.id)) a,
  ];

  bool hasMatured(String id) => interestOf(id)?.hasMatured(_today) ?? false;

  /// What a deposit that has matured holds once everything that waits is
  /// approved.
  int amountMatured(String id) {
    final i = interestOf(id);
    return balanceNow(id) +
        waitingIn(id).fold<int>(0, (sum, e) => sum + e.effectOn(id)) +
        // The one that waits can grow with the others.
        (i?.term == null ? 0 : atMaturity(id, i!).interest);
  }

  /// Ends a deposit that has matured, which earns nothing more.
  Future<void> closeDeposit(String id) async {
    await _addAllDue();
    await _setEarning(id, false);
    await _refresh();
  }

  /// Asks about it again.
  Future<void> reopenDeposit(String id) async {
    await _setEarning(id, true);
    await _refresh();
  }

  Future<void> _setEarning(String id, bool on) =>
      _writeAccount(id, AccountsCompanion(earnsInterest: Value(on)));

  Future<AccountRow?> _readAccount(String id) => (_db.select(
    _db.accounts,
  )..where((a) => a.id.equals(id))).getSingleOrNull();

  /// Adds a record that waits for each period of interest that has ended. An
  /// account for which that fails is left as it was until the next time, and
  /// never keeps the app from opening.
  Future<void> _addInterest() async {
    final today = _today;
    var isChanged = false;
    for (final a in accounts) {
      if (a.archived || a.interestRate == null) continue;
      try {
        if (!_isDue(a, _byId.values, today)) continue;
        await _db.transaction(() => _addInterestTo(a.id, today));
        isChanged = true;
      } catch (e) {
        _logFailure('Interest', e);
      }
    }
    if (isChanged) await _refresh();
  }

  /// Without its text, which can have names and amounts in it.
  void _logFailure(String what, Object e) {
    if (kDebugMode) debugPrint('$what failed: ${e.runtimeType}');
  }

  /// Whether there is something to add, or to put right after the clock was
  /// ahead.
  bool _isDue(AccountRow a, Iterable<Entry> all, DateTime today) {
    final saved = _interestIn(a);
    if (saved == null) return false;
    if (saved.isAhead(today)) return true;
    final asked = _askedOf(a.id, all);
    if (asked.any((x) => _isTooEarly(x, today))) return true;
    final i = _activeInterest(a);
    return i != null &&
        (i.ended(today).isNotEmpty ||
            _notAsked(i, asked, today).any((p) => p.to.isBefore(today)));
  }

  /// The interest records of an account, with their periods, whatever became of
  /// them.
  List<(Entry, InterestPeriod)> _askedOf(String id, Iterable<Entry> all) => [
    for (final e in all)
      if (e.id.startsWith('$interestSource-$id-'))
        if (periodOfInterest(e) case final p?
            when e.id == _idOnDate(_interestKey(id, p), p.to))
          (e, p),
  ];

  /// Interest that waits although its last day isn't over.
  static bool _isTooEarly((Entry, InterestPeriod) asked, DateTime today) =>
      asked.$1.pending &&
      asked.$1.deletedAt == null &&
      !asked.$2.to.isBefore(today);

  /// The periods up to the one that [until] is in, without the days that have
  /// a record. Those can be ahead when the clock was.
  Iterable<InterestPeriod> _notAsked(
    Interest i,
    List<(Entry, InterestPeriod)> asked,
    DateTime until,
  ) {
    final days = [for (final (_, p) in asked) p];
    return i.periods(_today, until: until).expand((p) => without(p, days));
  }

  Future<void> _addInterestTo(String id, DateTime today) async {
    // The account can have changed, or have had this, a moment ago.
    final a = await _readAccount(id);
    if (a == null || a.archived) return;
    final all = [
      for (final r in await (_db.select(
        _db.entries,
      )..where((e) => e.id.like('$interestSource-%'))).get())
        _entryOf(r),
    ];
    if (!_isDue(a, all, today)) return;
    var asked = _askedOf(id, all);
    var i = _interestIn(a)!;
    final tooEarly = asked.where((x) => _isTooEarly(x, today)).toList();
    if (i.isAhead(today)) {
      final early = [
        for (final (_, p) in asked)
          if (!p.to.isBefore(today)) p,
      ]..sort((a, b) => a.from.compareTo(b.from));
      i = i.withDone(i.doneBefore(today, early.firstOrNull));
    } else if (i.doneUntil != null) {
      // What goes away now is asked about again.
      for (final (_, (:from, to: _)) in tooEarly) {
        final before = DateTime(from.year, from.month, from.day - 1);
        if (before.isBefore(i.doneUntil!)) i = i.withDone(before);
      }
    }
    for (final (e, _) in tooEarly) {
      await (_db.delete(_db.entries)..where((t) => t.id.equals(e.id))).go();
    }
    asked = [
      for (final x in asked)
        if (!_isTooEarly(x, today)) x,
    ];
    if (a.earnsInterest) {
      for (final p in _notAsked(i, asked, today).toList()) {
        if (p.to.isBefore(today)) await _putInterest(id, i, p);
      }
      if (i.ended(today).lastOrNull case final last?) i = i.withDone(last.to);
    }
    await _writeAccount(
      id,
      AccountsCompanion(
        interestUntil: Value(
          i.doneUntil == null ? null : _localDate(i.doneUntil!),
        ),
      ),
    );
  }

  Future<void> _putInterest(String id, Interest i, InterestPeriod p) async {
    final amount = _workOut(id, i, p).net;
    // It stays out of sight at zero until what waits is approved.
    if (amount <= 0 && !await _hasWaiting(id, p)) return;
    final own = category(_interestCategory);
    final hasOwn = own != null && !own.archived;
    await _putEntry(
      Entry(
        id: _idOnDate(_interestKey(id, p), p.to),
        type: EntryType.income,
        amount: amount,
        accountId: id,
        categoryId: hasOwn
            ? _interestCategory
            : otherCategory(EntryType.income),
        note: hasOwn ? '' : 'Interest',
        // That of a deposit comes on the day after.
        when: i.at(p.from).term == null
            ? DateTime(p.to.year, p.to.month, p.to.day, 23, 59)
            : DateTime(p.to.year, p.to.month, p.to.day + 1),
        source: interestSource,
        pending: true,
      ),
    );
  }

  /// Whether money that waits could still earn something in [p].
  Future<bool> _hasWaiting(String id, InterestPeriod p) async {
    final rows =
        await (_db.select(_db.entries)..where(
              (e) =>
                  e.pending.equals(true) &
                  e.deletedAt.isNull() &
                  e.source.equals(interestSource).not() &
                  (e.accountId.equals(id) | e.toAccountId.equals(id)),
            ))
            .get();
    final end = DateTime(p.to.year, p.to.month, p.to.day + 1);
    return rows
        .map(_entryOf)
        .any((e) => e.when.isBefore(end) && e.effectOn(id) > 0);
  }

  static const _interestCategory = 'income-interest';

  /// Works out the interest among [all] that waits once more, as a record can
  /// have been added or changed since. That of a deposit also when it is over,
  /// as money that arrived in time can have waited until now.
  Future<void> _workOutWaiting(List<Entry> all) async {
    for (final (n, e) in all.indexed) {
      if (!e.pending || e.deletedAt != null || !e.isInterest) continue;
      try {
        final a = account(e.accountId), p = periodOfInterest(e);
        final i = _interestIn(a);
        if (i == null || p == null || a!.archived) continue;
        if (!a.earnsInterest && i.at(p.from).term == null) continue;
        final work = _workOut(a.id, i, p);
        if (work.net == e.amount) continue;
        // One that was approved a moment ago keeps the amount it had then.
        await (_db.update(
          _db.entries,
        )..where((t) => t.id.equals(e.id) & t.pending.equals(true))).write(
          EntriesCompanion(
            amount: Value(work.net),
            updatedAt: Value(clock.now()),
          ),
        );
        all[n] = e.copyWith(amount: work.net);
      } catch (error) {
        _logFailure('Interest', error);
      }
    }
  }

  InterestWork _workOut(String id, Interest i, InterestPeriod period) {
    final today = _today;
    final tomorrow = DateTime(today.year, today.month, today.day + 1);
    return InterestWork(
      i,
      period,
      currencyOf(id),
      opening: account(id)?.openingBalance ?? 0,
      changes: [
        for (final e in records.reversed)
          if (e.when.isBefore(tomorrow) &&
              (e.accountId == id || e.toAccountId == id))
            (when: e.when, effect: e.effectOn(id)),
      ],
    );
  }

  /// How the amount of [e] comes about with the choices of its account, or null
  /// when that isn't known.
  InterestWork? workOfInterest(Entry e) {
    final i = savedInterest(e.accountId);
    final period = periodOfInterest(e);
    return i == null || period == null
        ? null
        : _workOut(e.accountId, i, period);
  }

  /// What an account has earned since its last interest, up to yesterday. Zero
  /// when it earns none.
  int earnedSoFar(String id) {
    final today = _today;
    final i = interestOf(id);
    final from = i?.currentOrNull(today)?.from;
    if (i == null || from == null || !from.isBefore(today)) return 0;
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final asked = [for (final (_, p) in _askedOf(id, _byId.values)) p];
    return without((
      from: from,
      to: yesterday,
    ), asked).fold(0, (sum, p) => sum + _workOut(id, i, p).net);
  }

  /// When [i] is added to an account next, and how much that is if the balance
  /// stays as it is.
  (DateTime, InterestWork) nextInterestOf(String id, Interest i) {
    final period = i.current(_today);
    return (period.to, _workOut(id, i, period));
  }

  /// What a deposit comes to on the day it matures with the choices in [i], and
  /// how much of that is interest that is still to come. It counts on what waits
  /// and on what repeats.
  ({int total, int interest}) atMaturity(String id, Interest i) {
    final end = i.term!.end;
    final before = DateTime(end.year, end.month, end.day - 1);
    final changes = <({DateTime when, int effect})>[
      for (final e in records.followedBy(waiting))
        if ((e.accountId == id || e.toAccountId == id) &&
            !(e.pending && (e.isInterest || isLocked(e))) &&
            (e.isInterest ? !e.when.isAfter(end) : e.when.isBefore(end)))
          (when: e.when, effect: e.effectOn(id)),
      for (final r in recurring)
        if (_isIn(r, id) && !hasStopped(r))
          if (_effectOf(r, id) case final effect?)
            for (final date in r.dates(after: r.addedUntil, until: before))
              (when: date, effect: effect),
    ]..sort((a, b) => a.when.compareTo(b.when));

    final asked = _askedOf(id, _byId.values);
    final periods = [
      for (final (e, p) in asked)
        if (e.pending && e.deletedAt == null) p,
      ..._notAsked(i, asked, before),
    ]..sort((a, b) => a.from.compareTo(b.from));

    var balance = account(id)?.openingBalance ?? 0;
    var interest = 0, next = 0;
    for (final p in periods) {
      // Only what is new since the last period is gone through.
      while (next < changes.length && changes[next].when.isBefore(p.from)) {
        balance += changes[next++].effect;
      }
      final net = InterestWork(
        i,
        p,
        currencyOf(id),
        opening: balance,
        changes: changes.skip(next),
      ).net;
      interest += net;
      // It is there from the next period on.
      balance += net;
    }
    for (final c in changes.skip(next)) {
      balance += c.effect;
    }
    return (total: balance, interest: interest);
  }

  /// How a record of [r] changes the balance of an account, or null when nobody
  /// knows.
  int? _effectOf(Recurring r, String id) {
    if (r.toAccountId == id) return r.amount;
    if (r.type == EntryType.income) return r.amount;
    final sent = r.type == EntryType.transfer ? sentFor(r) : r.amount;
    return sent == null ? null : -sent;
  }

  /// The active recurring transfers into an account that are still to come.
  List<Recurring> transfersInto(String id) => [
    for (final r in recurring)
      if (r.toAccountId == id && !hasStopped(r) && r.nextAfter(_today) != null)
        r,
  ];

  /// The periods of interest that end up to [until] and have no record yet, but
  /// will need an approval, each with the ID that [recordOnDate] takes.
  Iterable<(String, InterestPeriod)> interestToCome(
    String id,
    DateTime until,
  ) sync* {
    final i = interestOf(id);
    if (i == null) return;
    for (final p in _notAsked(i, _askedOf(id, _byId.values), until)) {
      if (p.to.isAfter(until)) continue;
      if (_workOut(id, i, p).net > 0) yield (_interestKey(id, p), p);
    }
  }

  /// The last interest of an account that was asked about, also when that was
  /// approved or is in the trash. Not one that the clock was ahead for.
  Entry? lastInterest(String id) {
    Entry? last;
    for (final e in _byId.values) {
      if (!e.isInterest || e.accountId != id) continue;
      final to = periodOfInterest(e)?.to;
      if (to != null &&
          to.isBefore(_today) &&
          (last == null || periodOfInterest(last)!.to.isBefore(to))) {
        last = e;
      }
    }
    return last;
  }

  /// Interest has its period in its ID, so that none is ever added twice.
  String _interestKey(String accountId, InterestPeriod p) =>
      '$interestSource-$accountId-${_localDate(p.from)}';

  InterestPeriod? periodOfInterest(Entry e) {
    final days = RegExp(r'-(\d{4}-\d\d-\d\d)-(\d{4}-\d\d-\d\d)$')
        .firstMatch(e.id);
    final from = _dateOf(days?[1]), to = _dateOf(days?[2]);
    return from == null || to == null || to.isBefore(from)
        ? null
        : (from: from, to: to);
  }

  /// Removes an account that no record uses.
  Future<void> removeAccount(String id) async {
    await (_db.delete(_db.accounts)..where((a) => a.id.equals(id))).go();
    await _refresh();
  }

  /// Puts the accounts [ids] in this order. They share out the places that they
  /// have now, so the others, such as the archived ones, keep theirs.
  Future<void> reorderAccounts(List<String> ids) async {
    final places = [
      for (final a in accounts)
        if (ids.contains(a.id)) a.position,
    ];
    await _db.transaction(() async {
      for (final (i, id) in ids.indexed) {
        await _writeAccount(id, AccountsCompanion(position: Value(places[i])));
      }
    });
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
  int categoryUses(String id) => _all.where((e) => e.categoryId == id).length;

  /// How many recurring records use this category.
  int categoryRepeats(String id) =>
      recurring.where((r) => categoryOf(r) == id).length;

  /// Removes a category. Its records go to [moveTo], which must be given when
  /// there are some, and budgets that covered it cover that one from then on.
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
      for (final r in recurring) {
        final uses = categoryOf(r) == id;
        if (!uses && r.categoryId != id) continue;
        // A transfer that doesn't count has one that nobody sees.
        final next = uses ? moveTo : null;
        await _putRecurring(
          r.copyWith(
            categoryId: next ?? categories.firstWhere((c) => c.id != id).id,
          ),
        );
      }
      for (final b in [..._budgets.values, ...templates]) {
        if (!b.categories.containsKey(id)) continue;
        await _putBudget(
          b.copyWith(
            categories: {?moveTo: b.categories[id], ...b.categories}
              ..remove(id),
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
      for (final e in _all)
        if (e.tagIds.contains(id)) e.id,
    ];
    await _db.transaction(() async {
      await (_db.update(_db.entries)..where((e) => e.id.isIn(tagged))).write(
        EntriesCompanion(updatedAt: Value(clock.now())),
      );
      for (final r in recurring.where((r) => r.tagIds.contains(id))) {
        await _putRecurring(r);
      }
      await (_db.delete(_db.tags)..where((t) => t.id.equals(id))).go();
    });
    await _refresh();
  }

  int tagUses(String id) => entries.where((e) => e.tagIds.contains(id)).length;

  // Recurring records

  /// Saves a recurring record, and adds the records that are due already.
  /// Records it added before stay as they are.
  Future<void> saveRecurring(Recurring r) async {
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);
    final old = recurring.where((o) => o.id == r.id).firstOrNull;
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    // With new dates, today can be one of them.
    final again = old?.addedUntil != null && !r.sameDatesAs(old!);
    // What it missed while it had stopped is not added later.
    final missed =
        old != null &&
        hasStopped(old) &&
        !hasStopped(r) &&
        (old.addedUntil?.isBefore(yesterday) ?? true);
    final next = again || missed ? r.copyWith(addedUntil: yesterday) : r;
    await _db.transaction(() async {
      await _putRecurring(next);
      if (!hasStopped(next)) await _addDue(next, today);
    });
    await _refresh();
  }

  /// Removes a recurring record. The records it added stay.
  Future<void> removeRecurring(String id) async {
    await (_db.delete(_db.recurringItems)..where((r) => r.id.equals(id))).go();
    await _refresh();
  }

  /// Adds a record for each date up to [today] that has none.
  Future<void> _addDue(Recurring r, DateTime today) async {
    // An account of it can have been archived a moment ago.
    if (await _isArchived(r.accountId) || await _isArchived(r.toAccountId)) {
      return;
    }
    final isTransfer = r.type == EntryType.transfer;
    if (isTransfer && (r.toAccountId ?? r.accountId) == r.accountId) return;
    final sent = isTransfer ? sentFor(r) : r.amount;
    final isTwo =
        isTransfer &&
        currencyOf(r.accountId).code != currencyOf(r.toAccountId).code;
    for (final date in r.dates(after: r.addedUntil, until: today)) {
      final id = _idOnDate(r.id, date);
      final added = await (_db.select(
        _db.entries,
      )..where((e) => e.id.equals(id))).getSingleOrNull();
      if (added != null) continue;
      await _putEntry(
        Entry(
          id: id,
          type: r.type,
          amount: sent ?? 0,
          accountId: r.accountId,
          toAccountId: r.toAccountId,
          toAmount: isTwo ? r.amount : null,
          categoryId: categoryOf(r),
          when: date,
          note: r.note,
          tagIds: r.tagIds,
          source: 'recurring',
          pending: asksFirst(r),
        ),
      );
    }
    await (_db.update(
      _db.recurringItems,
    )..where((t) => t.id.equals(r.id))).write(
      RecurringItemsCompanion(
        addedUntil: Value(_localDate(today)),
        updatedAt: Value(clock.now()),
      ),
    );
  }

  /// The ID of the record that a recurring one adds on [date]. It is the same
  /// on every phone and every time, so a date is never added twice.
  String _idOnDate(String recurringId, DateTime date) =>
      '$recurringId-${_localDate(date)}';

  /// The record that a recurring one added on [date], also when it waits or is
  /// in the trash. Null when it was never added, or is gone for good.
  Entry? recordOnDate(String recurringId, DateTime date) {
    final e = _byId[_idOnDate(recurringId, date)];
    // Interest that has come to nothing.
    return e == null || e.amount == 0 && e.isInterest ? null : e;
  }

  Future<void> _putRecurring(Recurring r) async {
    await _db
        .into(_db.recurringItems)
        .insertOnConflictUpdate(
          RecurringItemsCompanion.insert(
            id: r.id,
            type: r.type,
            amount: r.amount,
            accountId: r.accountId,
            categoryId: r.categoryId,
            note: Value(r.note),
            startDate: _localDate(r.start),
            repeat: r.repeat,
            every: Value(r.every),
            endDate: Value(r.end == null ? null : _localDate(r.end!)),
            asks: Value(r.asks),
            paused: Value(r.paused),
            remind: Value(r.remind),
            addedUntil: Value(
              r.addedUntil == null ? null : _localDate(r.addedUntil!),
            ),
            toAccountId: Value(r.toAccountId),
            updatedAt: clock.now(),
          ),
        );
    await (_db.delete(
      _db.recurringTags,
    )..where((t) => t.recurringId.equals(r.id))).go();
    for (final tagId in r.tagIds.toSet()) {
      await _db
          .into(_db.recurringTags)
          .insert(
            RecurringTagsCompanion.insert(recurringId: r.id, tagId: tagId),
          );
    }
  }

  // Budgets

  /// Saves the budget of a month, or a template.
  Future<void> saveBudget(Budget b) async {
    await _db.transaction(() async {
      if (b.automatic) {
        for (final t in templates) {
          if (t.automatic && t.id != b.id) {
            await _putBudget(t.copyWith(automatic: false));
          }
        }
      }
      await _putBudget(b);
    });
    await _refresh();
    await catchUp();
  }

  Future<void> removeBudget(String id) async {
    await (_db.delete(_db.budgets)..where((b) => b.id.equals(id))).go();
    await _refresh();
  }

  Future<void> _putBudget(Budget b) async {
    await _db
        .into(_db.budgets)
        .insertOnConflictUpdate(
          BudgetsCompanion.insert(
            id: b.id,
            name: Value(b.name),
            spendingLimit: b.limit,
            setAside: Value(b.setAside),
            automatic: Value(b.automatic),
            updatedAt: clock.now(),
          ),
        );
    await (_db.delete(
      _db.budgetCategories,
    )..where((c) => c.budgetId.equals(b.id))).go();
    for (final MapEntry(key: id, value: limit) in b.categories.entries) {
      await _db
          .into(_db.budgetCategories)
          .insert(
            BudgetCategoriesCompanion.insert(
              budgetId: b.id,
              categoryId: id,
              spendingLimit: Value(limit),
            ),
          );
    }
  }

  // Backups and imports

  /// When a backup was last saved to a file, or null for never.
  DateTime? get lastBackup => DateTime.tryParse(_settings[lastBackupKey] ?? '');

  Future<Backup> makeBackup() => Backup.of(_db, clock.now());

  /// Notes that [backup] has been saved to a file.
  Future<void> backupSaved(Backup backup) =>
      _set(lastBackupKey, backup.savedAt.toIso8601String());

  /// Reads a backup file without changing anything. Throws a [FileProblem].
  Backup readBackup(String text) => Backup.parse(text, _db);

  Future<Backup> readKeptCopy(String id) async {
    final row = await (_db.select(
      _db.keptCopies,
    )..where((c) => c.id.equals(id))).getSingle();
    return readBackup(row.content);
  }

  /// Replaces everything with [backup], and keeps a copy of what was there.
  /// Changes nothing when that fails, and throws a [FileProblem]. A backup
  /// from a file counts as the last one, and a copy kept here doesn't. Amounts
  /// that the widgets or reminders hide stay hidden, also when the backup shows
  /// them.
  Future<void> restoreBackup(Backup backup, {required bool fromFile}) async {
    final last = fromFile
        ? backup.savedAt.toIso8601String()
        : _settings[lastBackupKey];
    final kept = {
      for (final key in [liveRatesKey, agreedSitesKey, ...lockKeys])
        key: ?_settings[key],
      if (hideOnWidgets) _hideKey: 'on',
      if (hideInReminders) _hideInRemindersKey: 'on',
    };
    try {
      await _db.transaction(() async {
        await _keepCopy('restore');
        await backup.write(_db);
        if (last != null) await _put(lastBackupKey, last);
        for (final MapEntry(:key, :value) in kept.entries) {
          await _put(key, value);
        }
        // Reads it all back, so that rows the app can't use are found now.
        await _refresh();
      });
    } catch (_) {
      await _refresh();
      throw const FileProblem(
        'This backup couldn’t be restored. Nothing was changed.',
      );
    }
    await catchUp();
  }

  Future<void> _keepCopy(String reason) async {
    final copy = await makeBackup();
    await _db
        .into(_db.keptCopies)
        .insert(
          KeptCopiesCompanion.insert(
            id: newId(),
            reason: reason,
            madeAt: copy.savedAt,
            records: copy.records,
            content: copy.toText(),
          ),
        );
  }

  /// Adds the new records of [plan], with the accounts, categories and tags
  /// that they need. Either all of it is saved or nothing is.
  Future<void> importRecords(ImportPlan plan) async {
    final now = clock.now();
    try {
      await _db.transaction(() async {
        await _keepCopy('import');
        final accountIds = <String, String>{};
        var position = _nextPosition(accounts.map((a) => a.position));
        for (final name in plan.newAccounts) {
          await _db
              .into(_db.accounts)
              .insert(
                AccountsCompanion.insert(
                  id: accountIds[nameKey(name)] = newId(),
                  name: name,
                  icon: 'wallet',
                  position: position++,
                  updatedAt: now,
                  separate: Value(plan.separate.containsKey(nameKey(name))),
                  currency: Value(plan.separate[nameKey(name)]),
                ),
              );
        }
        final categoryIds = <(EntryType, String), String>{};
        position = _nextPosition(categories.map((c) => c.position));
        for (final (type, name) in plan.newCategories) {
          // One that Magpence knows gets the look that it has there.
          final starter = starterCategories[type]
              ?.where((c) => nameKey(c.name) == nameKey(name))
              .firstOrNull;
          await _db
              .into(_db.categories)
              .insert(
                CategoriesCompanion.insert(
                  id: categoryIds[(type, nameKey(name))] = newId(),
                  type: type,
                  name: name,
                  icon: starter?.icon ?? 'tag',
                  color: starter?.color ?? 0xFF7B838F,
                  position: position++,
                  updatedAt: now,
                ),
              );
        }
        final tagIds = <String, String>{};
        for (final name in plan.newTags) {
          await _db
              .into(_db.tags)
              .insert(
                TagsCompanion.insert(
                  id: tagIds[nameKey(name)] = newId(),
                  name: name,
                  updatedAt: now,
                ),
              );
        }
        for (final r in plan.toAdd) {
          await _putEntry(
            r.toEntry(
              id: r.id ?? newId(),
              account: (name) => accountIds[nameKey(name)],
              category: (type, name) => categoryIds[(type, nameKey(name))],
              tag: (name) => tagIds[nameKey(name)],
            ),
          );
        }
      });
    } catch (_) {
      throw const FileProblem(
        'The records couldn’t be added. Nothing was changed.',
      );
    }
    await _refresh();
  }

  // Exchange rates

  bool get liveRates => _settings[liveRatesKey] == 'on';

  /// The currencies of accounts in use, other than the one of the app.
  List<Currency> get otherCurrencies => {
    for (final a in activeAccounts)
      if (currencyOf(a.id).code != currency.code) currencyOf(a.id),
  }.toList();

  Future<void>? _lookUp;
  DateTime? _triedAt;

  /// The person has to have said yes to this, as it uses the internet.
  Future<void> setLiveRates(bool on) async {
    _triedAt = null;
    await _set(liveRatesKey, on ? 'on' : 'off');
    await refreshRates();
  }

  Set<String> get _agreedSites =>
      (_settings[agreedSitesKey] ?? '').split(' ').toSet();

  /// The address of the bank that the rate of [code] is read from.
  Uri? bankAddress(String code) {
    final address = _rates[code]?.address;
    return address == null ? null : parseBankAddress(address);
  }

  /// Whether the person agreed, on this phone, to contact the site that the
  /// rate of [code] is from.
  bool hasAgreed(String code) {
    final bank = bankAddress(code);
    return bank == null || hasAgreedTo(bank);
  }

  /// The sites of banks that may be contacted, also for a currency that no
  /// account has now, as it can be picked again.
  Set<String> get agreedBanks => {
    for (final code in _rates.keys)
      if (!usesOwnRate(code) && hasAgreed(code)) ?bankAddress(code)?.host,
  };

  bool hasAgreedTo(Uri address) => _agreedSites.contains(address.host);

  /// Whether the site answered last time, but not with a rate.
  bool rateFailed(String code) {
    final row = _rates[code];
    final asked = row?.askedAt;
    final fetched = row?.fetchedAt;
    return asked != null && (fetched == null || fetched.isBefore(asked));
  }

  /// Opens the address of a bank, which the person has just agreed to, and
  /// gives the numbers that could be the rate of [code]. Null when there is
  /// nothing to read, and throws a [SocketException] without internet.
  Future<List<FoundRate>?> lookUpBank(String code, Uri address) async {
    if (!hasAgreedTo(address)) {
      await _set(
        agreedSitesKey,
        {..._agreedSites, address.host}.where((s) => s.isNotEmpty).join(' '),
      );
    }
    final text = await fetch(address);
    if (text == null) return null;
    final found = findRates(text, code, currency.code);
    return found.isEmpty ? null : found;
  }

  /// Whether only the person's own rate is used for [code].
  bool usesOwnRate(String code) => _rates[code]?.ownOnly ?? false;

  /// Uses the person's own rate for [code], and looks nothing up for it.
  Future<void> useOwnRate(String code) async {
    await _putRate(
      ExchangeRatesCompanion.insert(
        currency: code,
        base: currency.code,
        ownOnly: const Value(true),
      ),
    );
    await _refresh();
  }

  /// Reads the rate of [code] from a bank from now on.
  Future<void> useBank(
    String code,
    Uri address,
    FoundRate rate, [
    RateUnit unit = RateUnit.one,
  ]) async {
    final now = clock.now();
    await _putRate(
      ExchangeRatesCompanion.insert(
        currency: code,
        base: currency.code,
        live: Value(unit.convert(rate.value)),
        liveDate: Value(_day(now)),
        fetchedAt: Value(now),
        askedAt: Value(now),
        address: Value(address.toString()),
        path: Value(rate.path),
        unit: Value(unit),
        ownOnly: const Value(false),
      ),
    );
    await _refresh();
  }

  /// Uses the usual site for [code].
  Future<void> useUsualRate(String code) async {
    _triedAt = null;
    await _putRate(
      ExchangeRatesCompanion.insert(
        currency: code,
        base: currency.code,
        live: const Value(null),
        liveDate: const Value(null),
        fetchedAt: const Value(null),
        askedAt: const Value(null),
        address: const Value(null),
        path: const Value(null),
        unit: const Value(RateUnit.one),
        ownOnly: const Value(false),
      ),
    );
    await _refresh();
    await refreshRates();
  }

  static String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  /// Looks up the rates that are needed, once a day, and only when the person
  /// has turned that on. The rate of [picked], a currency that the person has
  /// just picked, is looked up even when no account has it yet.
  Future<void> refreshRates([String? picked]) async {
    if (!liveRates) return;
    while (_lookUp != null) {
      if (picked == null) return;
      await _lookUp;
    }
    final now = clock.now();
    final base = currency.code;
    final needed = [
      for (final code in {
        if (picked != null && picked != base) picked,
        for (final c in otherCurrencies) c.code,
      })
        if (!usesOwnRate(code) &&
            hasAgreed(code) &&
            (_rates[code]?.askedAt == null ||
                !sameDay(_rates[code]!.askedAt!, now)))
          code,
    ];
    if (needed.isEmpty) return;
    // Opening the app again and again without internet doesn't try each time.
    final tried = _triedAt;
    if (picked == null &&
        tried != null &&
        now.difference(tried).inMinutes.abs() < 15) {
      return;
    }
    final work = _lookUp = _lookUpRates(needed, now, base);
    try {
      await work;
    } finally {
      _lookUp = null;
    }
  }

  Future<void> _lookUpRates(
    List<String> needed,
    DateTime now,
    String base,
  ) async {
    // Two currencies can be at one address.
    final texts = <Uri, String?>{};
    try {
      for (final code in needed) {
        final bank = bankAddress(code);
        final address = bank ?? rateAddress(code, base);
        if (!texts.containsKey(address)) {
          texts[address] = await fetch(address);
        }
        // The person may have changed their mind in the meantime.
        if (!liveRates || currency.code != base) return;
        if (bankAddress(code) != bank || usesOwnRate(code)) continue;
        final text = texts[address];
        final found = text == null
            ? null
            : bank == null
            ? readRate(text, code, base)
            : _fromBank(code, text, now);
        await _putRate(
          ExchangeRatesCompanion.insert(
            currency: code,
            base: base,
            askedAt: Value(now),
            live: found == null ? const Value.absent() : Value(found.value),
            liveDate: found == null ? const Value.absent() : Value(found.day),
            fetchedAt: found == null ? const Value.absent() : Value(now),
          ),
        );
      }
      _triedAt = null;
      await _refresh();
    } on SocketException {
      // No internet. The rates that were found before stay.
      _triedAt = now;
      await _refresh();
    }
  }

  /// The rate in the answer of a bank. One that is far from the last one is
  /// more likely another number that has taken its place.
  ({double value, String day})? _fromBank(
    String code,
    String text,
    DateTime now,
  ) {
    final row = _rates[code]!;
    final number = readFound(text, row.path ?? '');
    if (number == null) return null;
    final value = row.unit.convert(number);
    final last = row.live ?? ownRate(code)?.value;
    final fits = last == null || !isFarOff(value, last);
    return fits ? (value: value, day: _day(now)) : null;
  }

  /// Saves the rate that the person typed.
  Future<void> setOwnRate(String code, double value) async {
    await _putRate(
      ExchangeRatesCompanion.insert(
        currency: code,
        base: currency.code,
        typed: Value(value),
        typedAt: Value(clock.now()),
      ),
    );
    await _refresh();
  }

  Future<void> _putRate(ExchangeRatesCompanion rate) =>
      _db.into(_db.exchangeRates).insertOnConflictUpdate(rate);

  Rate? liveRate(String code) {
    final row = _rates[code];
    return row?.live == null
        ? null
        : Rate(row!.live!, DateTime.parse(row.liveDate!), RateKind.live);
  }

  /// The rate that was typed, or the one that the last move of money had,
  /// whichever is newer.
  Rate? ownRate(String code) {
    final row = _rates[code];
    final typed = row?.typed == null
        ? null
        : Rate(row!.typed!, row.typedAt!, RateKind.typed);
    final since = DateTime.tryParse(_settings['ratesSince'] ?? '');
    for (final e in records) {
      if (since != null && !e.when.isAfter(since)) break;
      if (typed != null && !e.when.isAfter(typed.date)) break;
      final arrived = e.toAmount;
      if (arrived == null) continue;
      final from = currencyOf(e.accountId).code;
      final to = currencyOf(e.toAccountId).code;
      if (from == code && to == currency.code) {
        return Rate(arrived / e.amount, e.when, RateKind.moved);
      }
      if (to == code && from == currency.code) {
        return Rate(e.amount / arrived, e.when, RateKind.moved);
      }
    }
    return typed;
  }

  /// The rate to show amounts with. A live one is used for a day after it was
  /// looked up, and then the person's own, until there is a new one.
  Rate? rateOf(String code) {
    if (usesOwnRate(code)) return ownRate(code);
    final live = liveRates && hasAgreed(code) && !rateFailed(code)
        ? liveRate(code)
        : null;
    final fetched = _rates[code]?.fetchedAt;
    final isNew =
        fetched != null && clock.now().difference(fetched).inHours.abs() < 24;
    return live != null && isNew ? live : ownRate(code) ?? live;
  }

  /// What an account holds in the currency of the app, or null when that needs
  /// a rate that isn't there.
  int? worthOf(String accountId) {
    final c = currencyOf(accountId);
    if (c.code == currency.code) return balanceOf(accountId);
    final rate = rateOf(c.code);
    return rate == null
        ? null
        : amountFrom(balanceOf(accountId) / unitScale * rate.value, currency);
  }

  /// An amount in another currency, with the rates that there are. Null without
  /// them, or when it is no amount for a record.
  int? converted(int amount, Currency from, Currency to) {
    if (from.code == to.code) return amount;
    double? worth(Currency c) =>
        c.code == currency.code ? 1 : rateOf(c.code)?.value;
    final a = worth(from), b = worth(to);
    if (a == null || b == null) return null;
    final value = amount / unitScale * a / b;
    if (value > maxAmount / unitScale) return null;
    final result = amountFrom(value, to);
    return result > 0 ? result : null;
  }

  // Settings

  /// False until a currency has been picked, which happens on first opening.
  bool get isSetUp => _settings.containsKey('currency');
  Currency get currency => currencyByCode(_settings['currency']);
  String get theme => _settings['theme'] ?? 'magpie';

  /// `system`, `light` or `dark`.
  String get brightness =>
      _oneOf('brightness', const ['system', 'light', 'dark']);

  /// The big number on the budget card: `left` for the month or `perDay`.
  String get budgetFigure => _oneOf('budgetFigure', const ['left', 'perDay']);

  /// How the budget card shows spending: `days`, `one` or `blocks`.
  String get budgetBars =>
      _oneOf('budgetBars', const ['days', 'one', 'blocks']);

  /// A setting that has to be one of [known], and is the first when it isn't. A
  /// backup that someone changed can hold anything.
  String _oneOf(String key, List<String> known) {
    final value = _settings[key];
    return known.contains(value) ? value! : known.first;
  }

  /// The cards of Home in order, with the hidden ones.
  List<HomeSlot> get homeCards => homeFromText(_settings['homeCards']);

  /// The account to start a new record with.
  AccountRow get defaultAccount {
    final last = account(_settings['lastAccount']);
    return last != null && !last.archived && !last.separate
        ? last
        : ordinaryAccounts.first;
  }

  Future<void> setCurrency(String code) async {
    // Amounts keep their numbers, so what was moved before says nothing about
    // rates in the new currency.
    if (isSetUp && code != currency.code) {
      await _put('ratesSince', clock.now().toIso8601String());
    }
    await _set('currency', code);
    unawaited(refreshRates());
  }

  /// The category picked last for money moved in or out of a separate account.
  String movedCategory(EntryType type) {
    final last = category(_settings['moved.${type.name}']);
    return last != null && !last.archived ? last.id : otherCategory(type);
  }

  /// Whether the widgets on the home screen show dots in place of amounts.
  bool get hideOnWidgets => _settings[_hideKey] == 'on';
  static const _hideKey = 'widgetsHide';

  /// Whether Magpence asks for the phone's own lock when it is opened.
  bool get appLock => _settings[appLockKey] == 'on';

  /// How many minutes the app can be left before it locks.
  int get lockAfter =>
      int.parse(_oneOf(lockAfterKey, const ['1', '0', '5', '15']));

  /// Whether the card in the list of recent apps is empty, while the lock is
  /// on.
  bool get hideInRecents => _settings[hideInRecentsKey] != 'off';

  /// Whether a Quick add widget opens the Add screen without unlocking.
  bool get addWithoutUnlocking => _settings[addWithoutUnlockingKey] != 'off';

  /// Turns the lock on or off. Turning it on hides the amounts on the widgets
  /// and in reminders too, which can be changed back.
  Future<void> setAppLock(bool on) async {
    await _db.transaction(() async {
      await _put(appLockKey, on ? 'on' : 'off');
      if (on) {
        await _put(_hideKey, 'on');
        await _put(_hideInRemindersKey, 'on');
      }
    });
    await _refresh();
  }

  Future<void> setLockAfter(int minutes) => _set(lockAfterKey, '$minutes');
  Future<void> setHideInRecents(bool on) =>
      _set(hideInRecentsKey, on ? 'on' : 'off');
  Future<void> setAddWithoutUnlocking(bool on) =>
      _set(addWithoutUnlockingKey, on ? 'on' : 'off');

  /// The categories on the Quick add widget: the ones that were picked, and
  /// others in place of any that are no longer in use.
  List<CategoryRow> get quickCategories {
    final all = activeCategories(EntryType.expense);
    final wanted = [
      ...?_settings['widgetCategories']?.split(','),
      for (final id in _quickAtFirst) 'expense-$id',
      for (final c in all) c.id,
    ];
    return [
      for (final id in wanted.toSet())
        ?all.where((c) => c.id == id).firstOrNull,
    ].take(_quickAtFirst.length).toList();
  }

  static const _quickAtFirst = ['food', 'groceries', 'transport', 'shopping'];

  /// Puts a category in a place on the Quick add widget. One that is there
  /// already changes places with it.
  Future<void> setQuickCategory(int place, String id) {
    final ids = [for (final c in quickCategories) c.id];
    final before = ids.indexOf(id);
    if (before >= 0) ids[before] = ids[place];
    ids[place] = id;
    return _set('widgetCategories', ids.join(','));
  }

  Future<void> setHideOnWidgets(bool on) => _set(_hideKey, on ? 'on' : 'off');

  // Reminders

  bool remindsOf(Reminder r) => _settings[_reminderKey(r)] == 'on';

  /// When a reminder comes, in minutes after midnight.
  int reminderTime(Reminder r) {
    final time = int.tryParse(_settings['${_reminderKey(r)}.time'] ?? '');
    return time != null && time >= 0 && time < 24 * 60 ? time : r.usualTime;
  }

  /// The days of the week for [Reminder.day], where 1 is Monday.
  Set<int> get reminderDays => daysFromText(_settings['reminder.day.days']);

  /// How many days before a bill is due its reminder comes.
  int get remindBefore {
    final days = int.tryParse(_settings['reminder.bills.before'] ?? '');
    return daysBeforeChoices.contains(days) ? days! : 1;
  }

  /// Whether the amounts are left out of notifications.
  bool get hideInReminders => _settings[_hideInRemindersKey] == 'on';
  static const _hideInRemindersKey = 'reminder.hide';

  static String _reminderKey(Reminder r) => 'reminder.${r.name}';

  Future<void> setReminder(Reminder r, bool on) =>
      _set(_reminderKey(r), on ? 'on' : 'off');
  Future<void> setReminderTime(Reminder r, int minutes) =>
      _set('${_reminderKey(r)}.time', '$minutes');
  Future<void> setReminderDays(Set<int> days) =>
      _set('reminder.day.days', (days.toList()..sort()).join());
  Future<void> setRemindBefore(int days) =>
      _set('reminder.bills.before', '$days');
  Future<void> setHideInReminders(bool on) =>
      _set(_hideInRemindersKey, on ? 'on' : 'off');

  Future<void> setBudgetFigure(String value) => _set('budgetFigure', value);
  Future<void> setBudgetBars(String value) => _set('budgetBars', value);
  Future<void> setHomeCards(List<HomeSlot> slots) =>
      _set('homeCards', homeToText(slots));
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

  String _localDate(DateTime d) => '${budgetId(d)}-${_two(d.day)}';
  String _localTime(DateTime d) =>
      '${_localDate(d)}T${_two(d.hour)}:${_two(d.minute)}';
  String _two(int n) => n.toString().padLeft(2, '0');
}
