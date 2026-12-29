import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../domain/budget.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'budget_status.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// A red glow in the top right corner of the strong card. [strength] runs from
/// 0 to 1, where 1 is for a budget that is exceeded.
RadialGradient glowOf(Palette p, double strength) => RadialGradient(
  center: Alignment.topRight,
  // A share of the card's shorter side.
  radius: 0.4 + 1.2 * strength,
  colors: [Color.lerp(p.hero, _glowRed(p), strength)!, p.hero],
);

/// The red that the words on the strong card can be read on.
Color _glowRed(Palette p) => p.heroInk.computeLuminance() < 0.5
    ? const Color(0xFFFF5A4F)
    : const Color(0xFFDC1636);

/// What is left of this month's budget, and how much that is per day.
class BudgetCard extends StatelessWidget {
  const BudgetCard(this.status, this.now, {super.key, required this.onOpen});

  final BudgetStatus status;
  final DateTime now;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = status;
    final currency = context.store.currency;
    String money(int amount) => formatMoney(amount, currency);
    final month = monthNames[now.month - 1];
    // A weak glow looks brown on black, so it grows fast at first.
    final glow = s.exceeded ? 1.0 : 0.85 * sqrt(s.strain);
    final quiet = TextStyle(
      fontSize: 15,
      // Stronger where the glow reaches it.
      color: Color.lerp(c.heroMute, c.heroInk, 0.7 * glow),
    );
    final small = quiet.copyWith(fontSize: 13);
    final usedBars = (s.used.clamp(0, 1) * s.days).round();
    Widget figure(int amount, Color color) => FittedBox(
      fit: BoxFit.scaleDown,
      child: Text(
        money(amount),
        style: TextStyle(
          fontSize: 42,
          height: 1.1,
          fontWeight: FontWeight.w700,
          letterSpacing: -1.2,
          color: color,
        ),
      ),
    );
    return Panel(
      color: c.hero,
      gradient: glow == 0 ? null : glowOf(c, glow),
      padding: const EdgeInsets.all(20),
      gap: 14,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '$month budget',
              style: context.title.copyWith(color: c.heroInk),
            ),
            TextButton(
              onPressed: onOpen,
              style: TextButton.styleFrom(foregroundColor: c.heroInk),
              child: const Text('Edit'),
            ),
          ],
        ),
        if (s.exceeded)
          // On a card of its own, where red is easy to read in every theme.
          DecoratedBox(
            decoration: BoxDecoration(
              color: c.card,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Exceeded by',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: c.expense,
                    ),
                  ),
                  figure(-s.left, c.expense),
                ],
              ),
            ),
          )
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              figure(s.perDay, c.heroInk),
              Text(
                s.daysLeft == 1
                    ? 'left for today'
                    : 'a day ${daysAhead(s.daysLeft)}, '
                          '${money(s.left)} left',
                style: quiet,
              ),
              if (s.bills > 0)
                Text('after ${money(s.bills)} for bills to come', style: quiet),
            ],
          ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Semantics(
              container: true,
              label:
                  '${(s.used * 100).round()}% of the budget used, '
                  'day ${now.day} of ${s.days}',
              child: SizedBox(
                height: 34,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  spacing: 3,
                  children: [
                    for (var i = 0; i < s.days; i++)
                      Expanded(
                        child: Container(
                          height: i == now.day - 1 ? 34 : 20,
                          decoration: BoxDecoration(
                            color: i == now.day - 1
                                ? c.gold
                                : i < usedBars
                                ? c.lit
                                : c.heroInk.withValues(alpha: 0.24),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text('${money(s.spent)} spent', style: small),
                Text('${money(s.budget.limit)} limit', style: small),
              ],
            ),
            Text(
              'Lit bars show budget used. The tall bar is today.',
              style: small,
            ),
          ],
        ),
      ],
    );
  }
}
