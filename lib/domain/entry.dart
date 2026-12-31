/// Money out, money in, or money moved between two of your own accounts.
enum EntryType { expense, income, transfer }

/// The [Entry.source] of interest. Never change it, as records have it.
const interestSource = 'interest';

/// One record of income, spending or a transfer.
class Entry {
  const Entry({
    required this.id,
    required this.type,
    required this.amount,
    required this.accountId,
    required this.when,
    this.toAccountId,
    this.categoryId,
    this.note = '',
    this.tagIds = const [],
    this.source = 'manual',
    this.pending = false,
    this.deletedAt,
    this.toAmount,
    this.original,
  });

  final String id;
  final EntryType type;

  /// In thousandths, see `money.dart`. Always above zero, but for interest that
  /// waits and has come to nothing, which isn't shown, and for a transfer that
  /// waits because nobody knows yet what has to be sent.
  final int amount;
  final String accountId;

  /// Set for transfers only.
  final String? toAccountId;

  /// What arrived, when that is another currency than what was sent.
  final int? toAmount;

  /// Set for income and expenses, and for a transfer that counts as one of the
  /// two because it goes to or from a separate account.
  final String? categoryId;

  /// The local date and time shown on the clock when it happened.
  final DateTime when;
  final String note;
  final List<String> tagIds;

  /// Where the record came from: `manual`, `recurring` or [interestSource].
  final String source;

  /// Whether it waits for approval. Until then it is in no list or total.
  final bool pending;

  /// Set while the record is in the trash.
  final DateTime? deletedAt;

  /// The transfer that this income or expense stands for. See [asCounted].
  final Entry? original;

  /// How a transfer counts between an ordinary account and one that is kept
  /// separate: money that comes out is income, and money that goes in is an
  /// expense, both in the ordinary account.
  Entry asCounted(EntryType type, String category) => Entry(
    id: id,
    type: type,
    amount: type == EntryType.income ? toAmount ?? amount : amount,
    accountId: type == EntryType.income ? toAccountId! : accountId,
    categoryId: category,
    when: when,
    note: note,
    tagIds: tagIds,
    source: source,
    pending: pending,
    deletedAt: deletedAt,
    original: this,
  );

  /// Whether it is interest that the app worked out.
  bool get isInterest => source == interestSource;

  Entry copyWith({
    String? accountId,
    String? toAccountId,
    int? amount,
    String? categoryId,
    DateTime? when,
    bool? pending,
  }) => Entry(
    id: id,
    type: type,
    amount: amount ?? this.amount,
    accountId: accountId ?? this.accountId,
    toAccountId: toAccountId ?? this.toAccountId,
    toAmount: toAmount,
    categoryId: categoryId ?? this.categoryId,
    when: when ?? this.when,
    note: note,
    tagIds: tagIds,
    source: source,
    pending: pending ?? this.pending,
    deletedAt: deletedAt,
  );

  /// How this record changes the balance of [account].
  int effectOn(String account) {
    var effect = 0;
    if (accountId == account) {
      effect += type == EntryType.income ? amount : -amount;
    }
    if (type == EntryType.transfer && toAccountId == account) {
      effect += toAmount ?? amount;
    }
    return effect;
  }
}

/// Income and expenses added up. Transfers count as neither.
class Totals {
  const Totals(this.income, this.expense);

  factory Totals.of(Iterable<Entry> entries) {
    var income = 0, expense = 0;
    for (final e in entries) {
      if (e.type == EntryType.income) income += e.amount;
      if (e.type == EntryType.expense) expense += e.amount;
    }
    return Totals(income, expense);
  }

  final int income;
  final int expense;

  int get net => income - expense;
}

/// The amount per category for one [type], largest first.
List<MapEntry<String, int>> totalsByCategory(
  Iterable<Entry> entries,
  EntryType type,
) {
  final sums = <String, int>{};
  for (final e in entries) {
    final category = e.categoryId;
    if (e.type != type || category == null) continue;
    sums[category] = (sums[category] ?? 0) + e.amount;
  }
  return sums.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
}

/// What was spent on each day of the month that [month] is in, first day first.
List<int> spendingByDay(Iterable<Entry> entries, DateTime month) {
  final days = List.filled(DateTime(month.year, month.month + 1, 0).day, 0);
  for (final e in entries) {
    if (e.type == EntryType.expense &&
        e.when.year == month.year &&
        e.when.month == month.month) {
      days[e.when.day - 1] += e.amount;
    }
  }
  return days;
}
