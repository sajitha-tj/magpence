import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/entry.dart';
import '../domain/interest.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import '../domain/recurring.dart';
import 'approval.dart';
import 'budget_status.dart';
import 'entry_screen.dart';
import 'file_widgets.dart';
import 'pickers.dart';
import 'scope.dart';
import 'widgets.dart';

/// Sets how an account earns interest.
class InterestScreen extends StatefulWidget {
  const InterestScreen(this.accountId, {super.key});

  final String accountId;

  @override
  State<InterestScreen> createState() => _InterestScreenState();
}

class _InterestScreenState extends State<InterestScreen>
    with OneAtATime<InterestScreen> {
  late final AppStore _store = context.readStore;
  late final Interest? _old = _store.savedInterest(widget.accountId);
  late bool _on = _store.interestOf(widget.accountId) != null;
  late final _rate = TextEditingController(
    text: _old == null ? '' : percentNumber(_old.rate),
  );
  late final _tax = TextEditingController(
    text: _old == null || _old.tax == 0 ? '' : percentNumber(_old.tax),
  );
  late int _months = _old?.months ?? 1;
  late int? _day = _old?.day;
  late int _month = _old?.month ?? DateTime.december;
  late bool _lowest = _old?.lowest ?? false;
  final _scroll = ScrollController();
  String? _rateError;
  String? _taxError;

  @override
  void dispose() {
    _rate.dispose();
    _tax.dispose();
    _scroll.dispose();
    super.dispose();
  }

  int? get _typedRate {
    final rate = parsePercent(_rate.text);
    return rate == null || rate == 0 || rate > maxInterestRate ? null : rate;
  }

  int? get _typedTax {
    if (_tax.text.trim().isEmpty) return 0;
    final tax = parsePercent(_tax.text);
    return tax == null || tax > maxInterestTax ? null : tax;
  }

  Interest _read(int rate, int tax) => Interest(
    rate: rate,
    tax: tax,
    months: _months,
    day: _day,
    month: _month,
    lowest: _lowest,
    since: clock.now(),
  );

  Future<void> _save() async {
    final rate = _typedRate, tax = _typedTax;
    if (_on && (rate == null || tax == null)) {
      // The fields that say so may be out of sight.
      _scroll.jumpTo(0);
      return setState(() {
        _rateError = rate == null ? 'Enter a rate above 0, up to 100' : null;
        _taxError = tax == null ? 'Enter a number below 100' : null;
      });
    }
    final navigator = Navigator.of(context);
    await _store.saveInterest(
      widget.accountId,
      _on ? _read(rate!, tax!) : null,
    );
    navigator.pop();
  }

  /// The months that it can be added in next, which come back every [_months].
  List<DateTime> get _nextMonths {
    final now = clock.now();
    final last = DateTime(now.year, now.month + 1, 0).day;
    final first = now.day > (_day ?? last) ? now.month + 1 : now.month;
    return [for (var i = 0; i < _months; i++) DateTime(now.year, first + i)];
  }

  Future<void> _pickDay() async {
    final picked = await pickOne(context, 'Added on', {
      0: _dayText(null),
      for (var d = 1; d <= 28; d++) d: _dayText(d),
    }, _day ?? 0);
    if (picked != null) setState(() => _day = picked == 0 ? null : picked);
  }

  static String _dayText(int? day) =>
      day == null ? 'The last day of the month' : 'The ${nth(day)}';

  static String _monthText(DateTime d) =>
      '${monthNames[d.month - 1]} ${d.year}';

  Future<void> _pickMonth(DateTime current) async {
    final picked = await pickOne(context, 'Next in', {
      for (final d in _nextMonths) d: _monthText(d),
    }, current);
    if (picked != null) setState(() => _month = picked.month);
  }

  /// What comes next, if everything stays as it is.
  String? _outlook(AppStore store) {
    final rate = _typedRate, tax = _typedTax;
    if (rate == null || tax == null) return null;
    final id = widget.accountId;
    final currency = store.currencyOf(id);
    final (date, work) = store.nextInterestOf(
      id,
      store.nextInterest(id, _read(rate, tax)),
    );
    final day =
        '${date.day} ${monthNames[date.month - 1]}'
        '${date.year == clock.now().year ? '' : ' ${date.year}'}';
    final balance = formatMoney(work.closing, currency);
    return work.net == 0
        ? 'Nothing is added on $day, if the balance stays $balance.'
        : 'About ${formatMoney(wholeUnits(work.net), currency)}'
              '${tax == 0 ? '' : ' after tax'} on $day, if the balance stays '
              '$balance.';
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(
        leading: IconTap('close', 'Close', () => Navigator.maybePop(context)),
        titleSpacing: 0,
        title: Text(
          'Interest on ${store.account(widget.accountId)?.name ?? ''}',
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
                  Panel(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 4,
                    ),
                    children: [
                      SwitchRow(
                        'Earns interest',
                        'Asks you on Home before adding it.',
                        value: _on,
                        onChanged: (on) => setState(() => _on = on),
                      ),
                    ],
                  ),
                  if (_on) ..._choices(context, store),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: FilledButton(
                onPressed: () => once(_save),
                child: const Text('Save'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _choices(BuildContext context, AppStore store) {
    final next = _nextMonths.firstWhere(
      (d) => (d.month - _month) % _months == 0,
    );
    return [
      const SizedBox(height: 12),
      _SideBySide(
        _percentField(
          'Rate a year',
          _rate,
          _rateError,
          () => _rateError = null,
        ),
        _percentField(
          'Tax the bank keeps',
          _tax,
          _taxError,
          () => _taxError = null,
        ),
      ),
      const SizedBox(height: 12),
      Panel(
        children: [
          Text('Added every', style: context.title),
          Segmented(
            options: interestMonths,
            selected: _months,
            onPick: (months) => setState(() => _months = months),
          ),
          FieldBox(label: 'On', text: _dayText(_day), onTap: _pickDay),
          if (_months > 1)
            FieldBox(
              label: 'Next in',
              text: _monthText(next),
              onTap: () => _pickMonth(next),
            ),
        ],
      ),
      const SizedBox(height: 12),
      Panel(
        gap: 0,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
        children: [
          Text('Worked out on', style: context.title),
          RadioGroup<bool>(
            groupValue: _lowest,
            onChanged: (lowest) => setState(() => _lowest = lowest!),
            child: Column(
              children: [
                for (final (lowest, title, about) in const [
                  (
                    false,
                    'Each day’s balance',
                    'Counts each deposit and withdrawal from its day.',
                  ),
                  (
                    true,
                    'The lowest balance',
                    'The least it held since the last interest.',
                  ),
                ])
                  RadioListTile(
                    contentPadding: EdgeInsets.zero,
                    controlAffinity: ListTileControlAffinity.trailing,
                    value: lowest,
                    title: TwoLines(title, about),
                  ),
              ],
            ),
          ),
        ],
      ),
      if (_outlook(store) case final text?) ...[
        const SizedBox(height: 8),
        Caution(text),
      ],
    ];
  }

  Widget _percentField(
    String label,
    TextEditingController controller,
    String? error,
    VoidCallback clearError,
  ) => TextField(
    controller: controller,
    keyboardType: const TextInputType.numberWithOptions(decimal: true),
    decoration: InputDecoration(
      labelText: label,
      suffixText: '%',
      errorText: error,
      errorMaxLines: 3,
    ),
    onChanged: (_) => setState(clearError),
  );
}

/// Two fields next to each other, or below each other in large text.
class _SideBySide extends StatelessWidget {
  const _SideBySide(this.first, this.second);

  final Widget first, second;

  @override
  Widget build(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(10) > 13
      ? Column(spacing: 12, children: [first, second])
      : Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Expanded(child: first),
            Expanded(child: second),
          ],
        );
}

/// The interest whose panel is open.
String? _open;

/// Shows how the interest [e], which waits, came about, and approves it with
/// the amount that the bank really paid.
Future<void> openInterest(BuildContext context, Entry e) async {
  // It can be opened from its notification too.
  if (_open == e.id) return;
  ScaffoldMessenger.of(context).hideCurrentSnackBar();
  _open = e.id;
  try {
    await showPanel<void>(
      context,
      title: 'Interest on ${context.readStore.account(e.accountId)?.name}',
      builder: (_) => _InterestPanel(e),
    );
  } finally {
    if (_open == e.id) _open = null;
  }
}

class _InterestPanel extends StatefulWidget {
  const _InterestPanel(this.entry);

  final Entry entry;

  @override
  State<_InterestPanel> createState() => _InterestPanelState();
}

class _InterestPanelState extends State<_InterestPanel>
    with OneAtATime<_InterestPanel> {
  late final AppStore _store = context.readStore;
  late final _currency = _store.currencyOf(widget.entry.accountId);
  late final String _oldText = editableNumber(widget.entry.amount, _currency);
  late final _amount = TextEditingController(text: _oldText);
  late DateTime _when = widget.entry.when;
  late String? _category = widget.entry.categoryId;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  /// The record as it is now, or null when it doesn't wait any more.
  Entry? _now(AppStore store) =>
      store.pending.where((e) => e.id == widget.entry.id).firstOrNull;

  Future<void> _approve() async {
    final old = _now(_store);
    final navigator = Navigator.of(context);
    if (old == null) return navigator.pop();
    final typed = _amount.text == _oldText
        ? widget.entry.amount
        : parseAmount(_amount.text, _currency);
    if (typed == null || typed <= 0) {
      return setState(() => _error = 'Enter an amount above zero');
    }
    final messenger = ScaffoldMessenger.of(context);
    final before = _store.budgetStatus(_when);
    await _store.saveWaiting(
      old.copyWith(
        amount: typed,
        when: _when,
        categoryId: _category,
        pending: false,
      ),
    );
    navigator.pop();
    say(
      messenger,
      'Approved${budgetAlert(_store, _when, before)}',
      onUndo: () => _store.saveWaiting(old),
      above: roomForSave,
    );
  }

  Future<void> _skip() async {
    final navigator = Navigator.of(context);
    if (_now(_store) case final e?) await skipEntry(context, e);
    navigator.pop();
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

  Future<void> _pickCategory() async {
    final picked = await pickCategory(context, EntryType.income, _category);
    if (picked != null) setState(() => _category = picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final now = clock.now();
    final e = _now(store) ?? widget.entry;
    final period = store.periodOfInterest(e);
    final interest = store.savedInterest(e.accountId);
    // With interest switched off, a record from then can't be explained any
    // more once a balance has changed.
    final work = switch (store.workOfInterest(e)) {
      final work? when work.net == e.amount => work,
      _ => null,
    };
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          TextField(
            controller: _amount,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: context.amount.copyWith(fontSize: 26),
            decoration: InputDecoration(
              labelText: 'Amount (${_currency.symbol})',
              errorText: _error,
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 6,
            children: [
              if (period != null) FactLine('For', describePeriod(period, now)),
              if (work != null && interest != null) ...[
                FactLine(
                  interest.lowest ? 'Lowest balance' : 'Average balance',
                  formatMoney(work.balance, _currency),
                ),
                FactLine(
                  '${percentText(interest.rate)} a year',
                  formatMoney(work.gross, _currency),
                ),
                if (interest.tax > 0)
                  FactLine(
                    'Tax the bank keeps, ${percentText(interest.tax)}',
                    formatMoney(-work.tax, _currency),
                  ),
              ],
            ],
          ),
          _SideBySide(
            FieldBox(
              label: 'Date',
              text: sameDay(_when, now) ? 'Today' : recentDate(_when, now),
              onTap: _pickDate,
            ),
            FieldBox(
              label: 'Category',
              text: store.category(_category)?.name ?? '',
              onTap: _pickCategory,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 4,
            children: [
              FilledButton(
                onPressed: () => once(_approve),
                child: const Text('Approve'),
              ),
              TextButton(
                onPressed: () => once(_skip),
                child: const Text('Skip this time'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
