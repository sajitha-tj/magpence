import 'entry.dart';

/// What the Transactions screen is narrowed down to.
class EntryFilter {
  const EntryFilter({
    this.text = '',
    this.type,
    this.accountId,
    this.categoryId,
    this.tagId,
    this.minAmount,
    this.maxAmount,
  });

  final String text;
  final EntryType? type;
  final String? accountId;
  final String? categoryId;
  final String? tagId;
  final int? minAmount;
  final int? maxAmount;

  /// How many choices on the filter sheet are in use.
  int get sheetCount => [
    accountId,
    categoryId,
    tagId,
    minAmount ?? maxAmount,
  ].where((v) => v != null).length;

  EntryFilter withText(String text) => _with(text: text, type: type);
  EntryFilter withType(EntryType? type) => _with(text: text, type: type);

  EntryFilter _with({required String text, required EntryType? type}) =>
      EntryFilter(
        text: text,
        type: type,
        accountId: accountId,
        categoryId: categoryId,
        tagId: tagId,
        minAmount: minAmount,
        maxAmount: maxAmount,
      );

  /// [searchText] gives the words of an entry that a search looks through.
  bool matches(Entry e, String Function(Entry) searchText) {
    if (type != null && e.type != type) return false;
    if (accountId != null &&
        e.accountId != accountId &&
        e.toAccountId != accountId) {
      return false;
    }
    if (categoryId != null && e.categoryId != categoryId) return false;
    if (tagId != null && !e.tagIds.contains(tagId)) return false;
    if (minAmount != null && e.amount < minAmount!) return false;
    if (maxAmount != null && e.amount > maxAmount!) return false;
    final query = text.trim().toLowerCase();
    return query.isEmpty || searchText(e).toLowerCase().contains(query);
  }
}
