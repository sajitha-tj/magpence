import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml.dart';

import '../domain/sheet.dart';
import 'backup.dart';

// An .xlsx file is a zip of XML files. Magpence writes one plain sheet, and
// reads the text of the cells and nothing else.

const _main = 'http://schemas.openxmlformats.org/spreadsheetml/2006/main';
const _relations =
    'http://schemas.openxmlformats.org/officeDocument/2006/relationships';
const _types = 'application/vnd.openxmlformats-officedocument.spreadsheetml';

/// What a cell holds: text, a number as text, a day or a time of the day.
sealed class Cell {
  const Cell();
}

class TextCell extends Cell {
  const TextCell(this.text);
  final String text;
}

class NumberCell extends Cell {
  const NumberCell(this.digits);
  final String digits;
}

class DayCell extends Cell {
  const DayCell(this.day);
  final DateTime day;
}

class TimeCell extends Cell {
  const TimeCell(this.time);
  final DateTime time;
}

/// Makes a workbook with one sheet. Its first row stays on the screen.
Uint8List toXlsx(
  List<String> heading,
  List<List<Cell>> rows, {
  required List<int> widths,
  required int decimals,
}) {
  final sheet = StringBuffer('<worksheet xmlns="$_main"><sheetViews>')
    ..write('<sheetView workbookViewId="0"><pane ySplit="1" topLeftCell="A2" ')
    ..write('activePane="bottomLeft" state="frozen"/></sheetView>')
    ..write('</sheetViews><cols>');
  for (final (i, width) in widths.indexed) {
    sheet.write(
      '<col min="${i + 1}" max="${i + 1}" width="$width" customWidth="1"/>',
    );
  }
  sheet.write('</cols><sheetData>');
  void writeRow(int number, Iterable<String> cells) =>
      sheet.write('<row r="$number">${cells.join()}</row>');
  String at(int column, int row) => '${String.fromCharCode(65 + column)}$row';
  writeRow(1, [
    for (final (i, text) in heading.indexed) _textCell(at(i, 1), text, 1),
  ]);
  for (final (i, row) in rows.indexed) {
    writeRow(i + 2, [
      for (final (j, cell) in row.indexed)
        switch (cell) {
          TextCell(text: '') => '',
          TextCell(:final text) => _textCell(at(j, i + 2), text, 0),
          NumberCell(:final digits) =>
            '<c r="${at(j, i + 2)}" s="4"><v>$digits</v></c>',
          DayCell(:final day) =>
            '<c r="${at(j, i + 2)}" s="2"><v>${_serial(day)}</v></c>',
          TimeCell(:final time) =>
            '<c r="${at(j, i + 2)}" s="3">'
                '<v>${(time.hour * 60 + time.minute) / 1440}</v></c>',
        },
    ]);
  }
  sheet.write('</sheetData></worksheet>');

  final amounts = decimals == 0 ? '#,##0' : '#,##0.${'0' * decimals}';
  final files = {
    '[Content_Types].xml':
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Override PartName="/xl/workbook.xml" ContentType="$_types.sheet.main+xml"/>'
        '<Override PartName="/xl/worksheets/sheet1.xml" ContentType="$_types.worksheet+xml"/>'
        '<Override PartName="/xl/styles.xml" ContentType="$_types.styles+xml"/>'
        '</Types>',
    '_rels/.rels':
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$_relations/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>',
    'xl/workbook.xml':
        '<workbook xmlns="$_main" xmlns:r="$_relations"><sheets>'
        '<sheet name="Records" sheetId="1" r:id="rId1"/></sheets></workbook>',
    'xl/_rels/workbook.xml.rels':
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="$_relations/worksheet" Target="worksheets/sheet1.xml"/>'
        '<Relationship Id="rId2" Type="$_relations/styles" Target="styles.xml"/>'
        '</Relationships>',
    'xl/styles.xml':
        '<styleSheet xmlns="$_main"><numFmts count="3">'
        '<numFmt numFmtId="164" formatCode="yyyy\\-mm\\-dd"/>'
        '<numFmt numFmtId="165" formatCode="hh:mm"/>'
        '<numFmt numFmtId="166" formatCode="$amounts"/></numFmts>'
        '<fonts count="2"><font><sz val="11"/><name val="Calibri"/></font>'
        '<font><b/><sz val="11"/><name val="Calibri"/></font></fonts>'
        '<fills count="2"><fill><patternFill patternType="none"/></fill>'
        '<fill><patternFill patternType="gray125"/></fill></fills>'
        '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
        '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
        '<cellXfs count="5">'
        '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
        '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
        '<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
        '<xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
        '<xf numFmtId="166" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
        '</cellXfs></styleSheet>',
    'xl/worksheets/sheet1.xml': '$sheet',
  };
  final zip = Archive();
  for (final MapEntry(key: name, value: text) in files.entries) {
    zip.addFile(
      ArchiveFile.bytes(
        name,
        utf8.encode(
          '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>\n$text',
        ),
      ),
    );
  }
  return ZipEncoder().encodeBytes(zip);
}

