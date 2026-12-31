import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../data/store.dart';
import '../domain/currencies.dart';
import '../domain/entry.dart';
import '../domain/interest.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'currency_screen.dart';
import 'file_widgets.dart';
import 'home_screen.dart';
import 'icons.dart';
import 'interest_screen.dart';
import 'pickers.dart';
import 'rate_widgets.dart';
import 'scope.dart';
import 'separate_account_screen.dart';
import 'theme.dart';
import 'widgets.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  /// The new order while it is saved, so a dropped row doesn't jump back.
  List<String>? _order;

  Future<void> _move(List<AccountRow> active, int from, int to) async {
    final ids = [for (final a in active) a.id];
    ids.insert(to, ids.removeAt(from));
    setState(() => _order = ids);
    try {
      await context.readStore.reorderAccounts(ids);
    } finally {
      // Another row can have been dropped meanwhile.
      if (mounted && _order == ids) setState(() => _order = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final active = store.activeAccounts;
    if (_order case final order?) {
      active.sort((a, b) => order.indexOf(a.id) - order.indexOf(b.id));
    }
    final canMove = active.length > 1;
    final archived = store.accounts.where((a) => a.archived).toList();
    final total = active
        .where((a) => !a.separate)
        .fold(0, (sum, a) => sum + store.balanceOf(a.id));

    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );

    Widget row(AccountRow a, {bool ownPlace = true}) => LinkRow(
      ownPlace: ownPlace,
      leading: IconBadge(a.icon, context.colors.link),
      title: a.name,
      subtitle: a.separate ? 'Kept separate' : null,
      details: _interestLine(context, store, a),
      amount: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: context.isLargeText
            ? CrossAxisAlignment.start
            : CrossAxisAlignment.end,
        children: [
          BalanceText(
            store.balanceOf(a.id),
            style: context.amount,
            currency: store.currencyOf(a.id),
          ),
          if (aboutWorth(store, a.id) case final worth?)
            Text(worth, style: context.muted),
        ],
      ),
      onTap: () => a.separate
          ? open(SeparateAccountScreen(a.id))
          : editAccount(context, a),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts')),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Panel(
                  color: context.colors.hero,
                  padding: const EdgeInsets.all(20),
                  gap: 4,
                  children: [
                    Text(
                      'Total balance',
                      style: TextStyle(color: context.colors.heroMute),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMoney(total, store.currency),
                        style: TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1.1,
                          color: context.colors.heroInk,
                        ),
                      ),
                    ),
                    if (separateTotal(store) case (
                      final separate,
                      final all,
                    )) ...[
                      Divider(
                        height: 22,
                        color: context.colors.heroMute.withValues(alpha: 0.3),
                      ),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          for (final (label, amount) in [
                            ('Kept separate', separate),
                            ('All together', all),
                          ])
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                spacing: 5,
                                children: [
                                  Text(
                                    label,
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: context.colors.heroFaint,
                                    ),
                                  ),
                                  FitAmount(
                                    Text(
                                      amount,
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: context.colors.heroInk,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: DecoratedSliver(
                decoration: BoxDecoration(
                  color: context.colors.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                sliver: SliverPadding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  sliver: SliverReorderableList(
                    itemCount: active.length,
                    onReorderItem: (from, to) => _move(active, from, to),
                    proxyDecorator: (child, _, _) => Material(
                      color: context.colors.bar,
                      elevation: 8,
                      shadowColor: Colors.black,
                      borderRadius: BorderRadius.circular(14),
                      child: child,
                    ),
                    itemBuilder: (_, i) => ReorderableDelayedDragStartListener(
                      key: ValueKey(active[i].id),
                      index: i,
                      enabled: canMove,
                      child: Material(
                        type: MaterialType.transparency,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          // The list says how to move a row, and has to say it
                          // in the place of the row itself.
                          child: row(active[i], ownPlace: false),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (canMove)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 8, 4, 0),
                        child: Text(
                          'Hold an account to move it.',
                          style: context.muted,
                        ),
                      ),
                    for (final c in store.otherCurrencies)
                      InkWell(
                        borderRadius: BorderRadius.circular(12),
                        onTap: () => open(const CurrencyScreen()),
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 48),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          alignment: Alignment.centerLeft,
                          child: Text(rateLine(store, c), style: context.muted),
                        ),
                      ),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => editAccount(context, null),
                      child: const Text('Add an account'),
                    ),
                    if (archived.isNotEmpty) ...[
                      const SizedBox(height: 24),
                      Text('Archived', style: context.title),
                      const SizedBox(height: 8),
                      Panel(
                        gap: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 4,
                        ),
                        children: [for (final a in archived) row(a)],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// What an account has earned since its last interest, which is only an
/// estimate and in no balance. Null when it earns none.
InlineSpan? _interestLine(BuildContext context, AppStore store, AccountRow a) {
  final interest = store.interestOf(a.id);
  if (interest == null) return null;
  final amount = store.earnedSoFar(a.id);
  final end = interest.term?.end;
  if (end != null && store.hasMatured(a.id)) {
    return TextSpan(
      text: 'Matured ${dayText(end)}',
      style: TextStyle(color: context.colors.goldText),
    );
  }
  final isMonth = interest.months == 1 && interest.day == null;
  return TextSpan(
    children: [
      if (a.separate && end == null) const TextSpan(text: 'Kept separate, '),
      if (amount == 0)
        TextSpan(text: '${percentText(interest.rate)} a year')
      else ...[
        TextSpan(
          text: signedAmount(
            context,
            EntryType.income,
            amount,
            store.currencyOf(a.id),
          ),
          style: TextStyle(color: context.colors.income),
        ),
        if (!a.separate && end == null)
          TextSpan(text: isMonth ? ' this month' : ' so far'),
      ],
      if (end != null)
        TextSpan(
          text:
              ', matures ${monthNames[end.month - 1].substring(0, 3)} '
              '${end.year}',
        ),
    ],
  );
}

Future<void> editAccount(BuildContext context, AccountRow? account) =>
    showPanel<void>(
      context,
      title: account == null
          ? 'New account'
          : account.archived
          ? account.name
          : 'Edit account',
      builder: (_) => account != null && account.archived
          ? _ArchivedAccount(account)
          : _AccountForm(account),
    );

class _AccountForm extends StatefulWidget {
  const _AccountForm(this.account);

  final AccountRow? account;

  @override
  State<_AccountForm> createState() => _AccountFormState();
}

class _AccountFormState extends State<_AccountForm>
    with OneAtATime<_AccountForm> {
  late final _name = TextEditingController(text: widget.account?.name);

  /// The opening balance as it was typed when the form opened.
  late final _oldOpening = switch (widget.account?.openingBalance ?? 0) {
    0 => '',
    final amount => editableNumber(amount, _currency),
  };
  late final _opening = TextEditingController(text: _oldOpening);
  final _rate = TextEditingController();
  late Currency _currency = context.readStore.currencyOf(widget.account?.id);
  late bool _separate = widget.account?.separate ?? false;
  late String _icon = widget.account?.icon ?? 'bank';
  String? _nameError;
  String? _openingError;
  String? _rateError;

  /// The currency whose live rate is being looked up.
  Currency? _lookingUp;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
    _rate.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = context.readStore;
    final name = _name.text.trim();
    final taken = store.accounts.any(
      (a) =>
          a.id != widget.account?.id &&
          a.name.toLowerCase() == name.toLowerCase(),
    );
    final text = _opening.text.trim();
    // A balance that was not touched stays exactly as it is, even when the
    // currency has too few decimals to show all of it.
    final opening = text == _oldOpening
        ? widget.account?.openingBalance ?? 0
        : text.isEmpty
        ? 0
        : parseAmount(text, _currency);
    final foreign = _currency.code != store.currency.code;
    final rateText = foreign ? _rate.text.trim() : '';
    final rate = parseRate(rateText);
    setState(() {
      _nameError = name.isEmpty
          ? 'Give the account a name'
          : taken
          ? 'You already have an account with this name'
          : null;
      _openingError = opening == null ? 'Enter a number, like 1250.50' : null;
      _rateError = rateText.isNotEmpty && rate == null
          ? 'Enter a rate, like 329.15'
          : null;
    });
    if (_nameError != null || opening == null || _rateError != null) return;
    final navigator = Navigator.of(context);
    await store.saveAccount(
      id: widget.account?.id,
      name: name,
      icon: _icon,
      openingBalance: opening,
      separate: foreign || _separate,
      // One that is in the currency of the app follows it when that changes.
      currency: foreign ? _currency.code : null,
    );
    if (rate != null) await store.setOwnRate(_currency.code, rate);
    navigator.pop();
    // An ordinary account has no page of its own.
    if (widget.account?.separate == true && !foreign && !_separate) {
      navigator.pop();
    }
  }

  Future<void> _pickCurrency() async {
    final picked = await Navigator.push(
      context,
      MaterialPageRoute<Currency>(
        builder: (context) => Scaffold(
          appBar: AppBar(title: const Text('Currency of the account')),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: CurrencyList(
                selected: _currency,
                onPick: (c) => Navigator.pop(context, c),
              ),
            ),
          ),
        ),
      ),
    );
    if (picked == null || !mounted || picked.code == _currency.code) return;
    setState(() {
      _currency = picked;
      _rate.clear();
      _rateError = null;
    });
    // The rest of the form can be filled in meanwhile.
    unawaited(_lookUp());
  }

  Future<void> _lookUp() async {
    final store = context.readStore;
    final c = _currency;
    if (!store.liveRates || c.code == store.currency.code) return;
    setState(() => _lookingUp = c);
    try {
      await store.refreshRates(c.code);
    } finally {
      if (mounted && _lookingUp == c) setState(() => _lookingUp = null);
    }
  }

  Future<void> _archive() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final store = context.readStore;
    final account = widget.account!;
    String? moveTo;
    if (store.repeatsIn(account.id) != (0, 0)) {
      final move = await showPanel<bool>(
        context,
        title: 'Archive ${account.name}?',
        builder: (_) => _ArchiveQuestion(account),
      );
      if (move == null || !mounted) return;
      if (move) {
        moveTo = await pickAccount(
          context,
          null,
          title: 'Move to',
          except: account.id,
        );
        if (moveTo == null) return;
      }
    }
    final stays = moveTo == null
        ? 0
        : store.transfersBetween(account.id, moveTo);
    // It could offer to undo a change to a record that is locked now.
    messenger.hideCurrentSnackBar();
    await store.archiveAccount(account.id, moveTo: moveTo);
    navigator.pop();
    if (stays > 0) {
      say(
        messenger,
        '${counted(stays, 'transfer', 'transfers')} between ${account.name} '
        'and ${store.account(moveTo)?.name} stopped',
      );
    }
  }

  Future<void> _remove() async {
    final navigator = Navigator.of(context);
    final separate = widget.account!.separate;
    await context.readStore.removeAccount(widget.account!.id);
    navigator.pop();
    // The page of the account, which is gone now.
    if (separate) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final account = widget.account;
    // There is always an account that counts.
    final last =
        account != null &&
        !account.separate &&
        store.ordinaryAccounts.length == 1;
    final foreign = _currency.code != store.currency.code;
    final used = account != null && store.accountInUse(account.id);
    final records = store.records
        .where(
          (e) => e.accountId == account?.id || e.toAccountId == account?.id,
        )
        .length;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          TextField(
            controller: _name,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Name',
              counterText: '',
              errorText: _nameError,
            ),
          ),
          TextField(
            controller: _opening,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: InputDecoration(
              labelText: 'Opening balance (${_currency.symbol})',
              helperText:
                  'What it held before your first record. Use a minus '
                  'for money owed.',
              helperMaxLines: 2,
              errorText: _openingError,
            ),
          ),
          // Amounts are never converted, so this can't change later.
          if (!last && !used)
            FieldBox(
              label: 'Currency',
              text: '${_currency.name} (${_currency.symbol})',
              onTap: () => once(_pickCurrency),
            )
          else if (foreign)
            Text(
              'In ${_currency.name}. That can’t change once an account has '
              'records.',
              style: context.muted,
            ),
          // Only when no rate was found.
          if (foreign &&
              _lookingUp == null &&
              store.rateOf(_currency.code) == null) ...[
            TextField(
              controller: _rate,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText:
                    'Your rate for ${oneOf(_currency)} '
                    '(${store.currency.symbol})',
                errorText: _rateError,
              ),
            ),
            if (store.liveRates)
              Text(
                'Couldn’t look up the live rate. Leave this empty to use it '
                'once it is found.',
                style: context.muted,
              )
            else
              TextButton(
                onPressed: () => once(() async {
                  if (await askForLiveRates(context) && mounted) {
                    unawaited(_lookUp());
                  }
                }),
                child: const Text('Or look up live rates'),
              ),
          ],
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text(
              'Keep separate',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
            ),
            subtitle: Text(
              last
                  ? 'Not possible for the only account that counts.'
                  : foreign
                  ? 'Always on for an account in another currency.'
                  : 'Leave it out of the total, income, expenses, budgets and '
                        'Analytics.',
              style: context.muted,
            ),
            value: foreign || _separate,
            onChanged: last || foreign
                ? null
                : (on) => setState(() => _separate = on),
          ),
          if (account != null &&
              records > 0 &&
              (foreign || _separate) != account.separate)
            Caution(
              account.separate
                  ? 'Its ${counted(records, 'record', 'records')} will count '
                        'again, also in past months.'
                  : 'Its ${counted(records, 'record', 'records')} will no '
                        'longer count, also in past months. Money moved in or '
                        'out of it will.',
            ),
          if (account != null)
            LinkRow(
              leading: IconBadge('percent', context.colors.link),
              title: 'Interest',
              subtitle: store.interestOf(account.id)?.summary ?? 'None',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => InterestScreen(account.id),
                ),
              ),
            ),
          IconPicker(
            icons: accountIcons,
            selected: _icon,
            color: context.colors.link,
            onPick: (icon) => setState(() => _icon = icon),
          ),
          FilledButton(onPressed: () => once(_save), child: const Text('Save')),
          if (account != null && !last)
            used
                ? TextButton(
                    onPressed: () => once(_archive),
                    child: const Text('Archive and keep its records'),
                  )
                : TextButton(
                    onPressed: () => once(_remove),
                    style: TextButton.styleFrom(
                      foregroundColor: context.colors.expense,
                    ),
                    child: const Text('Remove account'),
                  ),
        ],
      ),
    );
  }
}

