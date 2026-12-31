import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/phone_widgets.dart';
import '../data/store.dart';
import '../domain/calculator.dart';
import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'budget_status.dart';
import 'move_screen.dart';
import 'pickers.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Opens the screen that adds a record, or edits [entry] when it is given.
///
/// [account] is a separate account that a new record is for, and [category] the
/// category that is picked at first. A new one is an expense, unless [type] says
/// otherwise.
Future<void> openEntryScreen(
  BuildContext context, {
  Entry? entry,
  String? account,
  String? category,
  EntryType type = EntryType.expense,
}) {
  final edited = entry?.original ?? entry;
  final store = context.readStore;
  if (edited != null &&
      edited.type == EntryType.transfer &&
      (edited.toAmount != null ||
          store.needsAmounts(edited) ||
          store.isSeparate(edited.accountId) ||
          store.isSeparate(edited.toAccountId))) {
    return openMoveScreen(context, entry: edited);
  }
  // A message from the last save would cover the Save button.
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  return Navigator.push(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => EntryScreen(
        entry: edited,
        account: account,
        category: category,
        type: type,
      ),
    ),
  );
}

/// Moves [entry] to the trash after asking, and closes the screen or panel
/// that [context] is on.
Future<void> deleteEntry(BuildContext context, Entry entry) async {
  final store = context.readStore;
  final messenger = ScaffoldMessenger.of(context);
  final navigator = Navigator.of(context);
  // A skipped record never counted, so there is nothing to lose.
  if (!entry.pending &&
      !await confirm(
        context,
        title: 'Delete this transaction?',
        text: 'You can bring it back from the trash for 30 days.',
        action: 'Delete',
      )) {
    return;
  }
  await store.moveToTrash(entry.id);
  navigator.pop();
  say(
    messenger,
    entry.pending ? 'Skipped' : 'Moved to trash',
    onUndo: () => store.restore(entry.id),
  );
}

/// The screen for a new record that is open, if there is one.
_EntryScreenState? _front;

/// Whether [route] is a new record in which nothing was typed yet.
bool isEmptyEntry(Route<dynamic> route) {
  final open = _front;
  return open != null && !open._isTyped && ModalRoute.of(open.context) == route;
}

/// Goes on with the new record that is on the screen, so that a tap on a widget
/// never throws away what was typed. False when there is none. An empty one
/// goes away, as its time can be from hours ago.
bool continueEntry({String? category, EntryType? type}) {
  final open = _front;
  if (open == null) return false;
  final route = ModalRoute.of(open.context);
  if (route == null || !route.isCurrent) return false;
  if (!open._isTyped) {
    Navigator.of(open.context).removeRoute(route);
    return false;
  }
  if (category != null) open._useCategory(category);
  if (type == EntryType.income) open._pickType(EntryType.income);
  return true;
}

/// Whether a new record is on the screen in which nothing was typed yet.
bool get isEmptyEntryOpen {
  final open = _front;
  return open != null &&
      !open._isTyped &&
      (ModalRoute.of(open.context)?.isCurrent ?? false);
}

/// How far up a message has to be to leave the Save button of a new record free.
/// Nothing when there is none.
double get roomForSave {
  final open = _front;
  final isCurrent = open != null && ModalRoute.isCurrentOf(open.context)!;
  return isCurrent ? open._aboveSave : 0;
}

/// Closes a new record in which nothing was typed. False when there is one that
/// has to stay.
bool closeEmptyEntry() {
  if (_front == null) return true;
  if (!isEmptyEntryOpen) return false;
  final context = _front!.context;
  Navigator.of(context).removeRoute(ModalRoute.of(context)!);
  return true;
}

/// The category that a tap on a Quick add widget was for, if it is still there.
String? categoryOfTap(AppStore store, WidgetTap tap) => store
    .activeCategories(EntryType.expense)
    .where((c) => c.id == tap.category)
    .firstOrNull
    ?.id;

class EntryScreen extends StatefulWidget {
  const EntryScreen({
    super.key,
    this.entry,
    this.account,
    this.category,
    this.type = EntryType.expense,
  });

  final Entry? entry;
  final String? account, category;

