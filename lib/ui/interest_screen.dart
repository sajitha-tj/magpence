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
import 'recurring_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Sets how an account earns interest.
class InterestScreen extends StatefulWidget {
  const InterestScreen(this.accountId, {super.key, this.startsAgain = false});

  final String accountId;

  /// Whether it begins with the deposit that has matured, for as long again.
  final bool startsAgain;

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
  late bool _isDeposit = _old?.term != null;
  late int _months = _old?.term == null ? _old?.months ?? 1 : 1;

  // The choices for a deposit, which starts today unless told otherwise.
  late int _depositMonths = _old?.term == null ? 1 : _old!.months;
  late DateTime _start = switch (_old?.term) {
    null => _today,
    final term => widget.startsAgain ? term.end : term.start,
  };
  late TermLength _length = switch (_old?.term) {
    null => (months: 12, days: 0),
    final term => lengthOf(term),
  };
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

  static DateTime get _today {
    final now = clock.now();
    return DateTime(now.year, now.month, now.day);
  }

  Term get _term => (start: _start, end: endOf(_start, _length));

  int? get _typedRate {
    final rate = parsePercent(_rate.text);
    return rate == null || rate == 0 || rate > maxInterestRate ? null : rate;
  }

  int? get _typedTax {
    if (_tax.text.trim().isEmpty) return 0;
    final tax = parsePercent(_tax.text);
    return tax == null || tax > maxInterestTax ? null : tax;
  }

