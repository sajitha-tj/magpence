import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/currencies.dart';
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

/// What a new recurring record starts with, when it is a transfer.
typedef TransferStart = ({String to, DateTime start, DateTime? end});

/// Opens the screen that adds a recurring record, or edits [old].
Future<void> openRecurring(
  BuildContext context, {
  Recurring? old,
  TransferStart? transfer,
}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  return Navigator.push(
    context,
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => _RecurringForm(old, transfer),
    ),
  );
}

/// The icon of its category, or of a transfer.
class RecurringBadge extends StatelessWidget {
  const RecurringBadge(this.recurring, {super.key});

  final Recurring recurring;

  @override
  Widget build(BuildContext context) => CategoryBadge(
    recurring.type == EntryType.transfer ? null : recurring.categoryId,
  );
}

/// Its amount with a sign, in the currency that it is in.
String recurringAmount(BuildContext context, Recurring r) => signedAmount(
  context,
  r.type,
  r.amount,
  context.store.currencyOf(r.toAccountId ?? r.accountId),
);

/// The bills, income and transfers that repeat.
class RecurringScreen extends StatelessWidget {
  const RecurringScreen({super.key});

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
              onPressed: () => openRecurring(context),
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
      onTap: () => openRecurring(context, old: r),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          spacing: 12,
          children: [
            Opacity(opacity: stopped ? 0.5 : 1, child: RecurringBadge(r)),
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
                    '${describeRepeat(r.repeat, r.every, r.start)}'
                    '${r.type == EntryType.transfer ? ', ${store.account(r.accountId)?.name} to ${store.account(r.toAccountId)?.name}' : ''}',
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
                    recurringAmount(context, r),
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
  const _RecurringForm(this.old, this.transfer);

  final Recurring? old;
  final TransferStart? transfer;

  @override
  State<_RecurringForm> createState() => _RecurringFormState();
}

class _RecurringFormState extends State<_RecurringForm>
    with OneAtATime<_RecurringForm> {
  late final AppStore _store = context.readStore;
  late final Recurring? _old = widget.old;
  late final String _id = _old?.id ?? newId();
  late EntryType _type =
      _old?.type ??
      (widget.transfer == null ? EntryType.expense : EntryType.transfer);
  late final String _oldText = _old == null
      ? ''
      : editableNumber(_old.amount, _currency);
  late final _amount = TextEditingController(text: _oldText);
  late final _note = TextEditingController(text: _old?.note);
  final _scroll = ScrollController();

  bool get _isTransfer => _type == EntryType.transfer;
  bool get _wasTransfer => _old?.type == EntryType.transfer;

  /// The account of an expense or of income, and the two of a transfer.
  late String _account = _old == null || _wasTransfer
      ? _store.defaultAccount.id
      : _old.accountId;
  late String? _to = _old?.toAccountId ?? widget.transfer?.to;
  late String _from = _wasTransfer
      ? _old!.accountId
      : _account == _to
      ? _otherThan(_to) ?? _account
      : _account;

  String? _otherThan(String? id) =>
      _store.ordinaryAccounts.where((a) => a.id != id).firstOrNull?.id ??
      _store.activeAccounts.where((a) => a.id != id).firstOrNull?.id;

  late final _categories = {
    for (final type in [EntryType.expense, EntryType.income])
      type: _old?.type == type
          ? _old!.categoryId
          : _store.activeCategories(type).first.id,
  };

  /// The ones for each way that a transfer can count.
  late final _moved = {
    for (final type in [EntryType.expense, EntryType.income])
      type: _wasTransfer && _store.category(_old!.categoryId)?.type == type
          ? _old.categoryId
          : _store.movedCategory(type),
  };

  /// What a transfer counts as, or null for neither.
  EntryType? get _counts =>
      _isTransfer && _to != null ? _store.countsAs(_from, _to) : null;
  bool get _isTwo =>
      _isTransfer &&
      _to != null &&
      _store.currencyOf(_from).code != _currency.code;

  /// The one that the amount is in, which is what arrives.
  Currency get _currency => _store.currencyOf(_isTransfer ? _to : _account);

  /// Whether each record waits: what the person picked, or else what is usual.
  bool get _asks => _pickedAsks ?? _isTwo;
  late List<String> _tags = _old?.tagIds ?? const [];
  late DateTime _start =
      _old?.start ?? widget.transfer?.start ?? _dayOf(clock.now());
  late Repeat _repeat = _old?.repeat ?? Repeat.month;
  late int _every = _old?.every ?? 1;
  late DateTime? _end = _old?.end ?? widget.transfer?.end;
  late bool? _pickedAsks = _old?.asks;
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
    final amount = parseAmount(_amount.text, _currency);
    return amount == null || amount <= 0 ? null : amount;
  }

