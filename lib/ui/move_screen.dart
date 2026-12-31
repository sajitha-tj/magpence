import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'budget_status.dart';
import 'entry_screen.dart';
import 'file_widgets.dart';
import 'pickers.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// What is already known about money to move.
typedef MoveStart = ({
  /// The record that this takes the place of, when one is being edited.
  Entry? old,
  int? amount,
  String? to,
  DateTime when,
  String note,
  List<String> tags,
});

/// Opens the screen that moves money in or out of a separate account, or edits
/// [entry] when it is given. [closes] is a deposit that has matured, and is over
/// once its money is moved.
Future<void> openMoveScreen(
  BuildContext context, {
  Entry? entry,
  String? from,
  MoveStart? start,
  bool replace = false,
  String? closes,
}) {
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  final route = MaterialPageRoute<void>(
    fullscreenDialog: true,
    builder: (_) =>
        MoveScreen(entry: entry, from: from, start: start, closes: closes),
  );
  return replace
      ? Navigator.pushReplacement(context, route)
      : Navigator.push(context, route);
}

class MoveScreen extends StatefulWidget {
  const MoveScreen({super.key, this.entry, this.from, this.start, this.closes});

  final Entry? entry;
  final String? from;
  final MoveStart? start;
  final String? closes;

  @override
  State<MoveScreen> createState() => _MoveScreenState();
}

class _MoveScreenState extends State<MoveScreen> with OneAtATime {
  late final AppStore _store = context.readStore;
  late String _from;
  late String? _to;
  late DateTime _when;
  late final List<String> _tags;
  final _sent = TextEditingController();
  final _received = TextEditingController();
  final _note = TextEditingController();

  /// Whether the amount that arrived was typed, and not worked out here.
  bool _typedReceived = false;

  // The amounts as they were when the screen opened.
  String? _oldSent;
  String? _oldReceived;

  /// The category for each way that it can count.
  late final Map<EntryType, String> _categories;
  String? _sentError;
  String? _receivedError;

