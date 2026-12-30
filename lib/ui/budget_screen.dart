import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/budget.dart';
import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'budget_look_screen.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Sets the budget of a month, and keeps templates for other months.
class BudgetScreen extends StatefulWidget {
  const BudgetScreen({super.key});

  @override
  State<BudgetScreen> createState() => _BudgetScreenState();
}

class _BudgetScreenState extends State<BudgetScreen>
    with OneAtATime<BudgetScreen> {
  late final AppStore _store = context.readStore;
  Period _month = Period.monthOf(clock.now());
  final _limit = TextEditingController();
  final _scroll = ScrollController();

  /// The limit as it was typed when the month was opened.
  String _oldText = '';
  late Map<String, int?> _categories;
  late bool _setAside;
  String? _error;

  DateTime get _date => DateTime(_month.year, _month.month);
  String get _id => budgetId(_date);
  String get _name => monthNames[_month.month - 1];
  Budget? get _old => _store.budget(_id);

  @override
  void initState() {
    super.initState();
    _open(_month);
  }

  @override
  void dispose() {
    _limit.dispose();
    _scroll.dispose();
    super.dispose();
  }

  /// Shows what is saved for [month].
  void _open(Period month) {
    _month = month;
    final old = _old;
    _oldText = old == null ? '' : editableNumber(old.limit, _store.currency);
    _limit.text = _oldText;
    _categories = _startingCategories;
    _setAside = old?.setAside ?? false;
    _error = null;
  }

  /// A new budget starts with every category in it.
  Map<String, int?> get _startingCategories => {
    ..._old?.categories ??
        {
          for (final c in _store.activeCategories(EntryType.expense))
            c.id: null,
        },
  };

  /// The limit that is typed, or null when it is not one. A limit that was not
  /// touched stays exactly as it is.
  int? get _typed {
    if (_old != null && _limit.text == _oldText) return _old!.limit;
    final amount = parseAmount(_limit.text, _store.currency);
    return amount == null || amount <= 0 ? null : amount;
  }

  bool get _changed =>
      _limit.text != _oldText ||
      _setAside != (_old?.setAside ?? false) ||
      !mapEquals(_categories, _startingCategories);

  /// What is on the screen, once it makes sense. Says what is missing.
  Budget? _read() {
    final limit = _typed;
    setState(() => _error = limit == null ? 'Enter a limit above zero' : null);
    if (limit == null) {
      // The field that says so may be out of sight.
      _scroll.jumpTo(0);
      return null;
    }
    if (_categories.isEmpty) {
      say(ScaffoldMessenger.of(context), 'Choose at least one category');
      return null;
    }
    return Budget(
      id: _id,
      limit: limit,
      categories: _categories,
      setAside: _setAside,
    );
  }

  Future<bool> _mayLeave() async =>
      !_changed ||
      await confirm(
        context,
        title: 'Leave without saving?',
        text: 'Your changes to the $_name budget are lost.',
        action: 'Leave',
      );

  Future<void> _step(int by) async {
    if (await _mayLeave() && mounted) {
      setState(() => _open(_month.step(by)));
    }
  }

  Future<void> _save() async {
    final budget = _read();
    if (budget == null) return;
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await _store.saveBudget(budget);
    navigator.pop();
    say(messenger, '$_name budget saved');
  }

  Future<void> _remove() async {
    final yes = await confirm(
      context,
      title: 'Remove the $_name budget?',
      text: 'Your records and templates stay.',
      action: 'Remove',
    );
    if (!yes) return;
    await _store.removeBudget(_id);
    if (mounted) setState(() => _open(_month));
  }

  Future<void> _use(Budget template) async {
    final messenger = ScaffoldMessenger.of(context);
    final (month, id, old) = (_month, _id, _old);
    await _store.saveBudget(template.forMonth(id));
    if (mounted) setState(() => _open(month));
    say(
      messenger,
      '${template.name} is now the $_name budget',
      onUndo: () async {
        old == null
            ? await _store.removeBudget(id)
            : await _store.saveBudget(old);
        if (mounted) setState(() => _open(month));
      },
    );
  }

  Future<void> _saveTemplate() async {
    final budget = _read();
    if (budget == null) return;
    await showPanel<void>(
      context,
      title: 'New template',
      builder: (_) => _TemplateForm(budget, isNew: true),
    );
  }

  Future<void> _limitCategory(String id) async {
    final limit = await showPanel<(int?,)>(
      context,
      title: '${_store.category(id)?.name} limit',
      builder: (_) => _LimitForm(_categories[id]),
    );
    if (limit != null) setState(() => _categories[id] = limit.$1);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final currency = store.currency;
    final limit = _typed;
    final status = store.statusOf(
      Budget(
        id: _id,
        limit: limit ?? 1,
        categories: _categories,
        setAside: _setAside,
      ),
      _date,
    );
    return PopScope(
      canPop: !_changed,
      onPopInvokedWithResult: (popped, _) async {
        if (popped) return;
        final navigator = Navigator.of(context);
        if (await _mayLeave()) navigator.pop();
      },
      child: Scaffold(
        appBar: AppBar(title: const Text('Budget')),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: ListView(
                  controller: _scroll,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    Row(
                      children: [
                        IconTap('left', 'Earlier', () => _step(-1)),
                        Expanded(
                          child: Text(
                            _month.label,
                            textAlign: TextAlign.center,
                            style: context.title.copyWith(fontSize: 18),
                          ),
                        ),
                        IconTap('right', 'Later', () => _step(1)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Panel(
                      children: [
                        TextField(
                          controller: _limit,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: context.amount.copyWith(fontSize: 26),
                          decoration: InputDecoration(
                            labelText: 'Spending limit (${currency.symbol})',
                            errorText: _error,
                          ),
                          onChanged: (_) => setState(() => _error = null),
                        ),
                        if (limit != null) _StatusLine(status, _name),
                        _SwitchRow(
                          title: 'Set aside bills to come',
                          text:
                              'Takes recurring bills off before working out '
                              'the amount per day',
                          value: _setAside,
                          onChanged: (on) => setState(() => _setAside = on),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Panel(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        LinkRow(
                          leading: const MagIcon('gauge'),
                          title: 'Customise the card',
                          subtitle: 'Choose how it looks on Home',
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => const BudgetLookScreen(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (store.templates.isNotEmpty) ...[
                      _templates(context, store),
                      const SizedBox(height: 12),
                    ],
                    Panel(
                      gap: 0,
                      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
                      children: [
                        Text('Categories in this budget', style: context.title),
                        Text(
                          'Tap one to give it a limit of its own.',
                          style: context.muted,
                        ),
                        for (final c in store.categories)
                          if (c.type == EntryType.expense &&
                              (!c.archived || _categories.containsKey(c.id)))
                            _CategoryRow(
                              id: c.id,
                              name: c.name,
                              on: _categories.containsKey(c.id),
                              limit: _categories[c.id],
                              spent: store.entries
                                  .where(
                                    (e) =>
                                        e.categoryId == c.id &&
                                        _month.contains(e.when),
                                  )
                                  .fold(0, (sum, e) => sum + e.amount),
                              currency: currency,
                              onTap: () => _limitCategory(c.id),
                              onChanged: (on) => setState(() {
                                on
                                    ? _categories[c.id] = null
                                    : _categories.remove(c.id);
                              }),
                            ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: _saveTemplate,
                      child: const Text('Save as a template'),
                    ),
                    if (_old != null)
                      TextButton(
                        onPressed: () => once(_remove),
                        style: TextButton.styleFrom(
                          foregroundColor: context.colors.expense,
                        ),
                        child: Text('Remove the $_name budget'),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: FilledButton(
                  onPressed: () => once(_save),
                  child: const Text('Save budget'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _templates(BuildContext context, AppStore store) => Panel(
    gap: 0,
    padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
    children: [
      Text('Templates', style: context.title),
      for (final t in store.templates)
        Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => showPanel<void>(
                  context,
                  title: 'Template',
                  builder: (_) => _TemplateForm(t),
                ),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 56),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.name!,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      Text(
                        [
                          formatMoney(t.limit, store.currency),
                          t.categories.length == 1
                              ? '1 category'
                              : '${t.categories.length} categories',
                          if (t.automatic) 'every month',
                        ].join(', '),
                        style: context.muted,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            TextButton(
              onPressed: () => once(() => _use(t)),
              child: Semantics(
                label: 'Use ${t.name}',
                excludeSemantics: true,
                child: const Text('Use'),
              ),
            ),
          ],
        ),
    ],
  );
}

/// What a limit means for the month: what is left, or what went over.
class _StatusLine extends StatelessWidget {
  const _StatusLine(this.status, this.month);

  final BudgetStatus status;
  final String month;

  @override
  Widget build(BuildContext context) {
    final s = status;
    final currency = context.store.currency;
    if (s.exceeded) {
      return Text(
        'Exceeded by ${formatMoney(-s.left, currency)}',
        style: TextStyle(
          fontWeight: FontWeight.w600,
          color: context.colors.expense,
        ),
      );
    }
    final left = '${formatMoney(s.left, currency)} left';
    return Text(
      s.daysLeft == 0
          ? left
          : s.daysLeft == 1
          ? '$left, ${formatMoney(s.perDay, currency)} for today'
          : '$left, ${formatMoney(s.perDay, currency)} a day until '
                '${s.days} $month',
    );
  }
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.title,
    required this.text,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String text;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(title, style: const TextStyle(fontSize: 15)),
    subtitle: Text(text, style: context.muted),
    value: value,
    onChanged: onChanged,
  );
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.id,
    required this.name,
    required this.on,
    required this.limit,
    required this.spent,
    required this.currency,
    required this.onTap,
    required this.onChanged,
  });

  final String id;
  final String name;
  final bool on;
  final int? limit;
  final int spent;
  final Currency currency;
  final VoidCallback onTap;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final over = limit != null && spent > limit!;
    return Row(
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: on ? onTap : () => onChanged(true),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 60),
              child: Row(
                spacing: 12,
                children: [
                  CategoryBadge(id),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          Text(
                            limit == null
                                ? '${formatMoney(spent, currency)} spent'
                                : '${formatMoney(spent, currency)} of '
                                      '${formatMoney(limit!, currency)}',
                            style: over
                                ? context.muted.copyWith(
                                    color: context.colors.expense,
                                    fontWeight: FontWeight.w600,
                                  )
                                : context.muted,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Semantics(
          label: '$name in this budget',
          child: Switch(value: on, onChanged: onChanged),
        ),
      ],
    );
  }
}

class _LimitForm extends StatefulWidget {
  const _LimitForm(this.limit);

  final int? limit;

  @override
  State<_LimitForm> createState() => _LimitFormState();
}

class _LimitFormState extends State<_LimitForm> {
  late final _old = widget.limit == null
      ? ''
      : editableNumber(widget.limit!, context.readStore.currency);
  late final _amount = TextEditingController(text: _old);
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  void _done() {
    final amount = widget.limit != null && _amount.text == _old
        ? widget.limit
        : parseAmount(_amount.text, context.readStore.currency);
    if (amount == null || amount <= 0) {
      setState(() => _error = 'Enter a limit above zero');
    } else {
      Navigator.pop(context, (amount,));
    }
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: 'Limit (${context.store.currency.symbol})',
            errorText: _error,
          ),
          onSubmitted: (_) => _done(),
        ),
        FilledButton(onPressed: _done, child: const Text('Set limit')),
        if (widget.limit != null)
          TextButton(
            onPressed: () => Navigator.pop(context, (null,)),
            child: const Text('No limit of its own'),
          ),
      ],
    ),
  );
}

class _TemplateForm extends StatefulWidget {
  const _TemplateForm(this.budget, {this.isNew = false});

  final Budget budget;
  final bool isNew;

  @override
  State<_TemplateForm> createState() => _TemplateFormState();
}

class _TemplateFormState extends State<_TemplateForm>
    with OneAtATime<_TemplateForm> {
  late final _name = TextEditingController(text: widget.budget.name);
  late bool _automatic = widget.budget.automatic;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = context.readStore;
    final navigator = Navigator.of(context);
    final name = _name.text.trim();
    final same = store.templates
        .where((t) => t.name!.toLowerCase() == name.toLowerCase())
        .firstOrNull;
    if (name.isEmpty) {
      return setState(() => _error = 'Give the template a name');
    }
    if (!widget.isNew && same != null && same.id != widget.budget.id) {
      return setState(() => _error = 'You already have this template');
    }
    await store.saveBudget(
      widget.budget.copyWith(
        id: widget.isNew ? same?.id ?? newId() : null,
        name: name,
        automatic: _automatic,
      ),
    );
    navigator.pop();
  }

  Future<void> _remove() async {
    final navigator = Navigator.of(context);
    await context.readStore.removeBudget(widget.budget.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _name,
          autofocus: widget.isNew,
          maxLength: 30,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            labelText: 'Name',
            counterText: '',
            helperText: widget.isNew
                ? 'It replaces a template with the same name.'
                : null,
            helperMaxLines: 2,
            errorText: _error,
          ),
          onSubmitted: (_) => once(_save),
        ),
        _SwitchRow(
          title: 'Use it every month',
          text: 'Each new month starts with this budget',
          value: _automatic,
          onChanged: (on) => setState(() => _automatic = on),
        ),
        FilledButton(
          onPressed: () => once(_save),
          child: const Text('Save template'),
        ),
        if (!widget.isNew)
          TextButton(
            onPressed: () => once(_remove),
            style: TextButton.styleFrom(
              foregroundColor: context.colors.expense,
            ),
            child: const Text('Remove template'),
          ),
      ],
    ),
  );
}
