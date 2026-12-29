import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/backup.dart';
import 'package:magpence/data/import_plan.dart';
import 'package:magpence/data/record_files.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/data/xlsx.dart';
import 'package:magpence/domain/entry.dart';
import 'package:magpence/domain/sheet.dart';

import '../support/app.dart';

void main() {
  void at(String name, Future<void> Function() body) =>
      test(name, () => withClock(Clock.fixed(testNow), body));

  ImportPlan planOf(AppStore store, Sheet rows, {bool addLikely = false}) {
    final heading = headingRow(rows);
    return ImportPlan.of(
      store,
      readSheet(
        rows,
        heading: heading,
        columns: ownColumns(rows[heading]) ?? guessColumns(rows[heading]),
      ),
      addLikely: addLikely,
    );
  }

  Future<AppStore> filled() async {
    final store = await newStore();
    await store.setCurrency('LKR');
    await store.saveAccount(
      name: 'Bank, main',
      icon: 'bank',
      openingBalance: 0,
    );
    final bank = store.accounts.last.id;
    final trip = await store.addTag('Trip, Kandy');
    final work = await store.addTag('work');
    await store.saveEntry(
      record(1250.5, note: '=Lunch "special"\n& <tea>', tags: [trip, work]),
    );
    await store.saveEntry(
      record(90000, type: EntryType.income, when: DateTime(2026, 12, 1, 9)),
    );
    await store.saveEntry(record(2000, type: EntryType.transfer, to: bank));
    await store.saveEntry(record(0.005, note: 'සිංහල 🐦'));
    return store;
  }

  Set<Object> facts(AppStore s) => {
    for (final e in s.entries)
      (
        e.id,
        e.type,
        e.amount,
        e.when,
        e.note,
        s.category(e.categoryId)?.name,
        s.account(e.accountId)!.name,
        s.account(e.toAccountId)?.name,
        ([for (final t in e.tagIds) s.tag(t)!.name]..sort()).join('|'),
      ),
  };

  for (final (name, write) in [
    ('CSV', recordsToCsv),
    ('Excel', recordsToXlsx),
  ]) {
    at('$name comes back as it was, on this phone and on another', () async {
      final store = await filled();
      final rows = sheetFromFile(write(store, store.entries));
      final here = planOf(store, rows);
      expect(here.known, 4);
      expect(here.different, 0);
      expect(here.toAdd, isEmpty);
      expect(here.problems, isEmpty);

      final other = await newStore();
      final there = planOf(other, rows);
      expect(there.fresh, hasLength(4));
      expect(there.newAccounts, ['Bank, main']);
      expect(there.newTags, unorderedEquals(['Trip, Kandy', 'work']));
      expect(there.newCategories, isEmpty);
      expect(there.totals.income, 90000000);
      await other.importRecords(there);
      expect(facts(other), facts(store));
      expect(other.keptCopies.single.beforeImport, isTrue);
    });
  }

  at('notes that look like a formula are plain text in a CSV file', () async {
    const notes = [
      '=1+1', '+94 77 123', '-5 refund', '@home', "'=quoted", "''-twice", //
      "'tis fine", 'a=b', '＝1+1',
    ];
    final store = await newStore();
    for (final note in notes) {
      await store.saveEntry(record(1, note: note, category: null));
    }
    await store.saveAccount(name: '=Bank', icon: 'bank', openingBalance: 0);
    await store.saveEntry(
      record(2, type: EntryType.transfer, to: store.accounts.last.id),
    );
    final file = recordsToCsv(store, store.entries);
    final cells = fromCsv(utf8.decode(file)).expand((row) => row);
    expect(cells.where((c) => RegExp('^[=+@＝-]').hasMatch(c)), isEmpty);
    expect(cells, containsAll(["'=1+1", "''=quoted", "'tis fine", 'a=b']));

    final rows = sheetFromFile(file);
    final here = planOf(store, rows);
    expect((here.known, here.different), (notes.length + 1, 0));
    final other = await newStore();
    await other.importRecords(planOf(other, rows));
    expect(facts(other), facts(store));

    // A file from elsewhere is read as it is.
    expect(
      sheetFromFile(utf8.encode("Date,Amount,Note\n2026-12-01,5,'=x\n"))[1][2],
      "'=x",
    );
  });

  at('a record in the trash is brought back', () async {
    final store = await filled();
    final rows = sheetFromFile(recordsToCsv(store, store.entries));
    final before = facts(store);
    await store.moveToTrash(store.entries.first.id);
    final plan = planOf(store, rows);
    expect((plan.known, plan.fresh.length), (3, 1));
    await store.importRecords(plan);
    expect(facts(store), before);
    expect(store.trash, isEmpty);
  });

  at('a record that was changed in the file is left alone', () async {
    final store = await filled();
    final rows = sheetFromFile(recordsToCsv(store, store.entries));
    final before = facts(store);
    rows[1][3] = '7';
    final plan = planOf(store, rows);
    expect((plan.known, plan.different), (3, 1));
    await store.importRecords(plan);
    expect(facts(store), before);
  });

  at('rows without an ID that look alike are held back, one for one', () async {
    final store = await newStore();
    await store.saveEntry(record(300, note: 'Coffee'));
    final rows = [
      ['Date', 'Amount', 'Note', 'Category'],
      ['2026-12-28', '300', 'coffee', 'Snacks'],
      ['2026-12-28', '300', 'Coffee', 'Drinks'],
      ['2026-12-28', '300', 'Tea', ''],
    ];
    final plan = planOf(store, rows);
    expect((plan.likely.length, plan.fresh.length), (1, 2));
    expect([for (final c in plan.newCategories) c.$2], ['Drinks']);
    final all = planOf(store, rows, addLikely: true);
    expect(all.toAdd, hasLength(3));
    await store.importRecords(all);
    expect(store.entries, hasLength(4));
    final tea = store.entries.firstWhere((e) => e.note == 'Tea');
    expect(tea.categoryId, other);
    expect(tea.accountId, store.defaultAccount.id);
  });

  at('a second import of the same file finds it all', () async {
    final store = await newStore();
    final rows = [
      ['Date', 'Amount', 'Type', 'Account', 'To account', 'Category'],
      ['28/12/2026', '300', 'Transfer', 'CASH', 'Savings', ''],
      ['28/12/2026', '300', 'Income', 'Savings', '', 'Gift'],
      ['28/12/2026', '300', 'Income', 'savings', '', 'gift'],
    ];
    final plan = planOf(store, rows);
    expect(plan.newAccounts, ['Savings']);
    await store.importRecords(plan);
    expect(store.balanceOf(store.accounts.last.id), 900000);
    final again = planOf(store, rows);
    expect((again.likely.length, again.fresh.length), (3, 0));
  });

  at('a new category that Magpence knows gets its icon and colour', () async {
    final store = await newStore();
    await store.removeCategory('expense-travel');
    await store.importRecords(
      planOf(store, [
        ['Date', 'Amount', 'Type', 'Category'],
        ['2026-12-01', '5', 'Expense', 'travel'],
        ['2026-12-01', '5', 'Expense', 'Repairs'],
        ['2026-12-01', '5', 'Income', 'Travel'],
      ]),
    );
    expect(
      [
        for (final c in store.categories.reversed.take(3))
          (c.type, c.name, c.icon, c.color),
      ],
      unorderedEquals([
        (EntryType.expense, 'travel', 'plane', 0xFF1AA7D8),
        (EntryType.expense, 'Repairs', 'tag', 0xFF7B838F),
        (EntryType.income, 'Travel', 'tag', 0xFF7B838F),
      ]),
    );
  });

  group('Excel files of other programs', () {
    Uint8List workbook({
      String sheet = '',
      String strings = '',
      String styles = '',
      String book = '',
      String sheets = '',
    }) {
      final zip = Archive();
      void add(String name, String text) =>
          zip.addFile(ArchiveFile.bytes(name, utf8.encode(text)));
      add(
        'xl/workbook.xml',
        '<x:workbook xmlns:x="a" xmlns:r="b">$book<x:sheets>'
            '<x:sheet name="A" r:id="r1"/><x:sheet name="B" r:id="r2"/>$sheets'
            '</x:sheets></x:workbook>',
      );
      add(
        'xl/_rels/workbook.xml.rels',
        '<Relationships><Relationship Id="r1" Target="worksheets/a.xml"/>'
            '<Relationship Id="r2" Target="/xl/worksheets/b.xml"/></Relationships>',
      );
      add(
        'xl/worksheets/a.xml',
        '<worksheet><sheetData><row r="1"><c r="A1" t="str"><v>Hello</v></c>'
            '</row></sheetData></worksheet>',
      );
      add(
        'xl/worksheets/b.xml',
        '<worksheet><sheetData>$sheet</sheetData></worksheet>',
      );
      add('xl/sharedStrings.xml', '<sst>$strings</sst>');
      add('xl/styles.xml', '<styleSheet>$styles</styleSheet>');
      return ZipEncoder().encodeBytes(zip);
    }

    const strings =
        '<si><t>Date</t></si><si><r><t>Amo</t></r><r><t>unt</t></r></si>';
    const styles =
        '<numFmts><numFmt numFmtId="170" formatCode="[Red]0.0&quot;d&quot;"/>'
        '</numFmts><cellXfs><xf numFmtId="0"/><xf numFmtId="14"/>'
        '<xf numFmtId="170"/><xf numFmtId="22"/></cellXfs>';
    const sheet =
        '<row r="1"><c r="A1" t="s"><v>0</v></c><c r="C1" t="s"><v>1</v></c></row>'
        '<row r="3"><c r="A3" s="1"><v>46384</v></c><c r="C3" s="2"><v>0.1</v></c></row>'
        '<row r="4"><c r="A4" s="3"><v>46384.5</v></c><c r="C4"><v>1.2E3</v></c></row>';

    test('give the sheet with records, with real dates and numbers', () {
      expect(
        fromXlsx(workbook(sheet: sheet, strings: strings, styles: styles)),
        [
          ['Date', '', 'Amount'],
          <String>[],
          ['2026-12-28', '', '0.1'],
          ['2026-12-28T12:00', '', '1200'],
        ],
      );
    });

    test('can count days from 1904', () {
      final rows = fromXlsx(
        workbook(
          book: '<x:workbookPr date1904="1"/>',
          sheet: sheet.replaceAll('46384', '44922'),
          strings: strings,
          styles: styles,
        ),
      );
      expect(rows[2].first, '2026-12-28');
    });

    test('can hold a lot in a small file', () {
      final many = [
        for (var r = 5; r < 60000; r++)
          '<row r="$r"><c r="A$r" s="1"><v>46384</v></c><c r="B$r"><f>A1</f>'
              '<v>1</v></c><c r="C$r"><v>$r</v></c></row>',
      ].join();
      final watch = Stopwatch()..start();
      final rows = fromXlsx(
        workbook(sheet: '$sheet$many', strings: strings, styles: styles),
      );
      expect(rows.length, 59999);
      expect(rows.last, ['2026-12-28', '1', '59999']);
      expect(watch.elapsed, lessThan(const Duration(seconds: 20)));
      printOnFailure('${watch.elapsed}');
    });

    test('are read right wherever the pieces are cut', () {
      // The pieces are a power of two long, and this moves by one each time.
      for (var shift = 0; shift < 14; shift++) {
        final texts = [
          for (var r = 0; r < 6000; r++)
            '${'x' * (r == 0 ? shift : r % 7)}T&C <$r>\r\n"é🐦"&amp;\t&',
        ];
        String xml(String s) => s
            .replaceAll('&', '&amp;')
            .replaceAll('<', '&lt;')
            .replaceAll('é', '&#xE9;')
            .replaceAll('"', '&quot;');
        final inline = [
          for (final t in texts)
            '<row><c t="inlineStr"><is><t>${xml(t)}</t></is></c>'
                '<c t="str"><v>${xml(t)}</v></c></row>',
        ].join();
        final shared = [for (final t in texts) '<si><t>${xml(t)}</t></si>'];
        final byNumber = [
          for (var r = 0; r < texts.length; r++)
            '<row><c t="s"><v>${r + 2}</v></c></row>',
        ].join();
        // XML has one kind of line end.
        final expected = [for (final t in texts) t.replaceAll('\r\n', '\n')];
        final rows = fromXlsx(
          workbook(
            sheet: '$sheet$inline$byNumber',
            strings: '$strings${shared.join()}',
            styles: styles,
          ),
        ).skip(4).toList();
        expect(rows.map((r) => r.first), [...expected, ...expected]);
        expect(rows.take(6000).map((r) => r.last), expected);
      }
    });

    at('come back from a long export just as they were', () async {
      final store = await newStore();
      final plan = planOf(store, [
        ['Date', 'Amount', 'Note', 'Account', 'Category', 'Tags'],
        for (var i = 1; i <= 1500; i++)
          ['2026-12-01', '$i', 'Tea & cake at M&S\n<$i>', 'A&B', 'C&D', 'E&F'],
      ]);
      await store.importRecords(plan);
      for (final write in [recordsToXlsx, recordsToCsv]) {
        final back = planOf(store, sheetFromFile(write(store, store.entries)));
        expect((back.known, back.different), (1500, 0));
        expect([...back.toAdd, ...back.newAccounts, ...back.newTags], isEmpty);
      }
    });

    test('that are made to be slow are refused, or read in time', () {
      final problem = throwsA(isA<FileProblem>());
      final watch = Stopwatch()..start();
      final many = '<c/>' * 10000;
      expect(
        fromXlsx(
          workbook(
            sheet: '<row><c t="str"><v>Hi</v></c>$many</row>',
            sheets: '<x:sheet name="B" r:id="r2"/>' * 20000,
          ),
        ),
        isNotEmpty,
      );
      final pieces = '<![CDATA[ab]]>' * 200000;
      final rows = fromXlsx(
        workbook(
          sheet: '$sheet<row><c t="str"><v>$pieces</v></c></row>',
          strings: strings,
          styles: styles,
        ),
      );
      expect(rows.last.single.length, 400000);
      for (final sheet in [
        '<a>' * 1000000,
        '<row><c><v><![CDATA[${'<' * (20 << 20)}]]></v></c></row>',
        '<row ${'a' * (20 << 20)}="1"/>',
        '<!-- ${'< ' * (10 << 20)}',
      ]) {
        expect(() => fromXlsx(workbook(sheet: sheet)), problem);
      }
      expect(watch.elapsed, lessThan(const Duration(seconds: 30)));
    });

    test('that unpack to far too much are refused', () {
      final problem = throwsA(
        isA<FileProblem>().having((p) => p.text, 'text', contains('too big')),
      );
      // One long text, very many cells, and a row far down.
      for (final sheet in [
        '<row><c t="str"><v>${' ' * (70 << 20)}</v></c></row>',
        '<row><c r="GR1"/></row>' * 15000,
        '<row r="100001"/>',
      ]) {
        expect(() => fromXlsx(workbook(sheet: sheet)), problem);
      }
    });

    test('keep a number that is out of all bounds as text', () {
      final digits = '9' * 400;
      final rows = fromXlsx(
        workbook(
          sheet:
              '$sheet<row><c s="1"><v>1E300</v></c><c><v>1<![CDATA[2]]>&#51;'
              '</v></c><c><v>$digits</v></c></row>',
          strings: strings,
          styles: styles,
        ),
      );
      expect(rows.last, ['1E300', '123', digits]);
      final read = readSheet(rows, heading: 0, columns: guessColumns(rows[0]));
      expect(read.problems.last.$1, 5);
    });

    test('that are damaged or of another kind say so', () {
      final good = workbook(sheet: sheet, strings: strings, styles: styles);
      for (final bytes in [
        Uint8List.fromList(good.sublist(0, good.length ~/ 2)),
        Uint8List.fromList([0x50, 0x4B, 3, 4, 0, 0]),
        Uint8List.fromList([0xD0, 0xCF, 0x11, 0xE0, 0]),
        Uint8List.fromList([0x25, 0x50, 0, 0, 1]),
        workbook(sheet: '<row><c></row>'),
        workbook(sheet: '<row><c t="s"><v>7</v></c></row>'),
      ]) {
        expect(() => sheetFromFile(bytes), throwsA(isA<FileProblem>()));
      }
    });
  });
}