String _textCell(String at, String text, int style) {
  // XML can't hold these at all.
  final clean = text.replaceAll(
    RegExp('[\u0000-\u0008\u000B\u000C\u000E-\u001F\uFFFE\uFFFF]'),
    '',
  );
  final safe = const HtmlEscape(HtmlEscapeMode.element).convert(clean);
  return '<c r="$at" s="$style" t="inlineStr"><is>'
      '<t xml:space="preserve">$safe</t></is></c>';
}

/// Days are counted from here in every workbook but some old ones from a Mac.
final _start = DateTime.utc(1899, 12, 30);
int _serial(DateTime d) =>
    DateTime.utc(d.year, d.month, d.day).difference(_start).inDays;

/// A phone could run out of memory on more than this.
const _maxXml = 100 * 1024 * 1024;
const _maxRows = 100000;
const _maxColumns = 200;

const _unreadable = FileProblem(
  'This Excel file can’t be read. Save it as .xlsx or .csv, then try again.',
);

/// Whether the file starts like a zip, as each .xlsx does.
bool isZip(Uint8List bytes) =>
    bytes.length > 3 && bytes[0] == 0x50 && bytes[1] == 0x4B;

/// Reads the first sheet that has records in it, or else the first one with
/// anything at all.
Sheet fromXlsx(Uint8List bytes) {
  try {
    final zip = ZipDecoder().decodeBytes(bytes);
    XmlDocument? read(String path) {
      final file = zip.find(path);
      if (file == null) return null;
      if (file.size > _maxXml) throw const FileProblem('This file is too big.');
      return XmlDocument.parse(utf8.decode(file.readBytes()!));
    }

    final workbook = read('xl/workbook.xml')!;
    final links = {
      for (final r in _all(read('xl/_rels/workbook.xml.rels')!, 'Relationship'))
        r.getAttribute('Id'): r.getAttribute('Target')!,
    };
    final mac = _all(
      workbook,
      'workbookPr',
    ).any((p) => const {'1', 'true'}.contains(p.getAttribute('date1904')));
    final strings = [
      for (final s in _all(read('xl/sharedStrings.xml') ?? XmlDocument(), 'si'))
        _textOf(s),
    ];
    final dates = _dateStyles(read('xl/styles.xml'));

    Sheet? first;
    for (final sheet in _all(workbook, 'sheet')) {
      final id = sheet.attributes
          .where((a) => a.name.local == 'id' && a.name.prefix != null)
          .firstOrNull
          ?.value;
      final target = links[id];
      if (target == null) continue;
      final path = target.startsWith('/') ? target.substring(1) : 'xl/$target';
      final document = read(path);
      if (document == null) continue;
      final rows = _rows(document, strings, dates, mac);
      if (rows.isEmpty) continue;
      final heading = guessColumns(rows[headingRow(rows)]);
      if (heading.containsKey(SheetColumn.date) &&
          heading.containsKey(SheetColumn.amount)) {
        return rows;
      }
      first ??= rows;
    }
    return first ?? const [];
  } on FileProblem {
    rethrow;
  } catch (_) {
    // A damaged zip and odd XML can fail in many ways.
    throw _unreadable;
  }
}