/// Asks what happens to what repeats in an account that is archived. Gives true
/// to move it, false to stop it, and null to leave the account as it is.
class _ArchiveQuestion extends StatelessWidget {
  const _ArchiveQuestion(this.account);

  final AccountRow account;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final (repeats, waiting) = store.repeatsIn(account.id);
    final one = repeats + waiting == 1;
    final them = one ? 'it' : 'them';
    final uses = [
      if (repeats > 0)
        counted(repeats, 'recurring transaction', 'recurring transactions'),
      if (waiting > 0)
        '${repeats > 0 ? '$waiting' : counted(waiting, 'transaction', 'transactions')} '
            'waiting for approval',
    ].join(' and ');
    // Amounts stay as they are, so the currency has to be the same.
    final canMove =
        store.currencyOf(account.id).code == store.currency.code &&
        store.ordinaryAccounts.any((a) => a.id != account.id);

    void answer(bool move) {
      if (ModalRoute.of(context)!.isCurrent) Navigator.pop(context, move);
    }

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Text(
            'Its records stay${account.separate ? '' : ' and still count'}, but '
            'nothing can change them until you use it again.',
            style: context.muted,
          ),
          Text(
            '$uses ${one ? 'uses' : 'use'} it. What should happen to $them?',
            style: context.muted,
          ),
          Panel(
            color: context.colors.bg,
            gap: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              LinkRow(
                leading: IconBadge('pause', context.colors.link),
                title: 'Stop $them',
                subtitle: 'Until you use ${account.name} again',
                onTap: () => answer(false),
              ),
              if (canMove) ...[
                const Divider(height: 1),
                LinkRow(
                  leading: IconBadge('next', context.colors.link),
                  title: 'Move $them to another account',
                  subtitle: repeats == 0
                      ? 'You can approve $them there'
                      : repeats == 1
                      ? 'It keeps adding records there'
                      : 'They keep adding records there',
                  onTap: () => answer(true),
                ),
              ],
            ],
          ),
          TextButton(
            onPressed: () => Navigator.maybePop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

/// What there is to say about an account that is locked.
class _ArchivedAccount extends StatefulWidget {
  const _ArchivedAccount(this.account);

  final AccountRow account;

  @override
  State<_ArchivedAccount> createState() => _ArchivedAccountState();
}

class _ArchivedAccountState extends State<_ArchivedAccount> with OneAtATime {
  Future<void> _use() async {
    final navigator = Navigator.of(context);
    await context.readStore.useAgain([widget.account.id]);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final id = widget.account.id;
    final (repeats, _) = store.repeatsIn(id);
    final records = store.records
        .where((e) => e.accountId == id || e.toAccountId == id)
        .length;
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          Row(
            spacing: 12,
            children: [
              IconBadge(widget.account.icon, context.colors.link),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BalanceText(
                      store.balanceOf(id),
                      style: context.amount,
                      currency: store.currencyOf(id),
                    ),
                    Text(
                      '${counted(records, 'record', 'records')}'
                      '${repeats == 0 ? '' : ', $repeats recurring'}',
                      style: context.muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Text(
            'This account is archived. Its records stay'
            '${widget.account.separate ? '' : ' and still count'}, but nothing '
            'can change them'
            '${switch (repeats) {
              0 => '',
              1 => ', and its recurring transaction has stopped',
              _ => ', and its recurring transactions have stopped',
            }}.',
            style: context.muted,
          ),
          FilledButton(
            onPressed: () => once(_use),
            child: const Text('Use this account again'),
          ),
        ],
      ),
    );
  }
}

/// A grid of icons where one is picked.
class IconPicker extends StatelessWidget {
  const IconPicker({
    super.key,
    required this.icons,
    required this.selected,
    required this.color,
    required this.onPick,
    this.selectedKey,
  });

  final List<String> icons;
  final String selected;
  final Color color;
  final ValueChanged<String> onPick;

  /// Finds the icon that is picked, to scroll to it.
  final Key? selectedKey;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final icon in icons)
        Semantics(
          key: icon == selected ? selectedKey : null,
          label: '${spokenName(icon)} icon',
          selected: icon == selected,
          button: true,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () => onPick(icon),
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  width: 2,
                  color: icon == selected
                      ? context.colors.ink
                      : Colors.transparent,
                ),
              ),
              child: IconBadge(icon, color),
            ),
          ),
        ),
    ],
  );
}