  Recurring _read(int amount) => Recurring(
    id: _id,
    type: _type,
    amount: amount,
    accountId: _isTransfer ? _from : _account,
    toAccountId: _isTransfer ? _to : null,
    categoryId: _isTransfer
        ? _moved[_counts ?? EntryType.expense]!
        : _categories[_type]!,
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
    if (_isTransfer && _to == null) {
      return say(
        ScaffoldMessenger.of(context),
        'A transfer needs a second account. Add one in Accounts.',
        above: 58,
      );
    }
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

  void _pickType(EntryType type) => setState(() {
    _type = type;
    if (_isTransfer) _to ??= _otherThan(_from);
  });

  Future<void> _pickSide({required bool to}) async {
    final picked = await pickAccount(
      context,
      to ? _to : _from,
      title: to ? 'To account' : 'From account',
      separateToo: true,
    );
    if (picked == null) return;
    setState(() {
      // Picking the other account swaps the two.
      if (to) {
        if (picked == _from) _from = _to ?? _from;
        _to = picked;
      } else {
        if (picked == _to) _to = _from;
        _from = picked;
      }
    });
  }

  Future<void> _pickCategory(
    EntryType type,
    Map<EntryType, String> choices,
  ) async {
    final picked = await pickCategory(context, type, choices[type]);
    if (picked != null) setState(() => choices[type] = picked);
  }

  /// How the other side of a transfer between two currencies comes about.
  String get _rateText {
    final from = _store.account(_from)?.name;
    return _store.converted(unitScale, _currency, _store.currencyOf(_from)) ==
            null
        ? 'There is no rate for this yet, so each one waits until you fill in '
              'what left $from.'
        : 'What leaves $from is worked out on each date, with your rate then.';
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
    if (_store.stoppedBy(r) case final a?) {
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
    final tagsBox = FieldBox(
      label: 'Tags',
      text: tags.isEmpty ? 'None' : tags.map((t) => '#$t').join(' '),
      onTap: () =>
          pickTags(context, _tags, onChanged: (t) => setState(() => _tags = t)),
    );
    Widget categoryBox(
      String label,
      EntryType type,
      Map<EntryType, String> choices,
    ) => FieldBox(
      label: label,
      text: store.category(choices[type])?.name ?? '',
      leading: CategoryBadge(choices[type]),
      onTap: () => _pickCategory(type, choices),
    );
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
                          EntryType.transfer: 'Transfer',
                        },
                        selected: _type,
                        onPick: _pickType,
                      ),
                      if (_isTransfer)
                        SideBySide(
                          FieldBox(
                            label: 'From',
                            text: store.account(_from)?.name ?? '',
                            onTap: () => _pickSide(to: false),
                          ),
                          FieldBox(
                            label: 'To',
                            text:
                                store.account(_to)?.name ?? 'Choose an account',
                            onTap: () => _pickSide(to: true),
                          ),
                        ),
                      const SizedBox.shrink(),
                      TextField(
                        controller: _amount,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        style: context.amount.copyWith(fontSize: 26),
                        decoration: InputDecoration(
                          labelText:
                              '${_isTwo ? 'Arrives' : 'Amount'} '
                              '(${_currency.symbol})',
                          errorText: _error,
                        ),
                        onChanged: (_) => setState(() => _error = null),
                      ),
                      if (_isTwo)
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Text(_rateText, style: context.muted),
                        ),
                      TextField(
                        controller: _note,
                        maxLength: 200,
                        textCapitalization: TextCapitalization.sentences,
                        decoration: InputDecoration(
                          hintText: _isTransfer
                              ? 'Name, like Savings'
                              : 'Name, like Rent',
                          counterText: '',
                        ),
                      ),
                      if (_isTransfer) ...[
                        if (_counts case final counts?)
                          categoryBox(
                            counts == EntryType.income
                                ? 'Counts as income in'
                                : 'Counts as spending in',
                            counts,
                            _moved,
                          ),
                        tagsBox,
                      ] else ...[
                        categoryBox('Category', _type, _categories),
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
                            Expanded(child: tagsBox),
                          ],
                        ),
                      ],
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
                        onChanged: (on) => setState(() => _pickedAsks = on),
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
