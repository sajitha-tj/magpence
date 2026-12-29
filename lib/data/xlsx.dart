import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml_events.dart';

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

/// How much a file may unpack to, as a small one can hold very much. Tens of
/// thousands of records fit in this.
const _maxXml = 64 * 1024 * 1024;
const _maxRows = 100000;
const _maxColumns = 200;
const _maxCells = 2000000;
const _maxSheets = 500;
const _maxDepth = 100;

/// The longest text or tag. A cell in Excel holds 32,767 letters.
const _maxText = 1 << 20;

const _tooBig = FileProblem('This file is too big.');
const _unreadable = FileProblem(
  'This Excel file can’t be read. Save it as .xlsx or .csv, then try again.',
);

/// Whether the file starts like a zip, as each .xlsx does.
bool isZip(Uint8List bytes) =>
    bytes.length > 3 && bytes[0] == 0x50 && bytes[1] == 0x4B;

/// Reads the first sheet that has records in it, or else the first one with
/// anything at all.
///
/// The file is read piece by piece, as a phone could run out of memory on a
/// tree of all of its XML.
Sheet fromXlsx(Uint8List bytes) {
  final limit = _Limit();
  try {
    final zip = ZipDecoder().decodeBytes(bytes);

    /// Whether there is such a file.
    bool read(String path, _Reader reader) {
      final file = zip.find(path);
      if (file == null) return false;
      if (file.size > limit.bytes) limit.reached();
      final events = _Events(reader, limit);
      final xml = XmlEventDecoder(validateNesting: true)
          .startChunkedConversion(events);
      final out = SinkOutputStream(
        _Counted(
          utf8.decoder.startChunkedConversion(_Whole(xml, events, limit)),
          limit,
        ),
      );
      file.writeContent(out);
      out.flush();
      out.closeSync();
      return true;
    }

    final book = _BookReader();
    if (!read('xl/workbook.xml', book)) throw _unreadable;
    final links = _LinkReader();
    if (!read('xl/_rels/workbook.xml.rels', links)) throw _unreadable;
    final strings = _StringReader();
    read('xl/sharedStrings.xml', strings);
    final styles = _StyleReader();
    read('xl/styles.xml', styles);
    final dates = styles.dates;

    Sheet? first;
    for (final target
        in book.sheets
            .map((id) => links.targets[id])
            .toSet()
            .take(_maxSheets)) {
      if (target == null) continue;
      final path = target.startsWith('/') ? target.substring(1) : 'xl/$target';
      final sheet = _SheetReader(strings.all, dates, book.mac, limit);
      if (!read(path, sheet)) continue;
      final rows = sheet.rows;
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
    throw limit.isReached ? _tooBig : _unreadable;
  }
}

/// What is left of what one file may hold.
class _Limit {
  int bytes = _maxXml;
  int cells = _maxCells;
  bool isReached = false;

  Never reached() {
    isReached = true;
    throw _tooBig;
  }
}

/// Passes on what is unpacked, up to the limit.
class _Counted implements Sink<List<int>> {
  _Counted(this._next, this._limit);

  final Sink<List<int>> _next;
  final _Limit _limit;

  @override
  void add(List<int> data) {
    if ((_limit.bytes -= data.length) < 0) _limit.reached();
    // The unpacker uses its list again for the next piece.
    _next.add(Uint8List.fromList(data));
  }

  @override
  void close() => _next.close();
}

/// Splits the XML only before a tag. The XML package gives what it has at the
/// end of a piece, and would read half of `&amp;` as it is.
class _Whole implements Sink<String> {
  _Whole(this._next, this._events, this._limit);

  final Sink<String> _next;
  final _Events _events;
  final _Limit _limit;
  final _held = StringBuffer();

  /// How much was passed on since something was read from it.
  int _waiting = 0;

  @override
  void add(String text) {
    final at = text.lastIndexOf('<');
    if (at < 0) {
      _held.write(text);
    } else {
      _held.write(text.substring(0, at));
      _pass();
      _held.write(text.substring(at));
    }
    if (_held.length > _maxText) _limit.reached();
  }

  void _pass() {
    if (_held.isEmpty) return;
    final before = _events.count;
    _next.add(_held.toString());
    // What isn't complete yet is read again with each piece.
    _waiting = _events.count > before ? 0 : _waiting + _held.length;
    if (_waiting > _maxText) _limit.reached();
    _held.clear();
  }

  @override
  void close() {
    _pass();
    _next.close();
  }
}

/// Gives each tag and text to a reader.
class _Events implements Sink<List<XmlEvent>> {
  _Events(this._reader, this._limit);

  final _Reader _reader;
  final _Limit _limit;
  int count = 0;
  int _depth = 0;

  @override
  void add(List<XmlEvent> events) {
    count += events.length;
    for (final event in events) {
      switch (event) {
        case XmlStartElementEvent():
          _reader.start(event.localName, event);
          if (event.isSelfClosing) {
            _reader.end(event.localName);
          } else if (++_depth > _maxDepth) {
            _limit.reached();
          }
        case XmlEndElementEvent():
          _depth--;
          _reader.end(event.localName);
        case XmlTextEvent():
          _reader.text(event.value);
        case XmlCDATAEvent():
          _reader.text(event.value);
      }
    }
  }

  @override
  void close() {}
}

/// Takes what it needs from one XML file, by names without their prefix.
abstract class _Reader {
  void start(String name, XmlStartElementEvent tag) {}
  void end(String name) {}
  void text(String text) {}
}

/// `xl/workbook.xml`
class _BookReader extends _Reader {
  /// The links to the sheets, in order.
  final sheets = <String?>[];
  bool mac = false;

  @override
  void start(String name, XmlStartElementEvent tag) {
    if (name == 'sheet') {
      sheets.add(
        tag.attributes
            .where((a) => a.localName == 'id' && a.namespacePrefix != null)
            .firstOrNull
            ?.value,
      );
    } else if (name == 'workbookPr') {
      mac |= const {'1', 'true'}.contains(tag.getAttribute('date1904'));
    }
  }
}

class _LinkReader extends _Reader {
  final targets = <String?, String?>{};

  @override
  void start(String name, XmlStartElementEvent tag) {
    if (name == 'Relationship') {
      targets[tag.getAttribute('Id')] = tag.getAttribute('Target');
    }
  }
}

/// The text in all runs of a cell, without the reading aids of Japanese.
mixin _RunReader on _Reader {
  final _runs = StringBuffer();
  bool _inText = false;
  bool _inAid = false;

  void _startRun(String name) {
    if (name == 'rPh') _inAid = true;
    if (name == 't') _inText = !_inAid;
  }

  void _endRun(String name) {
    if (name == 'rPh') _inAid = false;
    if (name == 't') _inText = false;
  }

  String _takeRuns() {
    final text = _runs.toString();
    _runs.clear();
    return text;
  }

  @override
  void text(String text) {
    if (_inText) _runs.write(text);
  }
}

class _StringReader extends _Reader with _RunReader {
  final all = <String>[];

  @override
  void start(String name, XmlStartElementEvent tag) => _startRun(name);

  @override
  void end(String name) {
    _endRun(name);
    if (name == 'si') all.add(_takeRuns());
  }
}

class _StyleReader extends _Reader {
  final _codes = <int?, String>{};
  final _formats = <int>[];
  bool _inCells = false;

  @override
  void start(String name, XmlStartElementEvent tag) {
    int? format() => int.tryParse(tag.getAttribute('numFmtId') ?? '');
    if (name == 'numFmt') {
      _codes[format()] = tag.getAttribute('formatCode') ?? '';
    } else if (name == 'cellXfs') {
      _inCells = true;
    } else if (name == 'xf' && _inCells) {
      _formats.add(format() ?? 0);
    }
  }

  @override
  void end(String name) {
    if (name == 'cellXfs') _inCells = false;
  }

  /// The styles that show a number as a date or a time.
  Set<int> get dates {
    final are = {for (final id in _formats.toSet()) id: _isDate(id)};
    return {
      for (final (i, id) in _formats.indexed)
        if (are[id]!) i,
    };
  }

  bool _isDate(int id) {
    if ((id >= 14 && id <= 22) || (id >= 45 && id <= 47)) return true;
    final code = _codes[id];
    if (code == null) return false;
    // Leaves out text in quotes, colours and escaped letters.
    final plain = code
        .replaceAll(RegExp(r'"[^"]*"|\\.|_.'), '')
        .replaceAll(RegExp(r'\[(?!h+\]|m+\]|s+\])[^\]]*\]'), '');
    return RegExp('[ymdhs]', caseSensitive: false).hasMatch(plain);
  }
}

class _SheetReader extends _Reader with _RunReader {
  _SheetReader(this._strings, this._dates, this._mac, this._limit);

  final List<String> _strings;
  final Set<int> _dates;
  final bool _mac;
  final _Limit _limit;

  final rows = <List<String>>[];
  List<String>? _row;

  /// The cell that is being read, unless it is too far to the right.
  XmlStartElementEvent? _cell;
  int _column = 0;
  StringBuffer? _value;
  bool _inValue = false;

  @override
  void start(String name, XmlStartElementEvent tag) {
    if (name == 'row') {
      // Empty rows are left out of the file, and still count.
      final number =
          int.tryParse(tag.getAttribute('r') ?? '') ?? rows.length + 1;
      if (number > _maxRows || rows.length >= _maxRows) _limit.reached();
      while (rows.length < number - 1) {
        rows.add(const []);
      }
      rows.add(_row = []);
    } else if (name == 'c' && _row != null) {
      _column = _columnOf(tag.getAttribute('r')) ?? _row!.length;
      _cell = _column < _maxColumns ? tag : null;
      _value = null;
    } else if (_cell != null) {
      _startRun(name);
      _inValue = name == 'v' && _value == null;
      if (_inValue) _value = StringBuffer();
    }
  }

  @override
  void end(String name) {
    _endRun(name);
    if (name == 'v') _inValue = false;
    if (name == 'row') _row = null;
    final cell = _cell;
    if (name != 'c' || cell == null) return;
    final row = _row!;
    final before = row.length;
    while (row.length < _column) {
      row.add('');
    }
    row.add(_cellText(cell, _value?.toString(), _takeRuns()));
    _cell = null;
    if ((_limit.cells -= row.length - before) < 0) _limit.reached();
  }

  @override
  void text(String text) {
    super.text(text);
    if (_inValue) _value!.write(text);
  }

  String _cellText(XmlStartElementEvent cell, String? value, String runs) {
    final type = cell.getAttribute('t') ?? 'n';
    if (type == 'inlineStr') return runs;
    if (value == null) return '';
    if (type == 's') return _strings[int.parse(value)];
    if (type != 'n') return value;
    final number = double.tryParse(value);
    // Nothing that is a date or an amount is this big.
    if (number == null || !(number.abs() < 1e15)) return value;
    if (!_dates.contains(int.tryParse(cell.getAttribute('s') ?? '') ?? 0)) {
      // Four places and no exponent, so that it can only be read in one way.
      final digits = number.toStringAsFixed(4);
      return digits.replaceFirst(RegExp(r'\.?0+$'), '');
    }
    if (number.abs() > 1e6) return value;
    final minutes = (number * 1440).round();
    final at = _start.add(Duration(days: _mac ? 1462 : 0, minutes: minutes));
    final text = at.toIso8601String();
    if (number < 1) return text.substring(11, 16);
    return minutes % 1440 == 0 ? text.substring(0, 10) : text.substring(0, 16);
  }
}

/// `C7` is in column 2.
int? _columnOf(String? at) {
  final letters = RegExp('^[A-Z]{1,3}').stringMatch(at ?? '');
  if (letters == null) return null;
  return letters.codeUnits.fold(0, (sum, c) => sum * 26 + c - 64) - 1;
}
