import 'dart:isolate';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backup.dart';
import '../data/files.dart';
import '../data/record_files.dart';
import '../domain/entry.dart';
import '../domain/period.dart';
import 'file_widgets.dart';
import 'icons.dart';
import 'import_screen.dart';
import 'period_bar.dart';
import 'scope.dart';
import 'widgets.dart';

/// Asks for a file, and opens what is in it.
Future<void> importRecords(BuildContext context) async {
  final navigator = Navigator.of(context);
  final messenger = ScaffoldMessenger.of(context);
  try {
    final file = await openFile();
    if (file == null) return;
    // A big one, or one that may unpack to a lot, is read aside, so that the screen doesn't freeze.
    final bytes = file.bytes;
    final rows = bytes.length > 10000
        ? await Isolate.run(() => sheetFromFile(bytes))
        : sheetFromFile(bytes);
    if (!rows.any((r) => r.any((c) => c.trim().isNotEmpty))) {
      throw const FileProblem('There is nothing in this file.');
    }
    await navigator.push(
      MaterialPageRoute<void>(builder: (_) => ImportScreen(file.name, rows)),
    );
  } on FileProblem catch (e) {
    say(messenger, e.text);
  }
}

/// The way to the two things that a spreadsheet is for.
class ExportImportScreen extends StatefulWidget {
  const ExportImportScreen({super.key});

  @override
  State<ExportImportScreen> createState() => _ExportImportScreenState();
}

class _ExportImportScreenState extends State<ExportImportScreen>
    with OneAtATime {
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Export and import')),
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Panel(
            gap: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              LinkRow(
                leading: const MagIcon('up'),
                title: 'Export records',
                subtitle: 'To a file for Excel or Google Sheets',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(builder: (_) => const ExportScreen()),
                ),
              ),
              LinkRow(
                leading: const MagIcon('into'),
                title: 'Import records',
                subtitle: 'From an Excel or CSV file, from any app',
                onTap: () => once(() => importRecords(context)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Caution(
            'To move everything to a new phone, use Backup in Settings. It '
            'has your budgets and settings too.',
          ),
        ],
      ),
    ),
  );
}

enum _Span { month, year, all, dates }

/// Writes the records of some time to an Excel or CSV file.
class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> with OneAtATime {
  bool _excel = true;
  _Span _span = _Span.all;
  Period _period = Period.monthOf(clock.now());
  late DateTime _from = DateTime(clock.now().year, clock.now().month);
  late DateTime _to = _dayOf(clock.now());

  static DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

  bool _has(Entry e) => switch (_span) {
    _Span.all => true,
    _Span.dates =>
      !e.when.isBefore(_from) &&
          e.when.isBefore(DateTime(_to.year, _to.month, _to.day + 1)),
    _ => _period.contains(e.when),
  };

  String get _name {
    String iso(DateTime d) => d.toIso8601String().substring(0, 10);
    final span = switch (_span) {
      _Span.all => 'all records',
      _Span.dates => '${iso(_from)} to ${iso(_to)}',
      _ => _period.label,
    };
    return 'Magpence $span.${_excel ? 'xlsx' : 'csv'}';
  }

  Future<void> _save(List<Entry> records) async {
    final store = context.readStore;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final saved = await saveFile(
        _name,
        _excel ? xlsxType : csvType,
        (_excel ? recordsToXlsx : recordsToCsv)(store, records),
      );
      if (saved) {
        say(
          messenger,
          '${counted(records.length, 'record', 'records')} exported',
        );
      }
    } on FileProblem catch (e) {
      say(messenger, e.text);
    }
  }

  Future<void> _pick({required bool from}) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: from ? _from : _to,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100, 12, 31),
    );
    if (picked == null) return;
    setState(() {
      if (from) {
        _from = picked;
        if (_to.isBefore(picked)) _to = picked;
      } else {
        _to = picked;
        if (_from.isAfter(picked)) _from = picked;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final records = context.store.records.where(_has).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Export records')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text('Kind of file', style: context.title),
            const SizedBox(height: 8),
            Segmented(
              options: const {true: 'Excel', false: 'CSV'},
              selected: _excel,
              onPick: (excel) => setState(() => _excel = excel),
            ),
            const SizedBox(height: 20),
            Text('Which records', style: context.title),
            const SizedBox(height: 8),
            Segmented(
              options: const {
                _Span.month: 'Month',
                _Span.year: 'Year',
                _Span.all: 'All',
                _Span.dates: 'Dates',
              },
              selected: _span,
              onPick: (span) => setState(() {
                _span = span;
                if (span == _Span.month) {
                  _period = _period.withMode(PeriodMode.month);
                }
                if (span == _Span.year) {
                  _period = _period.withMode(PeriodMode.year);
                }
              }),
            ),
            const SizedBox(height: 8),
            switch (_span) {
              _Span.all => const SinceLine(),
              _Span.dates => Panel(
                gap: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                children: [
                  LinkRow(
                    leading: const MagIcon('left'),
                    title: 'From',
                    subtitle: fullDate(_from),
                    onTap: () => _pick(from: true),
                  ),
                  LinkRow(
                    leading: const MagIcon('right'),
                    title: 'To',
                    subtitle: fullDate(_to),
                    onTap: () => _pick(from: false),
                  ),
                ],
              ),
              _ => PeriodBar(_period, (p) => setState(() => _period = p)),
            },
            const SizedBox(height: 12),
            Panel(
              gap: 8,
              children: [
                if (records.isEmpty)
                  Text(
                    'There are no records in this time.',
                    style: context.muted,
                  )
                else ...[
                  FactLine('Records', '${records.length}'),
                  FactLine('First', fullDate(records.last.when)),
                  FactLine('Last', fullDate(records.first.when)),
                ],
              ],
            ),
            const SizedBox(height: 8),
            const Caution(
              'The file isn’t encrypted. Anyone who has it can read these '
              'records.',
            ),
            const SizedBox(height: 8),
            FilledButton(
              onPressed: records.isEmpty
                  ? null
                  : () => once(() => _save(records)),
              child: const Text('Save the file'),
            ),
          ],
        ),
      ),
    );
  }
}
