import 'dart:convert';

import 'package:drift/drift.dart';

import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/interest.dart';
import '../domain/money.dart';
import '../domain/rate.dart';
import '../domain/rate_text.dart';
import '../domain/recurring.dart';
import 'database.dart';

/// Raised when a file can't be used, with a sentence to show.
class FileProblem implements Exception {
  const FileProblem(this.text);

  final String text;

  @override
  String toString() => text;
}

const _notABackup = FileProblem('This file isn’t a Magpence backup.');
const _damaged = FileProblem('This backup is damaged, so it can’t be used.');

/// Raised with the layout of the file, not with that of the database.
const _format = 1;

/// Settings about this phone's files, which are not a part of the records.
const _notInBackup = {lastBackupKey, liveRatesKey, agreedSitesKey, ...lockKeys};
const lastBackupKey = 'lastBackup';

/// Whether the app may look up rates. A backup from another phone must not
/// turn that on here.
const liveRatesKey = 'liveRates';

/// The banks whose sites the person agreed to contact, on this phone.
const agreedSitesKey = 'agreedSites';

/// App lock belongs to one phone, as it uses the lock of that phone.
const lockKeys = {
  appLockKey,
  lockAfterKey,
  hideInRecentsKey,
  addWithoutUnlockingKey, //
};
const appLockKey = 'appLock';
const lockAfterKey = 'lockAfter';
const hideInRecentsKey = 'hideInRecents';
const addWithoutUnlockingKey = 'addWithoutUnlocking';

/// Everything in the app at one moment: every table, row by row, under the
/// names that the database gives them. It is plain text, so that any phone or
/// computer can read it.
class Backup {
  const Backup._(this.savedAt, this.schema, this._tables);

  final DateTime savedAt;
  final int schema;
  final Map<String, List<Map<String, Object?>>> _tables;

  /// Reads the whole database.
  static Future<Backup> of(AppDatabase db, DateTime now) async =>
      Backup._(now, db.schemaVersion, {
        for (final table in _tablesOf(db))
          table.actualTableName: [
            for (final row
                in await db
                    .customSelect('SELECT * FROM "${table.actualTableName}"')
                    .get())
              if (!_isLeftOut(table, row.data)) row.data,
          ],
      });

  /// Reads a file, and checks every value in it before any is used.
  factory Backup.parse(String text, AppDatabase db) {
    final Object? file;
    try {
      file = jsonDecode(text);
    } on FormatException {
      throw _notABackup;
    }
    if (file is! Map<String, Object?> || file['app'] != 'magpence') {
      throw _notABackup;
    }
    final {'format': format, 'schema': schema, 'savedAt': at} = {
      'format': file['format'],
      'schema': file['schema'],
      'savedAt': file['savedAt'],
    };
    if (format is! int || schema is! int || at is! String) throw _damaged;
    if (format > _format || schema > db.schemaVersion) {
      throw const FileProblem(
        'This backup is from a newer version of Magpence. Update the app, '
        'then try again.',
      );
    }
    final savedAt = DateTime.tryParse(at);
    final tables = file['tables'];
    if (savedAt == null || tables is! Map<String, Object?>) throw _damaged;
    final backup = Backup._(savedAt, schema, {
      for (final table in _tablesOf(db))
        table.actualTableName: _checked(table, tables[table.actualTableName]),
    });
    // An amount in another currency must never get into a total.
    if (backup._tables['accounts']!.any(
      (a) => a['currency'] != null && a['separate'] != 1,
    )) {
      throw _damaged;
    }
    // The app can't work without an account to put a record in.
    if (!backup._tables['accounts']!.any(
          (a) => a['archived'] != 1 && a['separate'] != 1,
        ) ||
        backup._tables['categories']!.isEmpty) {
      throw _damaged;
    }
    final currencyOf = {
      for (final a in backup._tables['accounts']!) a['id']: a['currency'],
    };
    for (final table in ['entries', 'recurring_items']) {
      if (!backup._tables[table]!.every((r) => _hasGoodSides(r, currencyOf))) {
        throw _damaged;
      }
    }
    return backup;
  }

  String toText() => jsonEncode({
    'app': 'magpence',
    'format': _format,
    'schema': schema,
    'savedAt': savedAt.toIso8601String(),
    'tables': _tables,
  });

  /// Puts this in the place of everything in the database. Call it in a
  /// transaction, so that a failure leaves things as they were.
  Future<void> write(AppDatabase db) async {
    final tables = _tablesOf(db).toList();
    for (final table in tables.reversed) {
      await db.customStatement('DELETE FROM "${table.actualTableName}"');
    }
    for (final table in tables) {
      for (final row in _tables[table.actualTableName]!) {
        if (row.isEmpty) throw _damaged;
        await db.customInsert(
          'INSERT INTO "${table.actualTableName}" '
          '(${row.keys.map((k) => '"$k"').join(', ')}) '
          'VALUES (${List.filled(row.length, '?').join(', ')})',
          variables: [for (final v in row.values) Variable<Object>(v)],
        );
      }
    }
  }

  Iterable<Map<String, Object?>> get _counted => _tables['entries']!.where(
    (e) => e['deleted_at'] == null && e['pending'] != 1,
  );

  int get records => _counted.length;
  int get accounts => _tables['accounts']!.length;
  int get budgets => _tables['budgets']!.length;
  int get recurring => _tables['recurring_items']!.length;

