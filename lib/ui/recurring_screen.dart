import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import '../domain/recurring.dart';
import '../domain/reminders.dart';
import 'pickers.dart';
import 'reminders_screen.dart';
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
                icon: 'repeat',
              )
            else
              Text(
                'These add themselves on their dates. Tap one to change, pause or '
                'remove it.',
                style: context.muted,
              ),
            if (store.recurring.isNotEmpty) ...[
              const SizedBox(height: 12),
              Panel(
                gap: 0,
                padding: const EdgeInsets.symmetric(vertical: 4),
                children: [
                  for (final (i, r) in store.recurring.indexed) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        indent: 64,
                        endIndent: 16,
                        color: context.colors.line,
                      ),
                    _row(context, r),
                  ],
                ],
              ),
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

  Widget _row(BuildContext context, Recurring r) {
    final store = context.store;
    final now = clock.now();
    final stopped = store.hasStopped(r);
    final next = r.nextAfter(_dayOf(now));
    return InkWell(
      onTap: () => _edit(context, r),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Opacity(
              opacity: stopped ? 0.5 : 1,
              child: CategoryBadge(r.categoryId),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    store.nameOf(r),
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    describeRepeat(r.repeat, r.every, r.start),
                    style: context.muted,
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 2,
              children: [
                FitAmount(
                  Text(
                    signedAmount(context, r.type, r.amount),
                    style: context.amount.copyWith(
                      color: stopped
                          ? context.colors.mute
                          : colorOfType(context, r.type),
                    ),
                  ),
                ),
                FitAmount(
                  Text(
                    stopped
                        ? (r.paused ? 'Paused' : 'Stopped')
                        : next == null
                        ? 'Ended'
                        : shortDate(next, now),
                    style: context.muted,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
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
  late bool _paused = _old?.paused ?? false;
  late bool _remind = _old?.remind ?? true;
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
    paused: _paused,
    remind: _remind,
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

  Future<void> _remove() async {
    final old = _old!;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final yes = await confirm(
      context,
      title: 'Remove ${_store.nameOf(old)}?',
      text: 'It stops repeating. The records it added stay.',
      action: 'Remove',
    );
    if (!yes) return;
    await _store.removeRecurring(old.id);
    navigator.pop();
    say(messenger, 'Removed', onUndo: () => _store.saveRecurring(old));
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
    if (_store.account(_account) case final a? when a.archived) {
      return '$often. Stopped, as ${a.name} is archived. Pick another account '
          'to start it again.';
    }
    if (_paused) return '$often. Paused for now.';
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
        actions: [
          if (_old != null)
            IconTap(
              'trash',
              'Remove recurring',
              () => once(_remove),
              color: context.colors.expense,
            ),
          const SizedBox(width: 4),
        ],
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
                      if (_type == EntryType.expense &&
                          Theme.of(context).platform == TargetPlatform.android)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Remind me',
                            style: TextStyle(fontSize: 15),
                          ),
                          subtitle: Text(
                            store.remindsOf(Reminder.bills)
                                ? '${describeBefore(store.remindBefore)}, at '
                                      '${timeText(context, store.reminderTime(Reminder.bills))}'
                                : 'Upcoming bills is off in Reminders',
                            style: context.muted,
                          ),
                          value: _remind,
                          onChanged: (on) => setState(() => _remind = on),
                        ),
                      if (_old != null)
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text(
                            'Paused',
                            style: TextStyle(fontSize: 15),
                          ),
                          subtitle: Text(
                            'Adds nothing until you turn this off',
                            style: context.muted,
                          ),
                          value: _paused,
                          onChanged: (on) => setState(() => _paused = on),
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
