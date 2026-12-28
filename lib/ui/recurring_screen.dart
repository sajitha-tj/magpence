import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import '../domain/recurring.dart';
import 'pickers.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

DateTime _dayOf(DateTime d) => DateTime(d.year, d.month, d.day);

/// The bills and income that repeat.
class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

  void _edit(BuildContext context, Recurring? r) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        fullscreenDialog: true,
        builder: (_) => _RecurringForm(r),
      ),
    );
  }

  Future<void> _remove(BuildContext context, Recurring r) async {
    final store = context.readStore;
    final messenger = ScaffoldMessenger.of(context);
    await store.removeRecurring(r.id);
    say(
      messenger,
      'Removed. Records it added stay.',
      onUndo: () => store.saveRecurring(r),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Recurring')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            if (store.recurring.isEmpty)
              const EmptyNote(
                'Nothing repeats yet',
                'Add rent, bills or a salary once, and Magpence records them '
                    'on their dates.',
              )
            else
              Text(
                'These add themselves on their dates. Tap one to change it. '
                'Records it added before stay as they are.',
                style: context.muted,
              ),
            for (final r in store.recurring) ...[
              const SizedBox(height: 12),
              _card(context, r),
            ],
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => _edit(context, null),
              child: const Text('Add a recurring transaction'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildContext context, Recurring r) {
    final store = context.store;
    final now = clock.now();
    final next = r.nextAfter(_dayOf(now));
    return Panel(
      gap: 4,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      children: [
        LinkRow(
          leading: CategoryBadge(r.categoryId),
          title: store.nameOf(r),
          subtitle: [
            describeRepeat(r.repeat, r.every, r.start),
            if (r.paused)
              'Paused'
            else if (next == null)
              'Ended'
            else
              'Next on ${shortDate(next, now)}',
          ].join('\n'),
          trailing: Text(
            signedAmount(context, r.type, r.amount),
            style: context.amount.copyWith(color: colorOfType(context, r.type)),
          ),
          onTap: () => _edit(context, r),
        ),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: 8,
          children: [
            TextButton(
              onPressed: () => store.setRecurringPaused(r.id, !r.paused),
              child: Text(r.paused ? 'Resume' : 'Pause'),
            ),
            TextButton(
              onPressed: () => _remove(context, r),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.expense,
              ),
              child: const Text('Remove'),
            ),
          ],
        ),
      ],
    );
  }
}

class _RecurringForm extends StatefulWidget {
  const _RecurringForm(this.old);

  final Recurring? old;

  @override
  State<_RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends State<_RecurringForm>
    with OneAtATime<_RecurringForm> {
  late final AppStore _store = context.readStore;
  late final Recurring? _old = widget.old;
  late final String _id = _old?.id ?? newId();
  late EntryType _type = _old?.type ?? EntryType.expense;
  late final String _oldText = _old == null
      ? ''
      : editableNumber(_old.amount, _store.currency);
  late final _amount = TextEditingController(text: _oldText);
  late final _note = TextEditingController(text: _old?.note);
  final _scroll = ScrollController();
  late String _account = _old?.accountId ?? _store.defaultAccount.id;
  late final _categories = {
    for (final type in [EntryType.expense, EntryType.income])
      type: _old?.type == type
          ? _old!.categoryId
          : _store.activeCategories(type).first.id,
  };
  late List<String> _tags = _old?.tagIds ?? const [];
  late DateTime _start = _old?.start ?? _dayOf(clock.now());
  late Repeat _repeat = _old?.repeat ?? Repeat.month;
  late int _every = _old?.every ?? 1;
  late DateTime? _end = _old?.end;
  late bool _asks = _old?.asks ?? false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// The amount that is typed, or null when it is not one. One that was not
  /// touched stays exactly as it is.
  int? get _typed {
    if (_old != null && _amount.text == _oldText) return _old.amount;
    final amount = parseAmount(_amount.text, _store.currency);
    return amount == null || amount <= 0 ? null : amount;
  }

  Recurring _read(int amount) => Recurring(
    id: _id,
    type: _type,
    amount: amount,
    accountId: _account,
    categoryId: _categories[_type]!,
    note: _note.text.trim(),
    tagIds: _tags,
    start: _start,
    repeat: _repeat,
    every: _every,
    end: _end,
    asks: _asks,
    paused: _old?.paused ?? false,
    addedUntil: _old?.addedUntil,
  );

  Future<void> _save() async {
    final amount = _typed;
    if (amount == null) {
      // The field that says so may be out of sight.
      _scroll.jumpTo(0);
      return setState(() => _error = 'Enter an amount above zero');
    }
    final navigator = Navigator.of(context);
    await _store.saveRecurring(_read(amount));
    navigator.pop();
  }

  Future<void> _pickStart() async {
    final now = _dayOf(clock.now());
    final yearAgo = DateTime(now.year - 1, now.month, now.day);
    final d = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: _start.isBefore(yearAgo) ? _start : yearAgo,
      lastDate: DateTime(2100, 12, 31),
    );
    if (d == null) return;
    setState(() {
      _start = d;
      if (_end?.isBefore(d) ?? false) _end = null;
    });
  }

