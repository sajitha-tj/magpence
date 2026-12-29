import 'package:material_ui/material_ui.dart';

import '../data/backup.dart';
import '../data/import_plan.dart';
import '../domain/entry.dart';
import '../domain/period.dart';
import '../domain/sheet.dart';
import 'file_widgets.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Asks which column holds what. A file that Magpence made skips this.
class ImportScreen extends StatefulWidget {
  const ImportScreen(this.name, this.rows, {super.key});

  final String name;
  final Sheet rows;

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  late final int _heading = headingRow(widget.rows);
  late final List<String> _titles = widget.rows[_heading];
  late final _own = ownColumns(_titles);
  late final Map<SheetColumn, int> _columns = _guess();
  DateOrder? _picked;

  Map<SheetColumn, int> _guess() {
    final found = guessColumns(_titles);
    // `Kind` can be the category just as well, so its words have to fit.
    if (!_cells(found[SheetColumn.type]).any((t) => parseType(t) != null)) {
      found.remove(SheetColumn.type);
    }
    return found;
  }

  List<String> _cells(int? column) => [
    if (column != null)
      for (final row in widget.rows.skip(_heading + 1))
        if (column < row.length) row[column],
  ];

  List<String> get _dates => _cells(_columns[SheetColumn.date]);

  String _title(int column) {
    final text = _titles[column].trim();
    return text.isNotEmpty ? text : 'Column ${column + 1}';
  }

  Future<void> _choose(SheetColumn column) async {
    final needed = column == SheetColumn.date || column == SheetColumn.amount;
    final picked = await showPanel<int>(
      context,
      title: _names[column]!,
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final (i, label) in [
            if (!needed) (-1, 'Not in the file'),
            for (var i = 0; i < _titles.length; i++) (i, _title(i)),
          ])
            LinkRow(
              leading: MagIcon(
                'check',
                color: i == (_columns[column] ?? -1)
                    ? context.colors.link
                    : Colors.transparent,
              ),
              title: label,
              trailing: const SizedBox.shrink(),
              onTap: () => Navigator.pop(context, i),
            ),
        ],
      ),
    );
    if (picked == null) return;
    setState(() {
      _columns.remove(column);
      if (picked >= 0) {
        // A column holds one thing.
        _columns
          ..removeWhere((_, i) => i == picked)
          ..[column] = picked;
      }
      if (column == SheetColumn.date) _picked = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final own = _own;
    if (own != null) {
      final reading = readSheet(widget.rows, heading: _heading, columns: own);
      return _CheckScreen(
        widget.name,
        reading,
        _onlyOne([
          for (final r in reading.records)
            if (!r.separate.contains(nameKey(r.account ?? ''))) ?r.currency,
        ]),
      );
    }
    final asks = needsDateOrder(_dates);
    final order = dateOrderOf(_dates) ?? _picked;
    final ready =
        _columns.containsKey(SheetColumn.date) &&
        _columns.containsKey(SheetColumn.amount);
    final reading = !ready
        ? null
        : readSheet(
            widget.rows,
            heading: _heading,
            columns: _columns,
            order: order ?? DateOrder.dayFirst,
          );
    final first = reading?.records.firstOrNull;
    return Scaffold(
      appBar: AppBar(title: const Text('Match the columns')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text(
              'Choose what each column of ${widget.name} is. Magpence has '
              'filled in what it could guess.',
              style: context.muted,
            ),
            const SizedBox(height: 12),
            Panel(
              gap: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              children: [
                for (final column in choosableColumns)
                  LinkRow(
                    leading: MagIcon(_icons[column]!),
                    title: _names[column]!,
                    subtitle: switch (_columns[column]) {
                      null => 'Not in the file',
                      final i => _title(i),
                    },
                    onTap: () => _choose(column),
                  ),
              ],
            ),
            if (asks) ...[
              const SizedBox(height: 12),
              Panel(
                children: [
                  Text(
                    'Which comes first in “${_dates.firstWhere((d) => needsDateOrder([d]))}”?',
                    style: context.title,
                  ),
                  Segmented(
                    options: const {
                      DateOrder.dayFirst: 'The day',
                      DateOrder.monthFirst: 'The month',
                    },
                    selected: _picked,
                    onPick: (order) => setState(() => _picked = order),
                  ),
                ],
              ),
            ],
            if (ready) ...[
              const SizedBox(height: 12),
              Panel(
                gap: 8,
                children: [
                  Text('First record', style: context.title),
                  if (first == null)
                    Text(
                      'No row can be read like this. The first one says: '
                      '${reading!.problems.firstOrNull?.$2 ?? 'nothing'}.',
                      style: context.muted,
                    )
                  else ...[
                    FactLine(
                      'Date',
                      first.hasTime
                          ? dateAndTime(context, first.when)
                          : fullDate(first.when),
                    ),
                    FactLine(
                      'Amount',
                      signedAmount(context, first.type, first.amount),
                      color: colorOfType(context, first.type),
                    ),
                    if (first.category != null)
                      FactLine('Category', first.category!),
                    if (first.account != null)
                      FactLine('Account', first.account!),
                    if (first.note.isNotEmpty) FactLine('Note', first.note),
                  ],
                ],
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: first == null || (asks && _picked == null)
                  ? null
                  : () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            _CheckScreen(widget.name, reading!, _currency),
                      ),
                    ),
              child: const Text('Next'),
            ),
          ],
        ),
      ),
    );
  }

  /// The currency that the file names, when it names just one.
  String? get _currency {
    final i = _titles.indexWhere((t) => nameKey(t) == 'currency');
    if (i < 0) return null;
    return _onlyOne([
      for (final row in widget.rows.skip(_heading + 1))
        if (i < row.length && row[i].trim().isNotEmpty)
          row[i].trim().toUpperCase(),
    ]);
  }

  static String? _onlyOne(List<String> codes) =>
      codes.toSet().length == 1 ? codes.first : null;
}

