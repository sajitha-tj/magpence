import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../domain/money.dart';
import 'home_screen.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class AccountsScreen extends StatelessWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final active = store.activeAccounts;
    final archived = store.accounts.where((a) => a.archived).toList();
    final total = active.fold(0, (sum, a) => sum + store.balanceOf(a.id));

    Widget row(AccountRow a) => LinkRow(
      leading: IconBadge(a.icon, context.colors.link),
      title: a.name,
      trailing: BalanceText(store.balanceOf(a.id), style: context.amount),
      onTap: () => editAccount(context, a),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Accounts')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Panel(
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
              ],
            ),
            const SizedBox(height: 12),
            Panel(
              gap: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              children: [for (final a in active) row(a)],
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
    );
  }
}

Future<void> editAccount(BuildContext context, AccountRow? account) =>
    showPanel<void>(
      context,
      title: account == null ? 'New account' : 'Edit account',
      builder: (_) => _AccountForm(account),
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
    final amount => editableNumber(amount, context.readStore.currency),
  };
  late final _opening = TextEditingController(text: _oldOpening);
  late String _icon = widget.account?.icon ?? 'bank';
  String? _nameError;
  String? _openingError;

  @override
  void dispose() {
    _name.dispose();
    _opening.dispose();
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
        : parseAmount(text, store.currency);
    setState(() {
      _nameError = name.isEmpty
          ? 'Give the account a name'
          : taken
          ? 'You already have an account with this name'
          : null;
      _openingError = opening == null ? 'Enter a number, like 1250.50' : null;
    });
    if (_nameError != null || opening == null) return;
    final navigator = Navigator.of(context);
    await store.saveAccount(
      id: widget.account?.id,
      name: name,
      icon: _icon,
      openingBalance: opening,
    );
    navigator.pop();
  }

  Future<void> _archive(bool archived) async {
    final navigator = Navigator.of(context);
    await context.readStore.setAccountArchived(widget.account!.id, archived);
    navigator.pop();
  }

  Future<void> _remove() async {
    final navigator = Navigator.of(context);
    await context.readStore.removeAccount(widget.account!.id);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final account = widget.account;
    final last = store.activeAccounts.length == 1;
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
              labelText: 'Opening balance (${store.currency.symbol})',
              helperText:
                  'What it held before your first record. Use a minus '
                  'for money owed.',
              helperMaxLines: 2,
              errorText: _openingError,
            ),
          ),
          IconPicker(
            icons: accountIcons,
            selected: _icon,
            color: context.colors.link,
            onPick: (icon) => setState(() => _icon = icon),
          ),
          FilledButton(onPressed: () => once(_save), child: const Text('Save')),
          if (account != null && account.archived)
            TextButton(
              onPressed: () => once(() => _archive(false)),
              child: const Text('Use this account again'),
            )
          else if (account != null && !last)
            store.accountInUse(account.id)
                ? TextButton(
                    onPressed: () => once(() => _archive(true)),
                    child: const Text('Archive and keep its records'),
                  )
                : TextButton(
                    onPressed: () => once(_remove),
                    child: const Text('Remove account'),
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
  });

  final List<String> icons;
  final String selected;
  final Color color;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 6,
    runSpacing: 6,
    children: [
      for (final icon in icons)
        Semantics(
          label: '$icon icon',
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