  Entry? get _old => widget.entry ?? widget.start?.old;
  Currency get _fromCurrency => _store.currencyOf(_from);
  Currency get _toCurrency => _store.currencyOf(_to);
  bool get _twoAmounts => _to != null && _fromCurrency.code != _toCurrency.code;
  EntryType? get _counts => _to == null ? null : _store.countsAs(_from, _to);

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    final start = widget.start;
    _categories = {
      for (final type in [EntryType.income, EntryType.expense])
        type: _store.movedCategory(type),
    };
    _from = e?.accountId ?? widget.from ?? _store.defaultAccount.id;
    _to =
        e?.toAccountId ??
        start?.to ??
        (_from == _store.defaultAccount.id
            ? _store.activeAccounts.where((a) => a.id != _from).firstOrNull?.id
            : _store.defaultAccount.id);
    final now = clock.now();
    _when =
        e?.when ??
        start?.when ??
        DateTime(now.year, now.month, now.day, now.hour, now.minute);
    _tags = e?.tagIds ?? start?.tags ?? const [];
    _note.text = e?.note ?? start?.note ?? '';
    final amount = e?.amount ?? start?.amount;
    if (amount != null && amount > 0) {
      _sent.text = editableNumber(amount, _fromCurrency);
    }
    if (e != null) {
      _oldSent = _sent.text;
      if (e.toAmount case final arrived?) {
        _oldReceived = _received.text = editableNumber(arrived, _toCurrency);
        _typedReceived = true;
      }
      final counts = _counts;
      if (counts != null && _store.category(e.categoryId)?.type == counts) {
        _categories[counts] = e.categoryId!;
      }
    }
    if (!_typedReceived) _workOut();
    // One that waits without it, as there was no rate back then.
    if (e != null && e.amount <= 0) {
      final sent = _store.converted(
        e.toAmount ?? 0,
        _toCurrency,
        _fromCurrency,
      );
      if (sent != null && sent > 0) {
        _sent.text = editableNumber(sent, _fromCurrency);
      }
    }
  }

  @override
  void dispose() {
    _sent.dispose();
    _received.dispose();
    _note.dispose();
    super.dispose();
  }

  /// What a field holds, exact to the last thousandth when it wasn't changed.
  int? _amountIn(
    TextEditingController field,
    Currency currency, {
    String? old,
    int? stored,
  }) => old != null && field.text == old
      ? stored
      : parseAmount(field.text.trim(), currency);

  int? get _sentAmount =>
      _amountIn(_sent, _fromCurrency, old: _oldSent, stored: _old?.amount);
  int? get _receivedAmount => _amountIn(
    _received,
    _toCurrency,
    old: _oldReceived,
    stored: _old?.toAmount,
  );

  /// Fills in what arrives, from the rates that there are.
  void _workOut() {
    // A rate can come from the records, which nobody may see while it's locked.
    if (context.addsApart != null) return _received.clear();
    final sent = _sentAmount;
    final arrives = !_twoAmounts || sent == null || sent <= 0
        ? null
        : _store.converted(sent, _fromCurrency, _toCurrency);
    _received.text = arrives == null
        ? ''
        : editableNumber(arrives, _toCurrency);
  }

  Future<void> _pickAccount({required bool to}) async {
    final picked = await pickAccount(
      context,
      to ? _to : _from,
      title: to ? 'To account' : 'From account',
      separateToo: true,
    );
    if (picked == null || !mounted) return;
    final before = (_fromCurrency.code, _toCurrency.code);
    setState(() {
      // Picking the other account swaps the two.
      if (to) {
        if (picked == _from) _from = _to ?? _from;
        _to = picked;
      } else {
        if (picked == _to) _to = _from;
        _from = picked;
      }
      if (before != (_fromCurrency.code, _toCurrency.code)) {
        _oldSent = _oldReceived = null;
        _typedReceived = false;
        _workOut();
      }
    });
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

  Future<void> _save() async {
    final messenger = ScaffoldMessenger.of(context);
    final to = _to;
    if (to == null || to == _from) {
      return say(messenger, 'Choose two different accounts');
    }
    final sent = _sentAmount;
    final received = _twoAmounts ? _receivedAmount : null;
    String? problem(int? amount) => amount == null
        ? 'Enter an amount, like 1250.50'
        : amount <= 0
        ? 'Enter an amount above zero'
        : null;
    setState(() {
      _sentError = problem(sent);
      _receivedError = _twoAmounts ? problem(received) : null;
    });
    if (_sentError != null || _receivedError != null) return;

    final navigator = Navigator.of(context);
    final apart = context.addsApart;
    final old = _old;
    final counts = _counts;
    final entry = Entry(
      id: old?.id ?? newId(),
      type: EntryType.transfer,
      amount: sent!,
      toAmount: received,
      accountId: _from,
      toAccountId: to,
      categoryId: counts == null ? null : _categories[counts],
      when: _when,
      note: _note.text.trim(),
      tagIds: _tags,
      source: old?.source ?? 'manual',
    );
    final before = _store.budgetStatus(entry.when);
    // Money from another account says nothing about the deposit.
    final closes = widget.closes == _from ? widget.closes : null;
    try {
      await _store.saveEntry(entry, closes: closes);
    } catch (_) {
      return say(messenger, 'It could not be saved. Please try again.');
    }
    apart?.onSaved();
    navigator.pop();
    if (apart != null) return;
    say(
      messenger,
      '${old == null
          ? 'Moved ${formatMoney(sent, _fromCurrency)}'
          : old.pending
          ? 'Approved'
          : 'Changes saved'}'
      '${budgetAlert(_store, entry.when, before)}',
      onUndo: () => old == null
          ? _store.deleteForever(entry.id, reopens: closes)
          : _store.saveEntry(old),
    );
  }

  /// What the amounts come to for one unit of the other currency.
  String? get _rateText {
    final sent = _sentAmount, received = _receivedAmount;
    if (!_twoAmounts ||
        sent == null ||
        received == null ||
        sent <= 0 ||
        received <= 0) {
      return null;
    }
    final own = _store.currency.code;
    if (_toCurrency.code == own) {
      return 'You get ${formatRate(received / sent, _toCurrency)} for '
          '${formatMoney(unitScale, _fromCurrency)}. This becomes your rate.';
    }
    if (_fromCurrency.code == own) {
      return 'You pay ${formatRate(sent / received, _fromCurrency)} for '
          '${formatMoney(unitScale, _toCurrency)}. This becomes your rate.';
    }
    return 'You get ${formatRate(received / sent, _toCurrency)} for '
        '${formatMoney(unitScale, _fromCurrency)}.';
  }

  String get _meaning {
    final counts = _counts;
    if (counts == null) {
      return 'This counts as neither income nor spending.';
    }
    final income = counts == EntryType.income;
    final amount = !income
        ? _sentAmount
        : _twoAmounts
        ? _receivedAmount
        : _sentAmount;
    final ordinary = _store.account(income ? _to : _from)!.name;
    final separate = _store.account(income ? _from : _to)!.name;
    final what = amount == null || amount <= 0
        ? 'This'
        : formatMoney(amount, _store.currency);
    return '$what counts as ${income ? 'income' : 'spending'} in '
        '${monthNames[_when.month - 1]}, in $ordinary. '
        'What is in $separate doesn’t count.';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final counts = _counts;
    final rate = _rateText;
    Widget amount(
      TextEditingController field,
      String label,
      Currency currency,
      String? error,
      ValueChanged<String> onChanged,
    ) => TextField(
      controller: field,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      decoration: InputDecoration(
        labelText: '$label (${currency.symbol})',
        errorText: error,
        errorMaxLines: 2,
      ),
      onChanged: onChanged,
    );
    Widget pair(Widget a, Widget b) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        Expanded(child: a),
        Expanded(child: b),
      ],
    );
    return Scaffold(
      appBar: AppBar(
        leading: IconTap('close', 'Close', () => Navigator.maybePop(context)),
        titleSpacing: 0,
        title: Text(
          _old == null
              ? 'Move money'
              : _old!.pending
              ? 'Check move'
              : 'Edit move',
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
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          children: [
            pair(
              FieldBox(
                label: 'From',
                text: store.account(_from)?.name ?? '',
                onTap: () => _pickAccount(to: false),
              ),
              FieldBox(
                label: 'To',
                text: store.account(_to)?.name ?? 'Choose an account',
                onTap: () => _pickAccount(to: true),
              ),
            ),
            const SizedBox(height: 12),
            if (_twoAmounts)
              pair(
                amount(
                  _sent,
                  'Sent',
                  _fromCurrency,
                  _sentError,
                  (_) => setState(() {
                    if (!_typedReceived) _workOut();
                  }),
                ),
                amount(
                  _received,
                  'Received',
                  _toCurrency,
                  _receivedError,
                  // Emptied, it is worked out again.
                  (text) => setState(() => _typedReceived = text.isNotEmpty),
                ),
              )
            else
              amount(
                _sent,
                'Amount',
                _fromCurrency,
                _sentError,
                (_) => setState(() {}),
              ),
            if (rate != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                child: Text(rate, style: context.muted),
              ),
            const SizedBox(height: 12),
            if (counts != null) ...[
              FieldBox(
                label: counts == EntryType.income
                    ? 'Counts as income in'
                    : 'Counts as spending in',
                text: store.category(_categories[counts])?.name ?? '',
                leading: CategoryBadge(_categories[counts]),
                onTap: () async {
                  final picked = await pickCategory(
                    context,
                    counts,
                    _categories[counts],
                  );
                  if (picked != null) {
                    setState(() => _categories[counts] = picked);
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
            pair(
              FieldBox(
                label: 'Date',
                text: sameDay(_when, clock.now())
                    ? 'Today'
                    : shortDate(_when, clock.now()),
                onTap: _pickDate,
              ),
              FieldBox(
                label: 'Time',
                text: TimeOfDay.fromDateTime(_when).format(context),
                onTap: _pickTime,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _note,
              maxLength: 200,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'Note',
                counterText: '',
              ),
            ),
            const SizedBox(height: 8),
            Caution(_meaning),
            const SizedBox(height: 8),
            FilledButton(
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
    );
  }
}
