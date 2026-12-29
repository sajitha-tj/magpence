import 'entry.dart';
import 'money.dart';

/// Rows of text, as in a CSV file or on one sheet of a workbook.
typedef Sheet = List<List<String>>;

// CSV

String toCsv(Sheet rows) =>
    [for (final row in rows) '${row.map(_quoted).join(',')}\r\n'].join();

String _quoted(String cell) => RegExp(r'[",\r\n;\t]|^\s|\s$').hasMatch(cell)
    ? '"${cell.replaceAll('"', '""')}"'
    : cell;

/// A program for sheets runs a cell that starts like this as a formula, also
/// one that came from a note.
final _formula = RegExp(r"^'*\s*[=+\-@＝＋－＠]");

/// Puts an apostrophe before text that would run as a formula, which makes it
/// plain text. [withoutGuard] takes it off again.
String withGuard(String cell) => _formula.hasMatch(cell) ? "'$cell" : cell;

String withoutGuard(String cell) =>
    cell.startsWith("'") && _formula.hasMatch(cell) ? cell.substring(1) : cell;

/// Reads CSV that is split by commas, semicolons or tabs.
Sheet fromCsv(String text) {
  final source = text.startsWith('\uFEFF') ? text.substring(1) : text;
  final split = _splitterOf(source);
  final rows = <List<String>>[];
  var row = <String>[];
  final cell = StringBuffer();
  var quoted = false;
  void endCell() {
    row.add(cell.toString());
    cell.clear();
  }

  void endRow() {
    endCell();
    rows.add(row);
    row = [];
  }

  for (var i = 0; i < source.length; i++) {
    final c = source[i];
    if (quoted) {
      if (c != '"') {
        cell.write(c);
      } else if (i + 1 < source.length && source[i + 1] == '"') {
        cell.write('"');
        i++;
      } else {
        quoted = false;
      }
    } else if (c == '"' && cell.isEmpty) {
      quoted = true;
    } else if (c == split) {
      endCell();
    } else if (c == '\n') {
      endRow();
    } else if (c == '\r') {
      if (i + 1 >= source.length || source[i + 1] != '\n') endRow();
    } else {
      cell.write(c);
    }
  }
  if (cell.isNotEmpty || row.isNotEmpty) endRow();
  return rows;
}

/// The one of the three that is in the first lines most, outside of quotes.
String _splitterOf(String text) {
  final counts = {',': 0, ';': 0, '\t': 0};
  var quoted = false;
  var lines = 0;
  for (var i = 0; i < text.length && lines < 10; i++) {
    final c = text[i];
    if (c == '"') quoted = !quoted;
    if (quoted) continue;
    if (c == '\n') lines++;
    if (counts.containsKey(c)) counts[c] = counts[c]! + 1;
  }
  return counts.entries.reduce((a, b) => b.value > a.value ? b : a).key;
}

// The columns

/// What a column can hold, in the order that Magpence writes them.
enum SheetColumn {
  date('Date', ['date', 'day', 'datetime', 'timestamp']),
  time('Time', ['time', 'hour']),
  type('Type', ['type', 'kind', 'direction', 'drcr', 'incomeexpense']),
  amount('Amount', ['amount', 'value', 'sum', 'total', 'price']),
  currency('Currency', ['currency']),
  category('Category', ['category', 'categories']),
  account('Account', ['account', 'wallet', 'fromaccount', 'paymentmethod']),
  toAccount('To account', ['toaccount', 'transferto', 'destination']),
  note('Note', [
    'note', 'notes', 'description', 'remarks', 'remark', 'memo', 'comment', //
    'details', 'title', 'narration', 'payee',
  ]),
  tags('Tags', ['tags', 'tag', 'labels', 'label']),
  id('ID', []),

  // Only in files with an account that is kept separate.
  received('Received', []),
  receivedCurrency('Received currency', []),
  separate('Kept separate', []);

  const SheetColumn(this.title, this.names);

  /// The heading that Magpence writes.
  final String title;

  /// Headings of other apps, in small letters and without spaces.
  final List<String> names;
}

/// The columns of every file that Magpence makes.
final usualColumns = SheetColumn.values.sublist(0, SheetColumn.id.index + 1);

/// The columns that a person can choose for a file from elsewhere.
const choosableColumns = [
  SheetColumn.date,
  SheetColumn.time,
  SheetColumn.amount,
  SheetColumn.type,
  SheetColumn.category,
  SheetColumn.account,
  SheetColumn.toAccount,
  SheetColumn.note,
  SheetColumn.tags,
];