const _names = {
  SheetColumn.date: 'Date',
  SheetColumn.time: 'Time',
  SheetColumn.amount: 'Amount',
  SheetColumn.type: 'Expense or income',
  SheetColumn.category: 'Category',
  SheetColumn.account: 'Account',
  SheetColumn.toAccount: 'To account',
  SheetColumn.note: 'Note',
  SheetColumn.tags: 'Tags',
};
const _icons = {
  SheetColumn.date: 'date',
  SheetColumn.time: 'time',
  SheetColumn.amount: 'coins',
  SheetColumn.type: 'swap',
  SheetColumn.category: 'bag',
  SheetColumn.account: 'wallet',
  SheetColumn.toAccount: 'next',
  SheetColumn.note: 'note',
  SheetColumn.tags: 'tag',
};

/// How many rows are named before the rest is only counted.
const _shown = 20;

/// Shows what the import would do, before any of it is done.
class _CheckScreen extends StatefulWidget {
  const _CheckScreen(this.name, this.reading, this.currency);

  final String name;
  final SheetReading reading;
  final String? currency;

  @override
  State<_CheckScreen> createState() => _CheckScreenState();
}

class _CheckScreenState extends State<_CheckScreen> with OneAtATime {
  bool _addLikely = false;
  late ImportPlan _plan;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _makePlan();
  }

  void _makePlan() => _plan = ImportPlan.of(
    context.store,
    widget.reading,
    addLikely: _addLikely,
  );

  Future<void> _add() async {
    final store = context.readStore;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final count = _plan.toAdd.length;
    try {
      await store.importRecords(_plan);
      final copy = store.keptCopies.first.id;
      navigator.popUntil((r) => r.isFirst);
      say(
        messenger,
        '${counted(count, 'record', 'records')} added',
        onUndo: () async {
          try {
            await store.restoreBackup(
              await store.readKeptCopy(copy),
              fromFile: false,
            );
          } on FileProblem catch (e) {
            say(messenger, e.text);
          }
        },
      );
    } on FileProblem catch (e) {
      say(messenger, e.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final p = _plan;
    final totals = p.totals;
    final days = [for (final r in p.toAdd) r.when]..sort();
    final currency = widget.currency;
    final otherCurrency = currency != null && currency != store.currency.code;
    return Scaffold(
      appBar: AppBar(title: const Text('Check before adding')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Panel(
              gap: 8,
              children: [
                Text(widget.name, style: context.title),
                if (days.isNotEmpty)
                  Text(
                    sameDay(days.first, days.last)
                        ? fullDate(days.first)
                        : '${fullDate(days.first)} to ${fullDate(days.last)}',
                    style: context.muted,
                  ),
                FactLine('New records', '${p.toAdd.length}'),
                if (totals.income > 0)
                  FactLine(
                    'Income',
                    signedAmount(context, EntryType.income, totals.income),
                    color: context.colors.income,
                  ),
                if (totals.expense > 0)
                  FactLine(
                    'Expenses',
                    signedAmount(context, EntryType.expense, totals.expense),
                    color: context.colors.expense,
                  ),
                if (p.known > 0)
                  FactLine('Already in Magpence', '${p.known}, skipped'),
                if (p.different > 0)
                  FactLine('Changed in the file', '${p.different}, skipped'),
                if (p.problems.isNotEmpty)
                  FactLine(
                    'Can’t be read',
                    counted(p.problems.length, 'row', 'rows'),
                    color: context.colors.expense,
                  ),
              ],
            ),
            if (otherCurrency)
              Caution(
                'The amounts in this file are in $currency, and yours are in '
                '${store.currency.code}. They are added as they are, without '
                'changing one into the other.',
              ),
            if (p.different > 0)
              const Caution(
                'A record that you changed in the file stays as it is in '
                'Magpence. An import only adds records.',
              ),
            if (p.likely.isNotEmpty) ...[
              const SizedBox(height: 12),
              Panel(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                children: [
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      p.likely.length == 1
                          ? 'Add 1 that looks the same'
                          : 'Add ${p.likely.length} that look the same',
                      style: const TextStyle(fontSize: 15),
                    ),
                    subtitle: Text(
                      'You already have records with the same date, type and '
                      'amount',
                      style: context.muted,
                    ),
                    value: _addLikely,
                    onChanged: (on) => setState(() {
                      _addLikely = on;
                      _makePlan();
                    }),
                  ),
                ],
              ),
            ],
            if (p.newAccounts.isNotEmpty ||
                p.newCategories.isNotEmpty ||
                p.newTags.isNotEmpty) ...[
              const SizedBox(height: 12),
              Panel(
                gap: 8,
                children: [
                  Text('Will be added too', style: context.title),
                  for (final (one, many, names) in [
                    ('Account', 'Accounts', p.newAccounts),
                    (
                      'Category',
                      'Categories',
                      [for (final (_, name) in p.newCategories) name],
                    ),
                    ('Tag', 'Tags', p.newTags),
                  ])
                    if (names.isNotEmpty)
                      Text(
                        '${names.length == 1 ? one : many}: '
                        '${names.take(_shown).join(', ')}'
                        '${names.length > _shown ? ' and ${names.length - _shown} more' : ''}',
                      ),
                ],
              ),
            ],
            if (p.problems.isNotEmpty) ...[
              const SizedBox(height: 12),
              Panel(
                gap: 8,
                children: [
                  Text(
                    '${counted(p.problems.length, 'row', 'rows')} will be '
                    'left out',
                    style: context.title,
                  ),
                  for (final (row, why) in p.problems.take(_shown))
                    Text.rich(
                      TextSpan(
                        children: [
                          TextSpan(
                            text: 'Row $row  ',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          TextSpan(text: why, style: context.muted),
                        ],
                      ),
                    ),
                  if (p.problems.length > _shown)
                    Text(
                      'And ${p.problems.length - _shown} more',
                      style: context.muted,
                    ),
                ],
              ),
            ],
            if (p.locked.isNotEmpty) ...[
              const SizedBox(height: 8),
              Caution(
                '${archivedText(p.locked)}, so nothing can be added there.',
              ),
              TextButton(
                onPressed: () =>
                    once(() => store.useAgain(p.locked.map((a) => a.id))),
                child: Text(useAgainText(p.locked)),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton(
              onPressed: p.toAdd.isEmpty ? null : () => once(_add),
              child: Text(
                p.toAdd.isEmpty
                    ? 'Nothing new to add'
                    : 'Add ${counted(p.toAdd.length, 'record', 'records')}',
              ),
            ),
          ],
        ),
      ),
    );
  }
}