  /// The day of the newest record, or null without any.
  DateTime? get lastRecord {
    DateTime? last;
    for (final e in _counted) {
      final when = DateTime.parse(e['local_time']! as String);
      if (last == null || when.isAfter(last)) last = when;
    }
    return last;
  }
}

/// The tables in the order that they refer to each other. The copies that are
/// kept on the phone are not a part of a backup.
Iterable<TableInfo> _tablesOf(AppDatabase db) =>
    db.allTables.where((t) => t != db.keptCopies);

bool _isLeftOut(TableInfo table, Map<String, Object?> row) =>
    table.actualTableName == 'settings' && _notInBackup.contains(row['key']);

const _aboveZero = {'amount', 'to_amount', 'every'};

/// The least and the most of what else has to make sense.
const _ranges = {
  'interest_rate': (1, maxInterestRate),
  'interest_tax': (0, maxInterestTax),
  'interest_months': (0, 12),
  'interest_day': (1, 28),
  'interest_month': (1, 12),
};

/// Text that has to be a date, or a date with a time.
const _dates = {
  'local_time', 'start_date', 'end_date', 'added_until', 'live_date', //
  'interest_since', 'interest_until', 'deposit_start', 'deposit_end',
};
final _date = RegExp(r'^\d{4}-\d\d-\d\d(T\d\d:\d\d)?$');

List<Map<String, Object?>> _checked(TableInfo table, Object? rows) {
  // An earlier version may not have had this table yet.
  if (rows == null) return const [];
  if (rows is! List) throw _damaged;
  final columns = table.columnsByName;
  return [
    for (final row in rows)
      if (row is! Map<String, Object?>)
        throw _damaged
      else if (!_isLeftOut(table, row))
        _checkedRow(columns, row),
  ];
}

Map<String, Object?> _checkedRow(
  Map<String, GeneratedColumn> columns,
  Map<String, Object?> row,
) {
  for (final MapEntry(key: name, :value) in row.entries) {
    final column = columns[name];
    if (column == null) throw _damaged;
    final fits = value == null
        ? column.$nullable
        : column.type == DriftSqlType.string
        ? value is String
        : column.type == DriftSqlType.double
        ? value is num && value.isFinite && value > 0
        : value is int;
    if (!fits) throw _damaged;
    if (value is String && _dates.contains(name)) {
      if (!_date.hasMatch(value) || DateTime.tryParse(value) == null) {
        throw _damaged;
      }
    }
    if (name == 'interest_before' &&
        value is String &&
        parseEarlier(value) == null) {
      throw _damaged;
    }
    if ((name == 'currency' || name == 'base') &&
        value != null &&
        !currencies.any((c) => c.code == value)) {
      throw _damaged;
    }
    // The app opens this address, if the person agrees to it again.
    if (name == 'address' &&
        value is String &&
        parseBankAddress(value) == null) {
      throw _damaged;
    }
    final names = switch (name) {
      'type' => EntryType.values.asNameMap(),
      'repeat' => Repeat.values.asNameMap(),
      'unit' => RateUnit.values.asNameMap(),
      _ => null,
    };
    if (names != null && !names.containsKey(value)) throw _damaged;
    // No amount is zero or less, and nothing repeats every 0 months.
    if (value is int && _aboveZero.contains(name) && value < 1) {
      // Interest that waits can have come to nothing.
      final isEmptyInterest = row['source'] == interestSource;
      // And nobody may know yet what has to be sent.
      final isUnknown =
          row['type'] == EntryType.transfer.name && row['to_amount'] != null;
      if (name != 'amount' ||
          value != 0 ||
          row['pending'] != 1 ||
          !isEmptyInterest && !isUnknown) {
        throw _damaged;
      }
    }
    if ((value, _ranges[name]) case (final int n, (final least, final most))
        when n < least || n > most) {
      throw _damaged;
    }
  }
  for (final column in columns.values) {
    if (column.requiredDuringInsert && !row.containsKey(column.name)) {
      throw _damaged;
    }
  }
  if (columns.containsKey('deposit_start') && !_hasGoodTerm(row)) {
    throw _damaged;
  }
  return row;
}

/// Whether the deposit of an account has both dates, in their order.
bool _hasGoodTerm(Map<String, Object?> account) {
  final start = account['deposit_start'], end = account['deposit_end'];
  if (start == null && end == null) return account['interest_months'] != 0;
  return start is String &&
      end is String &&
      isTerm(DateTime.parse(start), DateTime.parse(end));
}

/// Whether the accounts of a record or a recurring one exist, and a transfer has
/// all that it needs. [currencyOf] has the currency of every account.
bool _hasGoodSides(Map<String, Object?> row, Map<Object?, Object?> currencyOf) {
  final from = row['account_id'], to = row['to_account_id'];
  if (!currencyOf.containsKey(from) ||
      to != null && !currencyOf.containsKey(to)) {
    return false;
  }
  final isRecurring = row.containsKey('start_date');
  if (row['type'] != EntryType.transfer.name) return !isRecurring || to == null;
  final arrives = row['to_amount'];
  if (to == null ||
      to == from ||
      row['amount']! as int > maxAmount ||
      arrives is int && arrives > maxAmount) {
    return false;
  }
  // An account without a currency has that of the app, which can have been
  // another one back then.
  final (a, b) = (currencyOf[from], currencyOf[to]);
  return isRecurring || arrives != null || a == null || b == null || a == b;
}