  Future<void> _pickEnd() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _end ?? _start,
      firstDate: _start,
      lastDate: DateTime(2100, 12, 31),
    );
    if (d != null) setState(() => _end = d);
  }

  /// When it repeats, and what saving it does.
  String get _summary {
    final now = clock.now();
    final today = _dayOf(now);
    final r = _read(1);
    final often = describeRepeat(_repeat, _every, _start);
    final next = r.nextAfter(today);
    final then = next == null
        ? 'It does not come again after that.'
        : 'Next on ${shortDate(next, now)}.';
    if (_old != null) return '$often. $then\nChanges count from now on.';
    final past = r.dates(until: today).length;
    return switch (past) {
      0 => '$often. $then',
      1 => '$often. Adds 1 record now. $then',
      _ => '$often. Adds $past records now, for the dates so far. $then',
    };
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final now = clock.now();
    final tags = [for (final id in _tags) ?store.tag(id)?.name];
    final category = store.category(_categories[_type]);
    return Scaffold(
      appBar: AppBar(
        leading: IconTap('close', 'Close', () => Navigator.maybePop(context)),
        titleSpacing: 0,
        title: Text(
          _old == null ? 'Add recurring' : 'Edit recurring',
          style: context.title.copyWith(fontSize: 18),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: ListView(
                controller: _scroll,
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 10,
                    children: [
                      Segmented(
                        options: const {
                          EntryType.expense: 'Expense',
                          EntryType.income: 'Income',
                        },
                        selected: _type,
                        onPick: (type) => setState(() => _type = type),
                      ),
                      const SizedBox.shrink(),
                      TextField(
                        controller: _amount,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: context.amount.copyWith(fontSize: 26),
                        decoration: InputDecoration(
                          labelText: 'Amount (${store.currency.symbol})',
                          errorText: _error,
                        ),
                        onChanged: (_) => setState(() => _error = null),
                      ),
                      TextField(
                        controller: _note,
                        maxLength: 200,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: const InputDecoration(
                          hintText: 'Name, like Rent',
                          counterText: '',
                        ),
                      ),
                      FieldBox(
                        label: 'Category',
                        text: category?.name ?? '',
                        leading: CategoryBadge(category?.id),
                        onTap: () async {
                          final picked = await pickCategory(
                            context,
                            _type,
                            _categories[_type],
                          );
                          if (picked != null) {
                            setState(() => _categories[_type] = picked);
                          }
                        },
                      ),
                      Row(
                        spacing: 8,
                        children: [
                          Expanded(
                            child: FieldBox(
                              label: 'Account',
                              text: store.account(_account)?.name ?? '',
                              onTap: () async {
                                final picked = await pickAccount(
                                  context,
                                  _account,
                                );
                                if (picked != null) {
                                  setState(() => _account = picked);
                                }
                              },
                            ),
                          ),
                          Expanded(
                            child: FieldBox(
                              label: 'Tags',
                              text: tags.isEmpty
                                  ? 'None'
                                  : tags.map((t) => '#$t').join(' '),
                              onTap: () => pickTags(
                                context,
                                _tags,
                                onChanged: (t) => setState(() => _tags = t),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Panel(
                    children: [
                      Text('Repeats', style: context.title),
                      Segmented(
                        options: const {
                          Repeat.day: 'Day',
                          Repeat.week: 'Week',
                          Repeat.month: 'Month',
                          Repeat.year: 'Year',
                        },
                        selected: _repeat,
                        onPick: (repeat) => setState(() => _repeat = repeat),
                      ),
                      Row(
                        children: [
                          IconTap(
                            'minus',
                            'Fewer',
                            _every == 1 ? null : () => setState(() => _every--),
                            color: _every == 1 ? context.colors.line : null,
                          ),
                          Expanded(
                            child: Text(
                              _every == 1
                                  ? 'Every ${_repeat.name}'
                                  : 'Every $_every ${_repeat.name}s',
                              textAlign: TextAlign.center,
                              style: context.title,
                            ),
                          ),
                          IconTap(
                            'plus',
                            'More',
                            _every == 99
                                ? null
                                : () => setState(() => _every++),
                          ),
                        ],
                      ),
                      FieldBox(
                        label: 'First date',
                        text: sameDay(_start, now)
                            ? 'Today'
                            : shortDate(_start, now),
                        onTap: _pickStart,
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: FieldBox(
                              label: 'Ends',
                              text: _end == null
                                  ? 'Never'
                                  : shortDate(_end!, now),
                              onTap: _pickEnd,
                            ),
                          ),
                          if (_end != null)
                            IconTap(
                              'close',
                              'No end date',
                              () => setState(() => _end = null),
                            ),
                        ],
                      ),
                      Text(_summary, style: context.muted),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Panel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Ask me first',
                          style: TextStyle(fontSize: 15),
                        ),
                        subtitle: Text(
                          'Each record waits on Home until you approve it',
                          style: context.muted,
                        ),
                        value: _asks,
                        onChanged: (on) => setState(() => _asks = on),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                onPressed: () => once(_save),
                child: Text(_old == null ? 'Save' : 'Save changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
