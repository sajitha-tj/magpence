import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../domain/entry.dart';
import '../domain/sheet.dart';
import 'backup.dart';
import 'store.dart';
import 'xlsx.dart';

const xlsxType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
const csvType = 'text/csv';
const backupType = 'application/json';

/// The columns about separate accounts are there only when they are needed.
List<String> _heading(bool separate) => [
  for (final c in separate ? SheetColumn.values : usualColumns) c.title,
];

bool _hasSeparate(AppStore store, Iterable<Entry> entries) => entries.any(
  (e) => store.isSeparate(e.accountId) || store.isSeparate(e.toAccountId),
);

/// The oldest record first, as in a book of accounts.
List<Entry> _inOrder(Iterable<Entry> entries) => entries.toList()
  ..sort((a, b) {
    final byTime = a.when.compareTo(b.when);
    return byTime != 0 ? byTime : a.id.compareTo(b.id);
  });

String _typeName(EntryType type) => switch (type) {
  EntryType.expense => 'Expense',
  EntryType.income => 'Income',
  EntryType.transfer => 'Transfer',
};

/// Names in one cell. One with a comma in it is put in quotes.
String _list(List<String> names) =>
    names.isEmpty ? '' : toCsv([names]).trimRight();

String _day(DateTime d) => d.toIso8601String().substring(0, 10);
String _time(DateTime d) => d.toIso8601String().substring(11, 16);

/// The cells after the amount, which are text in both kinds of file.
List<String> _texts(AppStore store, Entry e) => [
  store.currencyOf(e.accountId).code,
  store.category(e.categoryId)?.name ?? '',
  store.account(e.accountId)!.name,
  store.account(e.toAccountId)?.name ?? '',
  e.note,
  _list([for (final id in e.tagIds) store.tag(id)!.name]),
  e.id,
];

/// The cells after the ID when there are separate accounts.
List<String> _moreTexts(AppStore store, Entry e) => [
  e.type == EntryType.transfer ? store.currencyOf(e.toAccountId).code : '',
  _list([
    for (final id in [e.accountId, e.toAccountId])
      if (store.isSeparate(id)) store.account(id)!.name,
  ]),
];

String _received(Entry e) =>
    e.type == EntryType.transfer ? _amount(e.toAmount ?? e.amount) : '';

/// The records as CSV. The mark at the start tells Excel how to read letters
/// that aren't English.
Uint8List recordsToCsv(AppStore store, Iterable<Entry> entries) {
  final separate = _hasSeparate(store, entries);
  final rows = [
    _heading(separate),
    for (final e in _inOrder(entries))
      [
        _day(e.when),
        _time(e.when),
        _typeName(e.type),
        _amount(e.amount),
        ..._texts(store, e).map(withGuard),
        if (separate) ...[_received(e), ..._moreTexts(store, e).map(withGuard)],
      ],
  ];
  return utf8.encode('\uFEFF${toCsv(rows)}');
}

/// Exact to the last thousandth, also after a change to a currency with fewer
/// decimal places.
String _amount(int amount) =>
    (amount / 1000).toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');

Uint8List recordsToXlsx(AppStore store, Iterable<Entry> entries) {
  final separate = _hasSeparate(store, entries);
  return toXlsx(
    _heading(separate),
    [
      for (final e in _inOrder(entries))
        [
          DayCell(e.when),
          TimeCell(e.when),
          TextCell(_typeName(e.type)),
          NumberCell(_amount(e.amount)),
          for (final text in _texts(store, e)) TextCell(text),
          if (separate) ...[
            _received(e).isEmpty
                ? const TextCell('')
                : NumberCell(_received(e)),
            for (final text in _moreTexts(store, e)) TextCell(text),
          ],
        ],
    ],
    widths: [
      ...const [12, 8, 10, 14, 10, 18, 16, 16, 30, 20, 36],
      if (separate) ...const [14, 18, 18],
    ],
    // Enough for every currency in the file.
    decimals: [
      store.currency.decimals,
      for (final a in store.accounts) store.currencyOf(a.id).decimals,
    ].reduce(max),
  );
}

/// The rows of an Excel or CSV file.
Sheet sheetFromFile(Uint8List bytes) {
  if (isZip(bytes)) return fromXlsx(bytes);
  // The old kind of Excel file, and one with a password.
  if (bytes.length > 3 && bytes[0] == 0xD0 && bytes[1] == 0xCF) {
    throw const FileProblem(
      'This kind of Excel file can’t be read. Save it as .xlsx or .csv, '
      'without a password, then try again.',
    );
  }
  final text = textFromFile(bytes);
  if (text.contains('\u0000')) {
    throw const FileProblem('This isn’t an Excel or CSV file.');
  }
  final rows = fromCsv(text);
  // Only Magpence's own files are known to have a guard on such text.
  if (rows.isEmpty || ownColumns(rows[headingRow(rows)]) == null) return rows;
  return [
    for (final row in rows) [for (final cell in row) withoutGuard(cell)],
  ];
}

String textFromFile(Uint8List bytes) {
  if (bytes.length > 1 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
    // Excel saves "Unicode text" like this.
    final data = ByteData.sublistView(bytes);
    return String.fromCharCodes([
      for (var i = 2; i + 1 < bytes.length; i += 2)
        data.getUint16(i, Endian.little),
    ]);
  }
  try {
    return utf8.decode(bytes);
  } on FormatException {
    return latin1.decode(bytes);
  }
}
