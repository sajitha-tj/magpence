import 'package:material_ui/material_ui.dart';

import '../domain/budget.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'budget_status.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// The red of days that went over an even share, on the strong card.
Color overBar(Palette p) => p.heroInk.computeLuminance() < 0.5
    ? const Color(0xFFC8102E)
    : const Color(0xFFFF6670);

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
    final quiet = TextStyle(fontSize: 15, color: c.heroMute);
    final small = quiet.copyWith(fontSize: 13);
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
      padding: const EdgeInsets.all(20),
      gap: 14,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Wrap(
              spacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '$month budget',
                  style: context.title.copyWith(color: c.heroInk),
                ),
                if (!s.exceeded && s.strain > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'Running low',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFFC8102E),
                      ),
                    ),
                  ),
              ],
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
            _DayBars(s, now),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text('${money(s.spent)} spent', style: small),
                Text('${money(s.budget.limit)} limit', style: small),
              ],
            ),
            Text(
              'Dashed line: ${money(s.evenShare)} a day, an even share',
              style: small,
            ),
          ],
        ),
      ],
    );
  }
}

/// A bar for each day of the month, as tall as what was spent that day. A
/// dashed line marks an even share, and days above it are red.
class _DayBars extends StatelessWidget {
  const _DayBars(this.status, this.now);

  final BudgetStatus status;
  final DateTime now;

  static const _height = 64.0;

  /// Where an even share comes to. Days past two and a half shares stop at the
  /// top, so that one large bill does not flatten all the others.
  static const _shareHeight = _height / 2.5;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = status;
    final share = s.budget.limit / s.days;
    final over = s.byDay.where((amount) => amount > share).length;
    final small = TextStyle(fontSize: 13, color: c.heroMute);
    // How many bars wide the word Today is, and a bit.
    final word = 4 * MediaQuery.textScalerOf(context).scale(1);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          '${(s.used * 100).round()}% of the budget used, '
          'day ${now.day} of ${s.days}. '
          '$over ${over == 1 ? 'day' : 'days'} went over an even share.',
      child: Column(
        spacing: 4,
        children: [
          SizedBox(
            height: _height,
            child: CustomPaint(
              foregroundPainter: _DashedLine(
                c.heroInk.withValues(alpha: 0.75),
                _height - _shareHeight,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                spacing: 3,
                children: [
                  for (final (i, amount) in s.byDay.indexed)
                    Expanded(
                      child: Container(
                        key: ValueKey('day ${i + 1}'),
                        height: (amount / share * _shareHeight).clamp(
                          4,
                          _height,
                        ),
                        decoration: BoxDecoration(
                          color: i == now.day - 1
                              ? c.gold
                              : amount == 0
                              ? c.heroInk.withValues(alpha: 0.24)
                              : amount > share
                              ? overBar(c)
                              : c.lit,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Stack(
            children: [
              if (now.day > word)
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text('1', style: small),
                ),
              Align(
                alignment: Alignment((now.day - 0.5) / s.days * 2 - 1, 0),
                child: Text('Today', style: small.copyWith(color: c.heroInk)),
              ),
              if (s.days - now.day > word)
                Align(
                  alignment: Alignment.centerRight,
                  child: Text('${s.days}', style: small),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DashedLine extends CustomPainter {
  const _DashedLine(this.color, this.top);

  final Color color;
  final double top;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5;
    for (var x = 0.0; x < size.width; x += 8) {
      final end = x + 5 < size.width ? x + 5 : size.width;
      canvas.drawLine(Offset(x, top), Offset(end, top), paint);
    }
  }

  @override
  bool shouldRepaint(_DashedLine old) => old.color != color || old.top != top;
}
