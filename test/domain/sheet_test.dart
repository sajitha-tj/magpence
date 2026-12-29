import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/sheet.dart';

void main() {
  group('CSV', () {
    test('comes back as it was written', () {
      const rows = [
        ['Note', 'Two\nlines', 'A "quote"'],
        ['a,b;c', ' spaces ', ''],
        ['සිංහල', 'tab\there', '−5'],
      ];
      expect(fromCsv(toCsv(rows)), rows);
      expect(fromCsv('\uFEFF${toCsv(rows)}'), rows);
    });

    test('can be split by semicolons or tabs, with any line ends', () {
      expect(fromCsv('a;b\n"1,5";2'), [
        ['a', 'b'],
        ['1,5', '2'],
      ]);
      expect(fromCsv('a\tb\r\n1\t2\r\n'), [
        ['a', 'b'],
        ['1', '2'],
      ]);
      expect(fromCsv('a,b\r1,2'), [
        ['a', 'b'],
        ['1', '2'],
      ]);
      expect(fromCsv(''), isEmpty);
    });

    test('keeps a quote inside of a cell', () {
      expect(fromCsv('5" pipe,1'), [
        ['5" pipe', '1'],
      ]);
    });
  });

  group('columns', () {
    test('are found by many names', () {
      expect(
        guessColumns([
          'Txn Date',
          'Description',
          'Amount (Rs)',
          'Income/Expense',
          'Wallet',
          'Labels',
        ]),
        {
          SheetColumn.date: 0,
          SheetColumn.note: 1,
          SheetColumn.amount: 2,
          SheetColumn.type: 3,
          SheetColumn.account: 4,
          SheetColumn.tags: 5,
        },
      );
    });

    test('are found below the lines that a bank puts on top', () {
      expect(
        headingRow([
          ['Statement of account'],
          [],
          ['Date', 'Details', 'Amount'],
          ['2026-12-01', 'Shop', '5'],
        ]),
        2,
      );
      expect(headingRow([]), 0);
    });

    test('of Magpence itself need all of its headings', () {
      final own = [for (final c in SheetColumn.values) c.title];
      expect(ownColumns(own), hasLength(own.length));
      expect(ownColumns(own.sublist(1)), isNull);
    });
  });

  group('dates', () {
    DateTime? read(String s, [DateOrder order = DateOrder.dayFirst]) =>
        parseDate(s, order)?.day;

    test('are read in the usual ways', () {
      final day = DateTime(2026, 12, 3);
      for (final s in [
        '2026-12-03',
        '2026/12/3',
        '03/12/2026',
        '3.12.26',
        '3 Dec 2026',
        'Dec 3, 2026',
        'Thursday, 3 December 2026',
        '3rd Dec 2026',
        '3-Dec-2026',
      ]) {
        expect(read(s), day, reason: s);
      }
      expect(read('12/03/2026', DateOrder.monthFirst), day);
    });

    test('can have a time', () {
      for (final s in [
        '2026-12-03T13:45',
        '2026-12-03 13:45:10',
        '03/12/2026, 1:45 PM',
        '2026-12-03T13:45:10.000',
      ]) {
        final date = parseDate(s, DateOrder.dayFirst)!;
        expect(date.day, DateTime(2026, 12, 3, 13, 45), reason: s);
        expect(date.hasTime, isTrue);
      }
      expect(parseTime('12:05 am'), (0, 5));
      expect(parseTime('12:05 pm'), (12, 5));
      expect(parseTime('25:00'), isNull);
    });

    test('that do not exist are not read', () {
      for (final s in [
        '2026-02-30',
        '31/04/2026',
        '3',
        'soon',
        '',
        '1/1/1800',
      ]) {
        expect(read(s), isNull, reason: s);
      }
    });

    test('tell their order when a day is above 12', () {
      expect(dateOrderOf(['03/04/2026', '25/04/2026']), DateOrder.dayFirst);
      expect(dateOrderOf(['03/04/2026', '04/25/2026']), DateOrder.monthFirst);
      expect(dateOrderOf(['03/04/2026']), isNull);
      expect(needsDateOrder(['03/04/2026']), isTrue);
      expect(needsDateOrder(['04/04/2026', '2026-01-02']), isFalse);
      expect(needsDateOrder(['03/04/2026', '25/04/2026']), isFalse);
    });
  });

  test('amounts are read in the usual ways', () {
    const amounts = {
      '1250': 1250000,
      '1,250.50': 1250500,
      '1.250,50': 1250500,
      '1,250': 1250000,
      '12,34,567': 1234567000,
      '12,50': 12500,
      '1.005': 1005,
      'Rs 1,250': 1250000,
      'Rs. 1,250.5': 1250500,
      '-540': -540000,
      '−540': -540000,
      '(540.00)': -540000,
      '540-': -540000,
      '540 LKR': 540000,
      '1 250,75': 1250750,
      "1'250.75": 1250750,
      '1.250.000': 1250000000,
      '.5': 500,
      '0': 0,
    };
    for (final MapEntry(:key, :value) in amounts.entries) {
      expect(parseSheetAmount(key), value, reason: key);
    }
    for (final s in ['', 'free', '1.2.3', '12 of 40', '9' * 20]) {
      expect(parseSheetAmount(s), isNull, reason: s);
    }
  });

  group('rows', () {
    SheetReading read(List<List<String>> rows) =>
        readSheet(rows, heading: 0, columns: guessColumns(rows.first));

    test('without a type go by the sign', () {
      final reading = read([
        ['Date', 'Amount'],
        ['2026-12-01', '-5'],
        ['2026-12-01', '7'],
      ]);
      expect(
        [for (final r in reading.records) (r.type, r.amount)],
        [(EntryType.expense, 5000), (EntryType.income, 7000)],
      );
    });

    test('without a type or any sign are expenses', () {
      final reading = read([
        ['Date', 'Amount'],
        ['2026-12-01', '5'],
      ]);
      expect(reading.records.single.type, EntryType.expense);
    });

    test('that cannot be read say why, with their number', () {
      final reading = read([
        ['Date', 'Amount', 'Type', 'Account', 'To account'],
        ['', '5', '', '', ''],
        ['soon', '5', '', '', ''],
        ['', '', '', '', ''],
        ['2026-12-01', '', '', '', ''],
        ['2026-12-01', 'free', '', '', ''],
        ['2026-12-01', '0', '', '', ''],
        ['2026-12-01', '5', 'magic', '', ''],
        ['2026-12-01', '5', 'Transfer', 'Cash', ''],
        ['2026-12-01', '5', 'Transfer', 'Cash', 'cash'],
      ]);
      expect(reading.records, isEmpty);
      expect(reading.problems, [
        (2, 'There is no date'),
        (3, 'The date is “soon”'),
        (5, 'There is no amount'),
        (6, 'The amount is “free”'),
        (7, 'The amount is 0'),
        (8, 'The type is “magic”'),
        (9, 'The transfer needs two accounts'),
        (10, 'The transfer needs two accounts'),
      ]);
    });

    test('with odd amounts or tags do not stop the rest', () {
      final digits = '9' * 400;
      final read = readSheet(
        [
          ['Date', 'Amount', 'Tags'],
          ['2026-12-01', digits, ''],
          ['2026-12-01', '-$digits', ''],
          ['2026-12-01', '0.$digits', ''],
          ['2026-12-01', '5', '""'],
          ['2026-12-01', '5', '"'],
        ],
        heading: 0,
        columns: const {
          SheetColumn.date: 0,
          SheetColumn.amount: 1,
          SheetColumn.tags: 2,
        },
      );
      expect([for (final p in read.problems) p.$1], [2, 3]);
      expect(read.problems.first.$2, startsWith('The amount is “999'));
      expect(
        [for (final r in read.records) r.tags],
        [isEmpty, isEmpty, isEmpty],
      );
    });

    test('can have several tags, and a short row is fine', () {
      final reading = read([
        ['Date', 'Amount', 'Tags', 'Note'],
        ['2026-12-01', '5', '#work, Trip, work'],
      ]);
      expect(reading.records.single.tags, ['work', 'Trip']);
      expect(reading.records.single.note, '');
    });
  });
}
