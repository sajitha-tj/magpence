import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/budget.dart';
import '../domain/entry.dart';
import 'budget_card.dart';
import 'scope.dart';
import 'widgets.dart';

/// Chooses how the budget card on Home looks, with the card itself on top.
class BudgetLookScreen extends StatelessWidget {
  const BudgetLookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final now = clock.now();
    final own = store.budgetStatus(now);
    Widget choice(
      String title,
      Map<String, String> options,
      String selected,
      ValueChanged<String> onPick,
    ) => Panel(
      children: [
        Text(title, style: context.title),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(:key, :value) in options.entries)
              IntrinsicWidth(
                child: PillChoice(value, key == selected, () => onPick(key)),
              ),
          ],
        ),
      ],
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Customise the card')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text(
              own == null
                  ? 'This is how the card on Home will look, with made-up '
                        'amounts.'
                  : 'This is how the card on Home looks.',
              style: context.muted,
            ),
            const SizedBox(height: 8),
            BudgetCard(own ?? _sample(now), now),
            const SizedBox(height: 12),
            choice(
              'Focus on',
              const {'left': 'Money left', 'perDay': 'Daily spending'},
              store.budgetFigure,
              store.setBudgetFigure,
            ),
            const SizedBox(height: 12),
            choice(
              'Chart',
              const {
                'days': 'Bar per day',
                'one': 'One bar',
                'blocks': '10 bars',
              },
              store.budgetBars,
              store.setBudgetBars,
            ),
          ],
        ),
      ),
    );
  }

  /// A month that is going well, for when there is no budget yet.
  static BudgetStatus _sample(DateTime now) => BudgetStatus(
    const Budget(id: 'sample', limit: 60000000, categories: {'sample': null}),
    year: now.year,
    month: now.month,
    now: now,
    entries: [
      for (var day = 1; day <= now.day; day++)
        Entry(
          id: '$day',
          type: EntryType.expense,
          amount: const [1200, 2400, 600, 1800, 900][day % 5] * 1000,
          accountId: '',
          categoryId: 'sample',
          when: DateTime(now.year, now.month, day),
        ),
    ],
  );
}
