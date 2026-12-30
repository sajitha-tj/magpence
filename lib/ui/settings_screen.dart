import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/budget.dart';
import '../domain/money.dart';
import '../domain/reminders.dart';
import 'about_screen.dart';
import 'accounts_screen.dart';
import 'app_lock_screen.dart';
import 'appearance_screen.dart';
import 'arrange_home_screen.dart';
import 'backup_screen.dart';
import 'budget_screen.dart';
import 'categories_screen.dart';
import 'currency_screen.dart';
import 'export_screen.dart';
import 'file_widgets.dart';
import 'icons.dart';
import 'recurring_screen.dart';
import 'reminders_screen.dart';
import 'scope.dart';
import 'tags_screen.dart';
import 'trash_screen.dart';
import 'widgets.dart';
import 'widgets_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    void open(Widget screen) => Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (_) => screen),
    );
    final categories = store.categories.where((c) => !c.archived).length;
    final budget = store.budget(budgetId(clock.now()));
    final reminders = Reminder.values.where(store.remindsOf).length;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
      children: [
        Text('Settings', style: context.heading),
        const SizedBox(height: 12),
        for (final group in [
          [
            LinkRow(
              leading: const MagIcon('gauge'),
              title: 'Budget and templates',
              subtitle: budget == null
                  ? 'No budget this month'
                  : '${formatMoney(budget.limit, store.currency)} this month',
              onTap: () => open(const BudgetScreen()),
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
              leading: const MagIcon('wallet'),
              title: 'Accounts',
              subtitle: counted(
                store.activeAccounts.length,
                'account',
                'accounts',
              ),
              onTap: () => open(const AccountsScreen()),
            ),
          ],
          [
            LinkRow(
              leading: const MagIcon('bag'),
              title: 'Categories',
              subtitle: counted(categories, 'category', 'categories'),
              onTap: () => open(const CategoriesScreen()),
            ),
            LinkRow(
              leading: const MagIcon('tag'),
              title: 'Tags',
              subtitle: counted(store.tags.length, 'tag', 'tags'),
              onTap: () => open(const TagsScreen()),
            ),
            LinkRow(
              leading: const MagIcon('currency'),
              title: 'Currency',
              subtitle: '${store.currency.name} (${store.currency.symbol})',
              onTap: () => open(const CurrencyScreen()),
            ),
          ],
          [
            LinkRow(
              leading: const MagIcon('palette'),
              title: 'Appearance',
              subtitle:
                  '${themeName(store.theme)}, '
                  '${brightnessNames[store.brightness]!.toLowerCase()}',
              onTap: () => open(const AppearanceScreen()),
            ),
            LinkRow(
              leading: const MagIcon('grip'),
              title: 'Arrange Home',
              subtitle: 'Choose the cards and their order',
              onTap: () => open(const ArrangeHomeScreen()),
            ),
            if (Theme.of(context).platform == TargetPlatform.android) ...[
              LinkRow(
                leading: const MagIcon('bell'),
                title: 'Reminders',
                subtitle: reminders == 0 ? 'Off' : '$reminders on',
                onTap: () => open(const RemindersScreen()),
              ),
              LinkRow(
                leading: const MagIcon('widgets'),
                title: 'Widgets',
                subtitle: 'For the home screen of your phone',
                onTap: () => open(const WidgetsScreen()),
              ),
            ],
          ],
          [
            if (Theme.of(context).platform == TargetPlatform.android)
              LinkRow(
                leading: const MagIcon('lock'),
                title: 'App lock',
                subtitle: !store.appLock
                    ? 'Off'
                    : store.lockAfter == 0
                    ? 'On, right away'
                    : 'On, after ${lockAfterNames[store.lockAfter]}',
                onTap: () => open(const AppLockScreen()),
              ),
            LinkRow(
              leading: const MagIcon('save'),
              title: 'Backup',
              subtitle: store.lastBackup == null
                  ? 'No backup yet'
                  : 'Last saved on ${fullDate(store.lastBackup!)}',
              onTap: () => open(const BackupScreen()),
            ),
            LinkRow(
              leading: const MagIcon('swap'),
              title: 'Export and import',
              subtitle: 'Excel and CSV files',
              onTap: () => open(const ExportImportScreen()),
            ),
            LinkRow(
              leading: const MagIcon('trash'),
              title: 'Trash',
              subtitle: store.trash.isEmpty
                  ? 'Deleted records stay here for $trashDays days'
                  : counted(store.trash.length, 'record', 'records'),
              onTap: () => open(const TrashScreen()),
            ),
          ],
          [
            LinkRow(
              leading: const MagIcon('info'),
              title: 'About Magpence',
              subtitle: 'Its version and licence',
              onTap: () => open(const AboutScreen()),
            ),
          ],
        ]) ...[
          Panel(
            gap: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: group,
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }
}
