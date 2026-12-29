import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/budget.dart';
import '../domain/money.dart';
import 'accounts_screen.dart';
import 'arrange_home_screen.dart';
import 'budget_screen.dart';
import 'categories_screen.dart';
import 'currency_screen.dart';
import 'icons.dart';
import 'recurring_screen.dart';
import 'scope.dart';
import 'tags_screen.dart';
import 'theme.dart';
import 'trash_screen.dart';
import 'widgets.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    String count(int n, String one, String many) =>
        n == 1 ? '1 $one' : '$n $many';
    final categories = store.categories.where((c) => !c.archived).length;
    final budget = store.budget(budgetId(clock.now()));
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
      children: [
        Text('Settings', style: context.heading),
        const SizedBox(height: 12),
        Panel(
          gap: 0,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          children: [
            LinkRow(
              leading: const MagIcon('gauge'),
              title: 'Budget and templates',
              subtitle: budget == null
                  ? 'No budget this month'
                  : '${formatMoney(budget.limit, store.currency)} this month',
              onTap: () => open(const BudgetScreen()),
            ),
            LinkRow(
              leading: const MagIcon('wallet'),
              title: 'Accounts',
              subtitle: count(
                store.activeAccounts.length,
                'account',
                'accounts',
              ),
              onTap: () => open(const AccountsScreen()),
            ),
            LinkRow(
              leading: const MagIcon('grip'),
              title: 'Arrange Home',
              subtitle: 'Choose the cards and their order',
              onTap: () => open(const ArrangeHomeScreen()),
            ),
            LinkRow(
              leading: const MagIcon('repeat'),
              title: 'Recurring',
              subtitle: store.recurring.isEmpty
                  ? 'Rent, bills and salary that repeat'
                  : '${store.recurring.length} repeating',
              onTap: () => open(const RecurringScreen()),
            ),
            LinkRow(
              leading: const MagIcon('bag'),
              title: 'Categories',
              subtitle: count(categories, 'category', 'categories'),
              onTap: () => open(const CategoriesScreen()),
            ),
            LinkRow(
              leading: const MagIcon('tag'),
              title: 'Tags',
              subtitle: count(store.tags.length, 'tag', 'tags'),
              onTap: () => open(const TagsScreen()),
            ),
            LinkRow(
              leading: const MagIcon('currency'),
              title: 'Currency',
              subtitle: '${store.currency.name} (${store.currency.symbol})',
              onTap: () => open(const CurrencyScreen()),
            ),
            LinkRow(
              leading: const MagIcon('trash'),
              title: 'Trash',
              subtitle: store.trash.isEmpty
                  ? 'Deleted records stay here for $trashDays days'
                  : count(store.trash.length, 'record', 'records'),
              onTap: () => open(const TrashScreen()),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          children: [
            Text('Colour theme', style: context.title),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final name in palettes.keys)
                  IntrinsicWidth(
                    child: PillChoice(
                      name[0].toUpperCase() + name.substring(1),
                      store.theme == name,
                      () => store.setTheme(name),
                    ),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        Panel(
          children: [
            Text('Light or dark', style: context.title),
            Segmented(
              options: const {
                'system': 'Same as phone',
                'light': 'Light',
                'dark': 'Dark',
              },
              selected: store.brightness,
              onPick: store.setBrightness,
            ),
          ],
        ),
      ],
    );
  }
}