/// Finds the columns by their headings.
Map<SheetColumn, int> guessColumns(List<String> heading) {
  String plain(String s) => s.toLowerCase().replaceAll(RegExp('[^a-z]'), '');
  final found = <SheetColumn, int>{};
  // An exact name first, and then a heading that has the name in it, such as
  // `Txn date` or `Amount (Rs)`.
  for (final exact in [true, false]) {
    for (final column in choosableColumns) {
      if (found.containsKey(column)) continue;
      for (final (i, text) in heading.indexed) {
        if (found.containsValue(i)) continue;
        final words = text
            .toLowerCase()
            .split(RegExp('[^a-z]+'))
            .where((w) => w.isNotEmpty);
        final fits = exact
            ? column.names.contains(plain(text))
            : column.names.any(words.contains);
        if (fits) {
          found[column] = i;
          break;
        }
      }
    }
  }
  return found;
}

/// The columns of a file that Magpence made, or null for any other file.
Map<SheetColumn, int>? ownColumns(List<String> heading) {
  final titles = [for (final h in heading) h.trim()];
  final found = {
    for (final c in SheetColumn.values)
      if (titles.contains(c.title)) c: titles.indexOf(c.title),
  };
  return usualColumns.every(found.containsKey) ? found : null;
}

/// The row with the headings. Files from a bank often have some lines above it.
int headingRow(Sheet rows) {
  for (var i = 0; i < rows.length && i < 30; i++) {
    final found = guessColumns(rows[i]);
    if (found.containsKey(SheetColumn.date) &&
        found.containsKey(SheetColumn.amount)) {
      return i;
    }
  }
  final first = rows.indexWhere((r) => r.any((c) => c.trim().isNotEmpty));
  return first < 0 ? 0 : first;
}

// Values

/// Whether `03/12/2026` is the 3rd of December or the 12th of March.
enum DateOrder { dayFirst, monthFirst }

final _numbers = RegExp(r'^(\d{1,4})[-/.\s](\d{1,2})[-/.\s](\d{1,4})(?!\d)');

/// The order that all dates of a column fit in, or null when both do.
DateOrder? dateOrderOf(Iterable<String> cells) {
  var day = true, month = true;
  for (final cell in cells) {
    final m = _numbers.firstMatch(cell.trim());
    if (m == null || m[1]!.length > 2) continue;
    if (int.parse(m[1]!) > 12) month = false;
    if (int.parse(m[2]!) > 12) day = false;
  }
  if (day == month) return null;
  return day ? DateOrder.dayFirst : DateOrder.monthFirst;
}

/// Whether some date can be read in both ways, and gives another day in each.
bool needsDateOrder(Iterable<String> cells) =>
    dateOrderOf(cells) == null &&
    cells.any((c) {
      final m = _numbers.firstMatch(c.trim());
      return m != null &&
          m[1]!.length <= 2 &&
          int.parse(m[1]!) != int.parse(m[2]!);
    });

const _months = [
  'jan', 'feb', 'mar', 'apr', 'may', 'jun', //
  'jul', 'aug', 'sep', 'oct', 'nov', 'dec',
];

/// A day with the time, where the text has one. Null when it can't be read.
({DateTime day, bool hasTime})? parseDate(String text, DateOrder order) {
  final clean = text.trim();
  int year, month, day;
  final String rest;
  final numbers = _numbers.firstMatch(clean);
  if (numbers != null) {
    final [a, b, c] = [for (var i = 1; i < 4; i++) int.parse(numbers[i]!)];
    if (numbers[1]!.length == 4) {
      (year, month, day) = (a, b, c);
    } else if (order == DateOrder.dayFirst) {
      (day, month, year) = (a, b, c);
    } else {
      (month, day, year) = (a, b, c);
    }
    rest = clean.substring(numbers.end);
  } else {
    // `3 Dec 2026` and `December 3, 2026`, with or without the weekday.
    final words = RegExp(
      r'^(?:[a-z]+,?\s+)?(?:(\d{1,2})(?:st|nd|rd|th)?[\s-]+([a-z]{3,9})|([a-z]{3,9})\s+(\d{1,2})(?:st|nd|rd|th)?),?[\s-]+(\d{4})(?!\d)',
      caseSensitive: false,
    ).firstMatch(clean);
    if (words == null) return null;
    final name = (words[2] ?? words[3]!).toLowerCase().substring(0, 3);
    month = _months.indexOf(name) + 1;
    day = int.parse(words[1] ?? words[4]!);
    year = int.parse(words[5]!);
    rest = clean.substring(words.end);
  }
  if (year < 100) year += 2000;
  final date = DateTime(year, month, day);
  if (year < 1970 || year > 2100 || date.month != month || date.day != day) {
    return null;
  }
  final time = parseTime(rest.replaceFirst(RegExp(r'^[T,\s]+'), ''));
  return time == null
      ? (day: date, hasTime: false)
      : (day: DateTime(year, month, day, time.$1, time.$2), hasTime: true);
}