  Interest _read(int rate, int tax) => _isDeposit
      ? Interest(
          rate: rate,
          tax: tax,
          months: _depositMonths,
          since: _today,
          term: _term,
        )
      : Interest(
          rate: rate,
          tax: tax,
          months: _months,
          day: _day,
          month: _month,
          lowest: _lowest,
          since: _today,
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

  Future<void> _pickStart() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _start,
      firstDate: DateTime(1970),
      lastDate: DateTime(2100, 12, 31),
    );
    if (d != null) setState(() => _start = d);
  }

  static const _commonMonths = [1, 3, 6, 12, 18, 24, 36, 60];

  Future<void> _pickLength() async {
    final months = _length.days == 0 ? _length.months : 0;
    final picked = await pickOne(context, 'Period', {
      for (final m in {
        ..._commonMonths,
        if (months > 0) months,
      }.toList()..sort())
        m: describeLength((months: m, days: 0)),
      0: 'Another number',
    }, months > 0 ? months : null);
    if (picked == null || !mounted) return;
    final typed = picked > 0
        ? picked
        : await showPanel<int>(
            context,
            title: 'How many months?',
            builder: (_) => _MonthsPanel(months),
          );
    if (typed != null) setState(() => _length = (months: typed, days: 0));
  }

  Future<void> _pickEnd() async {
    final last = monthsAfter(_start, maxDepositMonths);
    final d = await showDatePicker(
      context: context,
      helpText: 'Matures',
      initialDate: _term.end,
      firstDate: DateTime(_start.year, _start.month, _start.day + 1),
      lastDate: last,
    );
    if (d != null) setState(() => _length = lengthOf((start: _start, end: d)));
  }

  /// When a new monthly transfer would start and end: on each monthly date of
  /// the deposit that is still to come, up to a month before it matures. Null
  /// when there is none left.
  ({DateTime start, DateTime end})? get _transferDates {
    final (start: _, :end) = _term;
    final last = _length.days == 0
        ? monthsAfter(_start, _length.months - 1)
        : monthsAfter(end, -1);
    for (var n = 0; ; n++) {
      final date = monthsAfter(_start, n);
      if (date.isAfter(last)) return null;
      if (date.isAfter(_today)) return (start: date, end: last);
    }
  }

  /// What the deposit comes to with everything that is known.
  String? _atMaturity(AppStore store) {
    final rate = _typedRate, tax = _typedTax;
    if (rate == null || tax == null) return null;
    final (start: _, :end) = _term;
    final i = store.nextInterest(widget.accountId, _read(rate, tax));
    if (i.hasMatured(_today)) {
      return 'It matured on ${fullDate(end)}. Home asks what happened to it '
          'once this is saved.';
    }
    final currency = store.currencyOf(widget.accountId);
    final (:total, :interest) = store.atMaturity(widget.accountId, i);
    return 'About ${formatMoney(total, currency)} on ${fullDate(end)}. That '
        'includes ${formatMoney(interest, currency)} interest still to come'
        '${tax == 0 ? '' : ', after tax'}.';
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
    return [
      const SizedBox(height: 12),
      Segmented(
        options: const {false: 'Savings', true: 'Fixed deposit'},
        selected: _isDeposit,
        onPick: (isDeposit) => setState(() => _isDeposit = isDeposit),
      ),
      const SizedBox(height: 12),
      SideBySide(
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
      if (_isDeposit) ..._deposit(context, store) else ..._savings(context),
    ];
  }

  List<Widget> _deposit(BuildContext context, AppStore store) => [
    Panel(
      children: [
        Text('The deposit', style: context.title),
        SideBySide(
          FieldBox(label: 'Started', text: dayText(_start), onTap: _pickStart),
          FieldBox(
            label: 'Period',
            text: describeLength(_length),
            onTap: _pickLength,
          ),
        ),
        FieldBox(label: 'Matures', text: fullDate(_term.end), onTap: _pickEnd),
        ?_transferRow(context, store),
      ],
    ),
    const SizedBox(height: 12),
    Panel(
      children: [
        Text('Interest added every', style: context.title),
        Segmented(
          options: depositMonths,
          selected: _depositMonths,
          onPick: (months) => setState(() => _depositMonths = months),
        ),
      ],
    ),
    if (_atMaturity(store) case final text?) ...[
      const SizedBox(height: 8),
      Caution(text),
    ],
  ];

  /// The recurring transfers that go into the deposit, or a way to add one.
  Widget? _transferRow(BuildContext context, AppStore store) {
    final all = store.transfersInto(widget.accountId);
    final currency = store.currencyOf(widget.accountId);
    final leading = IconBadge('swap', context.colors.link);
    if (all.isEmpty) {
      final dates = _transferDates;
      return dates == null
          ? null
          : LinkRow(
              leading: leading,
              title: 'Add a monthly transfer',
              subtitle: 'Money that you add from another account',
              onTap: () => openRecurring(
                context,
                transfer: (
                  to: widget.accountId,
                  start: dates.start,
                  end: dates.end,
                ),
              ),
            );
    }
    String often(Recurring r) => r.every == 1
        ? 'every ${r.repeat.name}'
        : 'every ${r.every} ${r.repeat.name}s';
    if (all case [final r]) {
      return LinkRow(
        leading: leading,
        title: 'Added ${often(r)}, from Recurring',
        subtitle:
            '${formatMoney(r.amount, currency)} from '
            '${store.account(r.accountId)?.name}',
        onTap: () => openRecurring(context, old: r),
      );
    }
    // Those that come as often are one amount.
    final sums = <String, int>{};
    for (final r in all) {
      sums[often(r)] = (sums[often(r)] ?? 0) + r.amount;
    }
    return LinkRow(
      leading: leading,
      title: '${all.length} transfers, from Recurring',
      subtitle: [
        for (final MapEntry(key: often, value: amount) in sums.entries)
          '${formatMoney(amount, currency)} $often',
      ].join(', '),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const RecurringScreen()),
      ),
    );
  }

  List<Widget> _savings(BuildContext context) {
    final store = context.store;
    final next = _nextMonths.firstWhere(
      (d) => (d.month - _month) % _months == 0,
    );
    return [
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

/// Asks for a number of months that isn't in the list.
class _MonthsPanel extends StatefulWidget {
  const _MonthsPanel(this.months);

  final int months;

  @override
  State<_MonthsPanel> createState() => _MonthsPanelState();
}

class _MonthsPanelState extends State<_MonthsPanel> {
  late final _text = TextEditingController(
    text: widget.months > 0 ? '${widget.months}' : '',
  );
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _use() {
    final months = int.tryParse(_text.text.trim());
    if (months == null || months < 1 || months > maxDepositMonths) {
      return setState(() => _error = 'Enter 1 to $maxDepositMonths months');
    }
    if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context, months);
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _text,
          autofocus: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: 'Months', errorText: _error),
          onChanged: (_) => setState(() => _error = null),
          onSubmitted: (_) => _use(),
        ),
        FilledButton(onPressed: _use, child: const Text('Use this')),
      ],
    ),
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
    // The choices that held back then.
    final interest = switch ((store.savedInterest(e.accountId), period)) {
      (final i?, final p?) => i.at(p.from),
      _ => null,
    };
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
              if (period != null)
                FactLine(
                  'For',
                  '${describePeriod(period, now)}'
                      '${interest?.term == null ? '' : ', ${counted(daysIn(period), 'day', 'days')}'}',
                ),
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
          SideBySide(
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
