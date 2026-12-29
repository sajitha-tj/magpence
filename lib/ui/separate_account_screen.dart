import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/money.dart';
import '../domain/period.dart';
import 'accounts_screen.dart';
import 'currency_screen.dart';
import 'day_panel.dart';
import 'entry_screen.dart';
import 'entry_view.dart';
import 'move_screen.dart';
import 'rate_widgets.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// An account that is kept separate, with its own records.
class SeparateAccountScreen extends StatelessWidget {
  const SeparateAccountScreen(this.id, {super.key});

  final String id;

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final account = store.account(id);
    // Just removed.
    if (account == null) return const Scaffold();
    final c = context.colors;
    final currency = store.currencyOf(id);
    final foreign = currency.code != store.currency.code;
    final worth = aboutWorth(store, id);
    final days = splitByDay(
      store.records.where((e) => e.accountId == id || e.toAccountId == id),
    );
    final heroMute = TextStyle(color: c.heroMute, fontSize: 13);
    final top = [
      Panel(
        color: c.hero,
        padding: const EdgeInsets.all(20),
        gap: 4,
        children: [
          Text('Balance', style: TextStyle(color: c.heroMute)),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              formatMoney(store.balanceOf(id), currency),
              style: TextStyle(
                fontSize: 38,
                fontWeight: FontWeight.w700,
                letterSpacing: -1.1,
                color: c.heroInk,
              ),
            ),
          ),
          if (foreign)
            InkWell(
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const CurrencyScreen()),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Text(
                  '${worth == null ? '' : '$worth\n'}'
                  '${rateLine(store, currency)}',
                  style: heroMute,
                ),
              ),
            ),
        ],
      ),
      if (!account.archived)
        Row(
          spacing: 8,
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => openMoveScreen(context, from: id),
                child: const Text('Move money'),
              ),
            ),
            Expanded(
              child: OutlinedButton(
                onPressed: () => openEntryScreen(context, account: id),
                child: const Text('Add record'),
              ),
            ),
          ],
        ),
      Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Text('Records', style: context.title),
      ),
      if (days.isEmpty)
        const EmptyNote(
          'No records yet',
          'They are shown only here, and don’t count in Home, budgets or '
              'Analytics.',
          icon: 'coins',
        ),
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(account.name),
        actions: [
          IconTap('edit', 'Edit account', () => editAccount(context, account)),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: top.length + days.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (_, i) {
            if (i < top.length) return top[i];
            final day = days[i - top.length];
            final date = day.first.when;
            final now = clock.now();
            return Panel(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
              gap: 0,
              children: [
                Text(
                  sameDay(date, now) ? 'Today' : shortDate(date, now),
                  style: context.muted,
                ),
                for (final e in day)
                  EntryTile(
                    e,
                    seenFrom: id,
                    onTap: () => openEntryView(context, e),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