/// `13:45`, `1:45 PM` or `13:45:10` as hours and minutes.
(int, int)? parseTime(String text) {
  final m = RegExp(
    r'^(\d{1,2})[:.](\d{2})(?:[:.]\d{2}(?:\.\d+)?)?\s*([ap])?\.?(?:m\.?)?(?![a-z\d])',
    caseSensitive: false,
  ).firstMatch(text.trim());
  if (m == null) return null;
  var hour = int.parse(m[1]!);
  final minute = int.parse(m[2]!);
  final half = m[3]?.toLowerCase();
  if (half != null) {
    if (hour < 1 || hour > 12) return null;
    hour = hour % 12 + (half == 'p' ? 12 : 0);
  }
  return hour > 23 || minute > 59 ? null : (hour, minute);
}

/// An amount in thousandths, with its sign. Reads `1,250.50`, `1.250,50`,
/// `Rs 1,250`, `(540)` and `540-`. Null when it isn't an amount.
int? parseSheetAmount(String text) {
  var clean = text.trim().replaceAll('−', '-');
  final negative =
      (clean.startsWith('(') && clean.endsWith(')')) || clean.contains('-');
  // `Rs.` ends in a point that isn't a part of the number.
  clean = clean.replaceFirst(RegExp(r'^\D*[A-Za-z]\.'), '');
  // Takes off a currency before or after the number, and nothing within it.
  final m = RegExp(r"^[^\d.,]*([.,]?\d[\d.,'\s\u00A0]*)[^\d]*$")
      .firstMatch(clean);
  if (m == null) return null;
  clean = m[1]!.replaceAll(RegExp(r"['\s\u00A0]"), '');
  final comma = clean.lastIndexOf(','), dot = clean.lastIndexOf('.');
  if (comma >= 0 && dot >= 0) {
    clean = comma > dot
        ? clean.replaceAll('.', '').replaceAll(',', '.')
        : clean.replaceAll(',', '');
  } else if (comma >= 0) {
    final groups = RegExp(r'^\d{1,3}(,\d{2,3})*,\d{3}$').hasMatch(clean);
    clean = clean.replaceAll(',', groups ? '' : '.');
  } else if ('.'.allMatches(clean).length > 1) {
    if (!RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(clean)) return null;
    clean = clean.replaceAll('.', '');
  }
  final value = double.tryParse(clean);
  // One with hundreds of digits is no number at all.
  if (value == null || value > maxAmount) return null;
  final amount = (value * unitScale * (1 + 1e-15)).round();
  if (amount > maxAmount) return null;
  return negative ? -amount : amount;
}

/// What the text of a type column means, or null when it isn't known.
EntryType? parseType(String text) {
  final t = text.trim().toLowerCase();
  if (t.contains('transfer')) return EntryType.transfer;
  final words = t.split(RegExp('[^a-z]+'));
  if (words.any(
    const {
      'income', 'credit', 'cr', 'in', 'deposit', 'received', 'earned', //
    }.contains,
  )) {
    return EntryType.income;
  }
  if (words.any(
    const {
      'expense', 'expenses', 'debit', 'dr', 'out', 'withdrawal', 'spent', //
      'spending', 'payment',
    }.contains,
  )) {
    return EntryType.expense;
  }
  return null;
}

// Rows

/// One record as a file describes it, with names in place of IDs.
class SheetRecord {
  const SheetRecord({
    required this.row,
    required this.type,
    required this.amount,
    required this.when,
    this.hasTime = true,
    this.category,
    this.account,
    this.toAccount,
    this.note = '',
    this.tags = const [],
    this.id,
    this.currency,
    this.received,
    this.receivedCurrency,
    this.separate = const {},
  });

  /// Its row in the file, with 1 as the first.
  final int row;
  final EntryType type;
  final int amount;
  final DateTime when;
  final bool hasTime;
  final String? category;
  final String? account;
  final String? toAccount;
  final String note;
  final List<String> tags;
  final String? id;

  // Only from a file that Magpence made.
  final String? currency;
  final int? received;
  final String? receivedCurrency;

  /// The accounts in this row that are kept separate, by [nameKey].
  final Set<String> separate;
}

class SheetReading {
  const SheetReading(this.records, this.problems);

  final List<SheetRecord> records;

  /// The rows that can't be read, with the reason.
  final List<(int, String)> problems;
}