Iterable<XmlElement> _all(XmlNode node, String name) =>
    node.descendants.whereType<XmlElement>().where((e) => e.name.local == name);

/// The text in all runs of a cell, without the reading aids of Japanese.
String _textOf(XmlElement cell) => [
  for (final t in _all(cell, 't'))
    if (t.parentElement?.name.local != 'rPh') t.innerText,
].join();

/// The styles that show a number as a date or a time.
Set<int> _dateStyles(XmlDocument? styles) {
  if (styles == null) return const {};
  final codes = {
    for (final f in _all(styles, 'numFmt'))
      int.tryParse(f.getAttribute('numFmtId') ?? ''):
          f.getAttribute('formatCode') ?? '',
  };
  bool isDate(int id) {
    if ((id >= 14 && id <= 22) || (id >= 45 && id <= 47)) return true;
    final code = codes[id];
    if (code == null) return false;
    // Leaves out text in quotes, colours and escaped letters.
    final plain = code
        .replaceAll(RegExp(r'"[^"]*"|\\.|_.'), '')
        .replaceAll(RegExp(r'\[(?!h+\]|m+\]|s+\])[^\]]*\]'), '');
    return RegExp('[ymdhs]', caseSensitive: false).hasMatch(plain);
  }

  final cells = _all(styles, 'cellXfs').firstOrNull;
  if (cells == null) return const {};
  return {
    for (final (i, xf) in cells.childElements.indexed)
      if (isDate(int.tryParse(xf.getAttribute('numFmtId') ?? '') ?? 0)) i,
  };
}

Sheet _rows(
  XmlDocument document,
  List<String> strings,
  Set<int> dates,
  bool mac,
) {
  final rows = <List<String>>[];
  for (final row in _all(document, 'row')) {
    // Empty rows are left out of the file, and still count.
    final number = int.tryParse(row.getAttribute('r') ?? '') ?? rows.length + 1;
    if (number > _maxRows) throw const FileProblem('This file is too big.');
    while (rows.length < number - 1) {
      rows.add(const []);
    }
    final cells = <String>[];
    for (final c in row.childElements.where((c) => c.name.local == 'c')) {
      final column = _columnOf(c.getAttribute('r')) ?? cells.length;
      if (column >= _maxColumns) break;
      while (cells.length < column) {
        cells.add('');
      }
      cells.add(_cellText(c, strings, dates, mac));
    }
    rows.add(cells);
  }
  return rows;
}

/// `C7` is in column 2.
int? _columnOf(String? at) {
  final letters = RegExp('^[A-Z]{1,3}').stringMatch(at ?? '');
  if (letters == null) return null;
  return letters.codeUnits.fold(0, (sum, c) => sum * 26 + c - 64) - 1;
}

String _cellText(
  XmlElement cell,
  List<String> strings,
  Set<int> dates,
  bool mac,
) {
  final type = cell.getAttribute('t') ?? 'n';
  if (type == 'inlineStr') return _textOf(cell);
  final value = cell.childElements
      .where((e) => e.name.local == 'v')
      .firstOrNull
      ?.innerText;
  if (value == null) return '';
  if (type == 's') return strings[int.parse(value)];
  if (type != 'n') return value;
  final number = double.tryParse(value);
  if (number == null) return value;
  if (!dates.contains(int.tryParse(cell.getAttribute('s') ?? '') ?? 0)) {
    // Four places and no exponent, so that it can only be read in one way.
    final digits = number.toStringAsFixed(4);
    return digits.replaceFirst(RegExp(r'\.?0+$'), '');
  }
  final minutes = (number * 1440).round();
  final at = _start.add(Duration(days: mac ? 1462 : 0, minutes: minutes));
  final text = at.toIso8601String();
  if (number < 1) return text.substring(11, 16);
  return minutes % 1440 == 0 ? text.substring(0, 10) : text.substring(0, 16);
}
