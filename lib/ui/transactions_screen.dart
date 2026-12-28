import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/entry.dart';
import '../domain/entry_filter.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'entry_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class TransactionsScreen extends StatefulWidget {
  const TransactionsScreen({
    super.key,
    required this.period,
    required this.filter,
    required this.onPeriod,
    required this.onFilter,
  });

  final Period period;
  final EntryFilter filter;
  final ValueChanged<Period> onPeriod;
  final ValueChanged<EntryFilter> onFilter;

  @override
  State<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends State<TransactionsScreen> {
  late final _search = TextEditingController(text: widget.filter.text);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _openFilters() async {
    final picked = await showPanel<EntryFilter>(
      context,
      title: 'Filter',
      builder: (_) => _FilterSheet(widget.filter),
    );
    if (picked != null) widget.onFilter(picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final c = context.colors;
    final period = widget.period;
    final filter = widget.filter;
    final now = clock.now();
    final found = store.entries
        .where(
          (e) => period.contains(e.when) && filter.matches(e, store.searchText),
        )
        .toList();
    final totals = Totals.of(found);

    final days = <List<Entry>>[];
    for (final e in found) {
      if (days.isEmpty || !sameDay(days.last.first.when, e.when)) days.add([]);
      days.last.add(e);
    }

    final header = [
      Text('Transactions', style: context.heading),
      Segmented(
        options: const {
          PeriodMode.month: 'Month',
          PeriodMode.year: 'Year',
          PeriodMode.all: 'All time',
        },
        selected: period.mode,
        onPick: (mode) => widget.onPeriod(period.withMode(mode)),
      ),
      if (period.mode != PeriodMode.all)
        Row(
          children: [
            IconTap('left', 'Earlier', () => widget.onPeriod(period.step(-1))),
            Expanded(
              child: Text(
                period.label,
                textAlign: TextAlign.center,
                style: context.title.copyWith(fontSize: 18),
              ),
            ),
            IconTap('right', 'Later', () => widget.onPeriod(period.step(1))),
          ],
        ),
      Row(
        spacing: 8,
        children: [
          Expanded(
            child: TextField(
              controller: _search,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search notes and tags',
              ),
              onChanged: (text) => widget.onFilter(filter.withText(text)),
            ),
          ),
          Badge(
            isLabelVisible: filter.sheetCount > 0,
            label: Text('${filter.sheetCount}'),
            backgroundColor: c.link,
            textColor: c.card,
            child: IconTap('filter', 'Filter', _openFilters),
          ),
        ],
      ),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [
            for (final (type, label) in const [
              (null, 'All'),
              (EntryType.expense, 'Expenses'),
              (EntryType.income, 'Income'),
              (EntryType.transfer, 'Transfers'),
            ])
              PillChoice(
                label,
                filter.type == type,
                () => widget.onFilter(filter.withType(type)),
              ),
          ],
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 12,
          children: [
            Text(
              'Income ${formatMoney(totals.income, store.currency)}',
              style: TextStyle(color: c.income),
            ),
            Text(
              'Expenses ${formatMoney(totals.expense, store.currency)}',
              style: TextStyle(color: c.expense),
            ),
          ],
        ),
      ),
      if (found.isEmpty)
        store.entries.isEmpty
            ? const EmptyNote(
                'Nothing recorded yet',
                'Tap the plus button to add your first record.',
              )
            : const EmptyNote(
                'Nothing matches',
                'Try another period, or clear the search and filters.',
              ),
    ];

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
      itemCount: header.length + days.length,
      separatorBuilder: (_, _) => const SizedBox(height: 12),
      itemBuilder: (context, i) {
        if (i < header.length) return header[i];
        final day = days[i - header.length];
        final net = Totals.of(day).net;
        final date = day.first.when;
        return Panel(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
          gap: 0,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    sameDay(date, now) ? 'Today' : shortDate(date, now),
                    style: context.muted,
                  ),
                ),
                FitAmount(
                  Text(
                    '${net > 0 ? '+' : ''}'
                    '${formatNumber(net, store.currency)}',
                    style: context.muted,
                  ),
                ),
              ],
            ),
            for (final e in day)
              EntryTile(e, onTap: () => openEntryScreen(context, entry: e)),
          ],
        );
      },
    );
  }
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet(this.filter);

  final EntryFilter filter;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late String? _account = widget.filter.accountId;
  late String? _category = widget.filter.categoryId;
  late String? _tag = widget.filter.tagId;
  final _min = TextEditingController();
  final _max = TextEditingController();
  bool _filled = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_filled) return;
    _filled = true;
    final currency = context.store.currency;
    String text(int? amount) =>
        amount == null ? '' : editableNumber(amount, currency);
    _min.text = text(widget.filter.minAmount);
    _max.text = text(widget.filter.maxAmount);
  }

  @override
  void dispose() {
    _min.dispose();
    _max.dispose();
    super.dispose();
  }

  void _apply() {
    final currency = context.readStore.currency;
    var min = parseAmount(_min.text, currency);
    var max = parseAmount(_max.text, currency);
    if (min != null && max != null && min > max) (min, max) = (max, min);
    Navigator.pop(
      context,
      EntryFilter(
        text: widget.filter.text,
        type: widget.filter.type,
        accountId: _account,
        categoryId: _category,
        tagId: _tag,
        minAmount: min,
        maxAmount: max,
      ),
    );
  }

  Widget _choice(
    String label,
    String? value,
    Map<String, String> options,
    ValueChanged<String?> onPick,
  ) => DropdownButtonFormField<String?>(
    initialValue: options.containsKey(value) ? value : null,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      const DropdownMenuItem(child: Text('Any')),
      for (final o in options.entries)
        DropdownMenuItem(
          value: o.key,
          child: Text(o.value, overflow: TextOverflow.ellipsis),
        ),
    ],
    onChanged: onPick,
  );

  Widget _amount(String label, TextEditingController controller) => Expanded(
    child: TextField(
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          _choice('Account', _account, {
            for (final a in store.accounts) a.id: a.name,
          }, (v) => _account = v),
          _choice('Category', _category, {
            for (final c in store.categories)
              c.id: c.type == EntryType.income ? '${c.name} (income)' : c.name,
          }, (v) => _category = v),
          if (store.tags.isNotEmpty)
            _choice('Tag', _tag, {
              for (final t in store.tags) t.id: '#${t.name}',
            }, (v) => _tag = v),
          Row(
            spacing: 12,
            children: [
              _amount('Lowest amount', _min),
              _amount('Highest amount', _max),
            ],
          ),
          Row(
            spacing: 8,
            children: [
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(
                    context,
                    EntryFilter(
                      text: widget.filter.text,
                      type: widget.filter.type,
                    ),
                  ),
                  child: const Text('Clear'),
                ),
              ),
              Expanded(
                child: FilledButton(
                  onPressed: _apply,
                  child: const Text('Show results'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