/// Reads the rows below [heading].
SheetReading readSheet(
  Sheet rows, {
  required int heading,
  required Map<SheetColumn, int> columns,
  DateOrder order = DateOrder.dayFirst,
}) {
  String? cell(List<String> row, SheetColumn column) {
    final i = columns[column];
    if (i == null || i >= row.length) return null;
    final text = row[i].trim();
    return text.isEmpty ? null : text;
  }

  final body = [
    for (var i = heading + 1; i < rows.length; i++)
      if (rows[i].any((c) => c.trim().isNotEmpty)) (i + 1, rows[i]),
  ];
  // Without a type, the sign tells, as long as the file uses signs at all.
  final signed = body.any((r) {
    final amount = cell(r.$2, SheetColumn.amount);
    return amount != null && (parseSheetAmount(amount) ?? 0) < 0;
  });
  final records = <SheetRecord>[];
  final problems = <(int, String)>[];
  final ids = <String>{};
  for (final (number, row) in body) {
    void problem(String text) => problems.add((number, text));

    final dateText = cell(row, SheetColumn.date);
    if (dateText == null) {
      problem('There is no date');
      continue;
    }
    final date = parseDate(dateText, order);
    if (date == null) {
      problem('The date is “${_short(dateText)}”');
      continue;
    }
    final amountText = cell(row, SheetColumn.amount);
    if (amountText == null) {
      problem('There is no amount');
      continue;
    }
    final amount = parseSheetAmount(amountText);
    if (amount == null) {
      problem('The amount is “${_short(amountText)}”');
      continue;
    }
    if (amount == 0) {
      problem('The amount is 0');
      continue;
    }
    final typeText = cell(row, SheetColumn.type);
    final type = typeText == null
        ? (signed && amount > 0 ? EntryType.income : EntryType.expense)
        : parseType(typeText);
    if (type == null) {
      problem('The type is “${_short(typeText!)}”');
      continue;
    }
    final account = cell(row, SheetColumn.account);
    final toAccount = cell(row, SheetColumn.toAccount);
    if (type == EntryType.transfer &&
        (toAccount == null || nameKey(toAccount) == nameKey(account ?? ''))) {
      problem('The transfer needs two accounts');
      continue;
    }
    final timeText = cell(row, SheetColumn.time);
    final time = timeText == null ? null : parseTime(timeText);
    if (timeText != null && time == null) {
      problem('The time is “${_short(timeText)}”');
      continue;
    }
    final hasTime = time != null || date.hasTime;
    final (hour, minute) =
        time ?? (date.hasTime ? (date.day.hour, date.day.minute) : (12, 0));
    final id = cell(row, SheetColumn.id);
    final tagText = cell(row, SheetColumn.tags);
    final tags = <String, String>{};
    for (final tag in _namesIn(tagText)) {
      final name = tag.trim().replaceFirst(RegExp('^#'), '');
      if (name.isNotEmpty) tags.putIfAbsent(nameKey(name), () => name);
    }
    final received = parseSheetAmount(cell(row, SheetColumn.received) ?? '');
    final separateText = cell(row, SheetColumn.separate);
    final separate = {for (final name in _namesIn(separateText)) nameKey(name)};
    records.add(
      SheetRecord(
        row: number,
        type: type,
        amount: amount.abs(),
        when: DateTime(
          date.day.year,
          date.day.month,
          date.day.day,
          hour,
          minute,
        ),
        hasTime: hasTime,
        category: type == EntryType.transfer && separate.isEmpty
            ? null
            : cell(row, SheetColumn.category),
        currency: cell(row, SheetColumn.currency)?.toUpperCase(),
        received: received == 0 ? null : received?.abs(),
        receivedCurrency: cell(
          row,
          SheetColumn.receivedCurrency,
        )?.toUpperCase(),
        separate: separate,
        account: account,
        toAccount: type == EntryType.transfer ? toAccount : null,
        note: cell(row, SheetColumn.note) ?? '',
        tags: [...tags.values],
        // A row that someone copied to make another has the same ID.
        id: id != null && RegExp(r'^[\w-]{1,80}$').hasMatch(id) && ids.add(id)
            ? id
            : null,
      ),
    );
  }
  return SheetReading(records, problems);
}

/// The names in one cell, split by commas.
List<String> _namesIn(String? cell) =>
    fromCsv(cell ?? '').firstOrNull ?? const [];

/// Names that differ only in capitals or in spaces around them are the same.
String nameKey(String name) => name.trim().toLowerCase();

String _short(String text) =>
    text.length > 24 ? '${text.substring(0, 24)}…' : text;