  /// What a new record is at first.
  final EntryType type;

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen>
    with OneAtATime<EntryScreen> {
  late final AppStore _store = context.readStore;
  late EntryType _type;
  late Calculator _sum;

  /// The amount as it was typed when the screen opened.
  late final String _oldSum;
  late String _account;
  String? _toAccount;
  late DateTime _when;
  late List<String> _tags;
  final _note = TextEditingController();

  /// The category last picked for expenses and for income, so switching the
  /// type back and forth does not lose the choice.
  final _categories = <EntryType, String?>{};

  Entry? get _old => widget.entry;

  bool get _isTyped =>
      _sum.expression.isNotEmpty ||
      _note.text.trim().isNotEmpty ||
      _tags.isNotEmpty;

  /// The currency of the account, which another choice of account never
  /// changes.
  Currency get _currency => _store.currencyOf(_account);

  /// Whether this is about an account that is kept separate. Such a record
  /// stays in it, and money leaves it on a screen of its own.
  late final bool _separate = _store.isSeparate(_account);

  @override
  void initState() {
    super.initState();
    final e = _old;
    for (final type in [EntryType.expense, EntryType.income]) {
      _categories[type] = _store.activeCategories(type).firstOrNull?.id;
    }
    if (e == null) {
      _front = this;
      _type = widget.type;
      if (widget.category case final id?) _categories[_type] = id;
      _sum = const Calculator();
      _account = widget.account ?? _store.defaultAccount.id;
      final now = clock.now();
      _when = DateTime(now.year, now.month, now.day, now.hour, now.minute);
      _tags = [];
    } else {
      _type = e.type;
      _account = e.accountId;
      _sum = Calculator(editableNumber(e.amount, _currency));
      _toAccount = e.toAccountId;
      if (e.categoryId != null) _categories[e.type] = e.categoryId;
      _when = e.when;
      _tags = [...e.tagIds];
      _note.text = e.note;
    }
    _oldSum = _sum.expression;
  }

  @override
  void dispose() {
    if (_front == this) _front = null;
    _note.dispose();
    super.dispose();
  }

  void _press(String key) {
    HapticFeedback.selectionClick();
    setState(() => _sum = _sum.press(key, decimals: _currency.decimals));
  }

  void _pickType(EntryType type) => setState(() {
    _type = type;
    if (type == EntryType.transfer && _toAccount == null) {
      _toAccount = _store.ordinaryAccounts
          .where((a) => a.id != _account)
          .firstOrNull
          ?.id;
    }
  });

  void _useCategory(String id) => setState(() {
    _type = EntryType.expense;
    _categories[_type] = id;
  });

  /// Keeps a message clear of the Save button.
  double get _aboveSave => _grow(44, 80) + 16;

  /// A size between [from] on a short phone and [to] on a tall one.
  double _grow(double from, double to) {
    final screen = MediaQuery.of(context);
    final room =
        screen.size.height - screen.viewPadding.vertical - kToolbarHeight;
    return from + (to - from) * ((room - 710) / 240).clamp(0, 1);
  }

  /// Shows what is missing.
  void _say(String text) =>
      say(ScaffoldMessenger.of(context), text, above: _aboveSave);

  Future<void> _save() async {
    final old = _old;
    final value = _sum.value;
    if (value == null) return _say('That divides by zero');
    // An amount that was not touched stays exactly as it is, even when the
    // currency has too few decimals to show all of it.
    final amount = old != null && _sum.expression == _oldSum
        ? old.amount
        : value.abs() > maxAmount / unitScale
        ? maxAmount + 1
        : amountFrom(value, _currency);
    if (amount <= 0) return _say('Enter an amount above zero');
    if (amount > maxAmount) return _say('That amount is too large');
    final transfer = _type == EntryType.transfer;
    if (transfer && _toAccount == null) {
      return _say('A transfer needs a second account. Add one in Accounts.');
    }
    if (transfer && _toAccount == _account) {
      return _say('Choose two different accounts');
    }
    final category = transfer ? null : _categories[_type];
    if (!transfer && category == null) return _say('Choose a category');

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final apart = context.addsApart;
    final entry = Entry(
      id: old?.id ?? newId(),
      type: _type,
      amount: amount,
      accountId: _account,
      toAccountId: transfer ? _toAccount : null,
      categoryId: category,
      when: _when,
      note: _note.text.trim(),
      tagIds: _tags,
      source: old?.source ?? 'manual',
    );
    final before = _store.budgetStatus(entry.when);
    try {
      await _store.saveEntry(entry);
    } catch (_) {
      say(
        messenger,
        'It could not be saved. Please try again.',
        above: _aboveSave,
      );
      return;
    }
    apart?.onSaved();
    navigator.pop();
    if (apart != null) return;
    if (old == null) {
      say(
        messenger,
        'Saved ${formatMoney(amount, _currency)}'
        '${budgetAlert(_store, entry.when, before)}',
        onUndo: () => _store.deleteForever(entry.id),
      );
    } else {
      say(
        messenger,
        '${old.pending ? 'Approved' : 'Changes saved'}'
        '${budgetAlert(_store, entry.when, before)}',
        onUndo: () => _store.saveEntry(old),
      );
    }
  }

  Future<void> _pickDate() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _when,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100, 12, 31),
    );
    if (d == null) return;
    setState(
      () => _when = DateTime(d.year, d.month, d.day, _when.hour, _when.minute),
    );
  }

  Future<void> _pickTime() async {
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when),
    );
    if (t == null) return;
    setState(
      () => _when = DateTime(
        _when.year,
        _when.month,
        _when.day,
        t.hour,
        t.minute,
      ),
    );
  }

  Future<void> _pickCategory() async {
    final picked = await pickCategory(context, _type, _categories[_type]);
    if (picked != null) setState(() => _categories[_type] = picked);
  }

  Future<void> _pickAccount({required bool to}) async {
    final picked = await pickAccount(
      context,
      to ? _toAccount : _account,
      title: to ? 'To account' : 'Choose an account',
      separateToo: _type == EntryType.transfer,
    );
    if (picked == null || !mounted) return;
    if (_store.isSeparate(picked)) {
      // Money can arrive in another currency there, and counts.
      final value = _sum.value;
      final amount =
          value == null || value <= 0 || value > maxAmount / unitScale
          ? null
          : amountFrom(value, _currency);
      return openMoveScreen(
        context,
        from: to ? _account : picked,
        start: (
          old: _old,
          amount: amount,
          to: to ? picked : _toAccount,
          when: _when,
          note: _note.text,
          tags: _tags,
        ),
        replace: true,
      );
    }
    setState(() {
      if (to) {
        // Picking the account it comes from swaps the two.
        if (picked == _account) _account = _toAccount ?? _account;
        _toAccount = picked;
      } else {
        if (picked == _toAccount) _toAccount = _account;
        _account = picked;
      }
    });
  }

  Future<void> _pickTags() => pickTags(
    context,
    _tags,
    onChanged: (tags) => setState(() => _tags = tags),
  );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final transfer = _type == EntryType.transfer;
    final category = store.category(_categories[_type]);
    final value = _sum.value;
    // A plain number shows each key as it is typed. A sum shows its result, up
    // to the largest amount there can be.
    final shown = value == null
        ? 'Cannot divide by zero'
        : !_sum.isSum
        ? formatTyped(_sum.expression, _currency)
        : formatMoney(
            amountFrom(value.clamp(-1e12, 1e12).toDouble(), _currency),
            _currency,
          );
    final tags = [for (final id in _tags) ?store.tag(id)?.name];

    // A tall phone gets taller fields and keys instead of an empty gap.
    final keyHeight = _grow(44, 80);
    final fieldHeight = _grow(54, 66);

    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 9,
      children: [
        Segmented(
          options: {
            EntryType.expense: 'Expense',
            EntryType.income: 'Income',
            if (!_separate) EntryType.transfer: 'Transfer',
          },
          selected: _type,
          onPick: _pickType,
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: FieldBox(
                height: fieldHeight,
                label: 'Date',
                text: sameDay(_when, clock.now())
                    ? 'Today'
                    : shortDate(_when, clock.now()),
                onTap: _pickDate,
              ),
            ),
            Expanded(
              child: FieldBox(
                height: fieldHeight,
                label: 'Time',
                text: TimeOfDay.fromDateTime(_when).format(context),
                onTap: _pickTime,
              ),
            ),
          ],
        ),
        const Spacer(),
        Semantics(
          liveRegion: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              SizedBox(
                height: 22,
                child: Text(
                  _sum.isSum ? _sum.expression.replaceAll('-', '−') : '',
                  maxLines: 1,
                  style: context.muted.copyWith(fontSize: 15),
                ),
              ),
              SizedBox(
                height: _grow(62, 84),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    shown,
                    style: context.amount.copyWith(
                      fontSize: value == null ? 28 : _grow(54, 74),
                      letterSpacing: -1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        if (transfer)
          FieldBox(
            height: fieldHeight,
            label: 'To account (not counted as spending)',
            text: store.account(_toAccount)?.name ?? 'Choose an account',
            onTap: () => _pickAccount(to: true),
          )
        else
          FieldBox(
            height: fieldHeight,
            label: 'Category',
            text: category?.name ?? 'Choose a category',
            leading: category == null ? null : CategoryBadge(category.id),
            onTap: _pickCategory,
          ),
        Row(
          spacing: 8,
          children: [
            if (!_separate)
              Expanded(
                child: FieldBox(
                  height: fieldHeight,
                  label: transfer ? 'From account' : 'Account',
                  text: store.account(_account)?.name ?? '',
                  onTap: () => _pickAccount(to: false),
                ),
              ),
            Expanded(
              child: FieldBox(
                height: fieldHeight,
                label: 'Tags',
                text: tags.isEmpty ? 'None' : tags.map((t) => '#$t').join(' '),
                onTap: _pickTags,
              ),
            ),
          ],
        ),
        TextField(
          controller: _note,
          maxLength: 200,
          textCapitalization: TextCapitalization.sentences,
          textInputAction: TextInputAction.done,
          decoration: InputDecoration(
            hintText: 'Note',
            counterText: '',
            constraints: BoxConstraints(minHeight: fieldHeight),
          ),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconTap('close', 'Close', () => Navigator.maybePop(context)),
        titleSpacing: 0,
        title: Text(
          _old == null
              ? _separate
                    ? 'Add to ${store.account(_account)?.name}'
                    : 'Add transaction'
              : _old!.pending
              ? 'Check transaction'
              : 'Edit transaction',
          style: context.title.copyWith(fontSize: 18),
        ),
        actions: [
          if (_old != null)
            IconTap(
              'trash',
              _old!.pending ? 'Skip transaction' : 'Delete transaction',
              () => once(() => deleteEntry(context, _old!)),
              color: context.colors.expense,
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 9,
            children: [
              Expanded(
                child: CustomScrollView(
                  slivers: [
                    SliverFillRemaining(hasScrollBody: false, child: fields),
                  ],
                ),
              ),
              // The phone's keyboard takes this space while a note is typed.
              if (!typing) _Keypad(keyHeight: keyHeight, onPress: _press),
              FilledButton(
                style: FilledButton.styleFrom(
                  minimumSize: Size.fromHeight(keyHeight),
                  // As tall as the keys above it, to the pixel.
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                onPressed: () => once(_save),
                child: Text(
                  _old == null
                      ? 'Save'
                      : _old!.pending
                      ? 'Approve'
                      : 'Save changes',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.keyHeight, required this.onPress});

  final double keyHeight;
  final ValueChanged<String> onPress;

  static const _rows = ['÷789', '×456', '-123', '+.0⌫'];
  static const _names = {
    '÷': 'Divide',
    '×': 'Multiply',
    '-': 'Subtract',
    '+': 'Add',
    '⌫': 'Delete last',
    '.': 'Decimal point',
  };

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Column(
      spacing: 7,
      children: [
        for (final row in _rows)
          Row(
            spacing: 7,
            children: [
              for (final key in row.split(''))
                Expanded(
                  child: Semantics(
                    label: _names[key],
                    button: true,
                    excludeSemantics: _names.containsKey(key),
                    onTap: () => onPress(key),
                    child: Material(
                      color: Calculator.operators.contains(key)
                          ? c.tint
                          : c.card,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: ValueKey('key $key'),
                        onTap: () => onPress(key),
                        child: SizedBox(
                          height: keyHeight,
                          child: Center(
                            child: Text(
                              key == '-' ? '−' : key,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w500,
                                color: Calculator.operators.contains(key)
                                    ? c.link
                                    : c.ink,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
