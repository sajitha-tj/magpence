import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../data/store.dart';
import '../domain/calculator.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Opens the screen that adds a record, or edits [entry] when it is given.
Future<void> openEntryScreen(BuildContext context, {Entry? entry}) {
  // A message from the last save would cover the Save button.
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  return Navigator.push(
    context,
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) => EntryScreen(entry: entry),
    ),
  );
}

class EntryScreen extends StatefulWidget {
  const EntryScreen({super.key, this.entry});

  final Entry? entry;

  @override
  State<EntryScreen> createState() => _EntryScreenState();
}

class _EntryScreenState extends State<EntryScreen> {
  late final AppStore _store = context.readStore;
  late EntryType _type;
  late Calculator _sum;
  late String _account;
  String? _toAccount;
  late DateTime _when;
  late List<String> _tags;
  final _note = TextEditingController();

  /// The category last picked for expenses and for income, so switching the
  /// type back and forth does not lose the choice.
  final _categories = <EntryType, String?>{};
  bool _saving = false;

  Entry? get _old => widget.entry;

  @override
  void initState() {
    super.initState();
    final e = _old;
    for (final type in [EntryType.expense, EntryType.income]) {
      _categories[type] = _store.activeCategories(type).firstOrNull?.id;
    }
    if (e == null) {
      _type = EntryType.expense;
      _sum = const Calculator();
      _account = _store.defaultAccount.id;
      final now = clock.now();
      _when = DateTime(now.year, now.month, now.day, now.hour, now.minute);
      _tags = [];
    } else {
      _type = e.type;
      _sum = Calculator(editableNumber(e.amount, _store.currency));
      _account = e.accountId;
      _toAccount = e.toAccountId;
      if (e.categoryId != null) _categories[e.type] = e.categoryId;
      _when = e.when;
      _tags = [...e.tagIds];
      _note.text = e.note;
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  void _press(String key) {
    HapticFeedback.selectionClick();
    setState(() => _sum = _sum.press(key, decimals: _store.currency.decimals));
  }

  void _pickType(EntryType type) => setState(() {
    _type = type;
    if (type == EntryType.transfer && _toAccount == null) {
      _toAccount = _store.activeAccounts
          .where((a) => a.id != _account)
          .firstOrNull
          ?.id;
    }
  });

  /// Shows what is missing, above the Save button.
  void _say(String text) => say(ScaffoldMessenger.of(context), text, above: 66);

  Future<void> _save() async {
    if (_saving) return;
    final value = _sum.value;
    if (value == null) return _say('That divides by zero');
    final amount = value.abs() > maxAmount / unitScale
        ? maxAmount + 1
        : amountFrom(value, _store.currency);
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

    _saving = true;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final old = _old;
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
    try {
      await _store.saveEntry(entry);
    } catch (_) {
      _saving = false;
      say(messenger, 'It could not be saved. Please try again.');
      return;
    }
    navigator.pop();
    if (old == null) {
      say(
        messenger,
        'Saved ${formatMoney(amount, _store.currency)}',
        onUndo: () => _store.deleteForever(entry.id),
      );
    } else {
      say(messenger, 'Changes saved', onUndo: () => _store.saveEntry(old));
    }
  }

  Future<void> _delete() async {
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final id = _old!.id;
    await _store.moveToTrash(id);
    navigator.pop();
    say(messenger, 'Moved to trash', onUndo: () => _store.restore(id));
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
    final current = _categories[_type];
    final picked = await showSheet<String>(
      context,
      title: 'Choose a category',
      builder: (context) => ListView(
        shrinkWrap: true,
        children: [
          for (final c in context.store.categories)
            if (c.type == _type && (!c.archived || c.id == current))
              _SheetChoice(
                leading: CategoryBadge(c.id),
                label: c.name,
                selected: c.id == current,
                onTap: () => Navigator.pop(context, c.id),
              ),
        ],
      ),
    );
    if (picked != null) setState(() => _categories[_type] = picked);
  }

  Future<void> _pickAccount({required bool to}) async {
    final current = to ? _toAccount : _account;
    final picked = await showSheet<String>(
      context,
      title: to ? 'To account' : 'Choose an account',
      builder: (context) {
        final store = context.store;
        return ListView(
          shrinkWrap: true,
          children: [
            for (final a in store.accounts)
              if (!a.archived || a.id == current)
                _SheetChoice(
                  leading: IconBadge(a.icon, context.colors.link),
                  label: a.name,
                  detail: formatMoney(store.balanceOf(a.id), store.currency),
                  selected: a.id == current,
                  onTap: () => Navigator.pop(context, a.id),
                ),
          ],
        );
      },
    );
    if (picked == null) return;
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

  Future<void> _pickTags() async {
    await showSheet<void>(
      context,
      title: 'Choose tags',
      builder: (_) => _TagSheet(
        selected: _tags,
        onChanged: (tags) => setState(() => _tags = tags),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final typing = MediaQuery.viewInsetsOf(context).bottom > 0;
    final transfer = _type == EntryType.transfer;
    final category = store.category(_categories[_type]);
    final value = _sum.value;
    // A sum that is too long to store is still shown, up to the limit.
    final shown = value == null
        ? 'Cannot divide by zero'
        : formatMoney(
            amountFrom(value.clamp(-1e12, 1e12).toDouble(), store.currency),
            store.currency,
          );
    final tags = [for (final id in _tags) ?store.tag(id)?.name];

    final fields = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 9,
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
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: _Field(
                label: 'Date',
                text: sameDay(_when, clock.now())
                    ? 'Today'
                    : shortDate(_when, clock.now()),
                onTap: _pickDate,
              ),
            ),
            Expanded(
              child: _Field(
                label: 'Time',
                text: TimeOfDay.fromDateTime(_when).format(context),
                onTap: _pickTime,
              ),
            ),
          ],
        ),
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
                height: 62,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    shown,
                    style: context.amount.copyWith(
                      fontSize: value == null ? 28 : 54,
                      letterSpacing: -1.4,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (transfer)
          _Field(
            label: 'To account (not counted as spending)',
            text: store.account(_toAccount)?.name ?? 'Choose an account',
            onTap: () => _pickAccount(to: true),
          )
        else
          _Field(
            label: 'Category',
            text: category?.name ?? 'Choose a category',
            leading: category == null ? null : CategoryBadge(category.id),
            onTap: _pickCategory,
          ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: _Field(
                label: transfer ? 'From account' : 'Account',
                text: store.account(_account)?.name ?? '',
                onTap: () => _pickAccount(to: false),
              ),
            ),
            Expanded(
              child: _Field(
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
          decoration: const InputDecoration(hintText: 'Note', counterText: ''),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(
        leading: IconTap('close', 'Close', () => Navigator.maybePop(context)),
        titleSpacing: 0,
        title: Text(
          _old == null ? 'Add transaction' : 'Edit transaction',
          style: context.title.copyWith(fontSize: 18),
        ),
        actions: [
          if (_old != null)
            IconTap(
              'trash',
              'Delete transaction',
              _delete,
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
              Expanded(child: SingleChildScrollView(child: fields)),
              // The phone's keyboard takes this space while a note is typed.
              if (!typing) _Keypad(onPress: _press),
              FilledButton(
                onPressed: _save,
                child: Text(_old == null ? 'Save' : 'Save changes'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A box that shows a choice and opens it when tapped.
class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.text,
    required this.onTap,
    this.leading,
  });

  final String label;
  final String text;
  final Widget? leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            spacing: 10,
            children: [
              ?leading,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.muted.copyWith(fontSize: 12),
                    ),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              MagIcon('down', size: 18, color: c.mute),
            ],
          ),
        ),
      ),
    );
  }
}

class _Keypad extends StatelessWidget {
  const _Keypad({required this.onPress});

  final ValueChanged<String> onPress;

  static const _rows = ['789÷', '456×', '123-', '.0⌫+'];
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
    // Shorter keys on a small phone leave room for the fields above.
    final height = (MediaQuery.sizeOf(context).height * 0.066).clamp(
      44.0,
      58.0,
    );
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
                          height: height,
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

class _SheetChoice extends StatelessWidget {
  const _SheetChoice({
    this.leading,
    required this.label,
    this.detail,
    required this.selected,
    required this.onTap,
  });

  final Widget? leading;
  final String label;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      selected: selected,
      selectedTileColor: c.tint,
      selectedColor: c.ink,
      leading: leading,
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: detail == null ? null : Text(detail!, style: context.muted),
      trailing: selected ? MagIcon('check', color: c.link) : null,
      onTap: onTap,
    );
  }
}

class _TagSheet extends StatefulWidget {
  const _TagSheet({required this.selected, required this.onChanged});

  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends State<_TagSheet> {
  late List<String> _selected = widget.selected;
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _change(List<String> tags) {
    if (mounted) setState(() => _selected = tags);
    widget.onChanged(tags);
  }

  Future<void> _add() async {
    final name = cleanTagName(_name.text);
    if (name.isEmpty) return;
    _name.clear();
    final id = await context.readStore.addTag(name);
    if (!_selected.contains(id)) _change([..._selected, id]);
  }

  @override
  Widget build(BuildContext context) {
    final tags = context.store.tags;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 8,
      children: [
        if (tags.isEmpty)
          Text('You have no tags yet. Type one below.', style: context.muted),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final t in tags)
                _SheetChoice(
                  label: '#${t.name}',
                  selected: _selected.contains(t.id),
                  onTap: () => _change(
                    _selected.contains(t.id)
                        ? _selected.where((id) => id != t.id).toList()
                        : [..._selected, t.id],
                  ),
                ),
            ],
          ),
        ),
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: TextField(
                controller: _name,
                maxLength: 30,
                decoration: const InputDecoration(
                  hintText: 'New tag',
                  counterText: '',
                ),
                onSubmitted: (_) => unawaited(_add()),
              ),
            ),
            TextButton(onPressed: _add, child: const Text('Add')),
          ],
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Done'),
        ),
      ],
    );
  }
}

/// Tags are shown with a `#` that is not part of the name.
String cleanTagName(String text) => text.replaceAll(RegExp(r'[#,]'), '').trim();
