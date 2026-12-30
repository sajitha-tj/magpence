import 'package:material_ui/material_ui.dart';

import '../domain/budget.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// The red of days that went over an even share, on the strong card.
Color overBar(Palette p) => p.heroInk.computeLuminance() < 0.5
    ? const Color(0xFFC8102E)
    : const Color(0xFFFF6670);

/// What is left of this month's budget, and how much that is per day.
class BudgetCard extends StatelessWidget {
  const BudgetCard(this.status, this.now, {super.key, this.onOpen});

  final BudgetStatus status;
  final DateTime now;

  /// Opens the budget. Without it the card has no Edit button.
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = status;
    final currency = context.store.currency;
    String money(int amount) => formatMoney(amount, currency);
    final month = monthNames[now.month - 1];
    final quiet = TextStyle(fontSize: 15, color: c.heroMute);
    final small = quiet.copyWith(fontSize: 13);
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
            if (onOpen != null)
              TextButton(
                onPressed: onOpen,
                // Ends in line with the amounts below it.
                style: TextButton.styleFrom(
                  foregroundColor: c.heroInk,
                  padding: const EdgeInsets.only(left: 12),
                  alignment: Alignment.centerRight,
                ),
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
                  _Figure(money(-s.left), color: c.expense),
                ],
              ),
            ),
          )
        else
          _Amounts(s),
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            switch (context.store.budgetBars) {
              'one' => _OneBar(s, now),
              'blocks' => _Blocks(s),
              _ => _DayBars(s, now),
            },
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              spacing: 12,
              children: [
                Text('${money(s.spent)} spent', style: small),
                Text('${money(s.budget.limit)} limit', style: small),
              ],
            ),
            if (context.store.budgetBars == 'days')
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

/// An amount in large type, which shrinks when it does not fit.
class _Figure extends StatelessWidget {
  const _Figure(this.text, {required this.color, this.after});

  final String text;
  final Color color;

  /// Said after the amount, in smaller type.
  final String? after;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text.rich(
      TextSpan(
        text: text,
        children: [
          if (after != null)
            TextSpan(
              text: ' $after',
              style: const TextStyle(fontSize: 20, letterSpacing: 0),
            ),
        ],
      ),
      style: TextStyle(
        fontSize: 42,
        height: 1.1,
        fontWeight: FontWeight.w700,
        letterSpacing: -1.2,
        color: color,
      ),
    ),
  );
}

/// The colour of the amount per day. Gold, where it can be read.
Color perDayColor(Palette p) =>
    p.heroInk.computeLuminance() < 0.5 ? p.heroInk : p.gold;

/// What is left, and what is safe to spend per day.
class _Amounts extends StatelessWidget {
  const _Amounts(this.status);

  final BudgetStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = status;
    final currency = context.store.currency;
    final left = formatMoney(s.left, currency);
    final perDay = formatMoney(s.perDay, currency);
    final last = s.daysLeft == 1;
    final quiet = TextStyle(fontSize: 15, height: 1.4, color: c.heroMute);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (context.store.budgetFigure == 'perDay') ...[
          _Figure(perDay, color: c.heroInk),
          Text(
            last
                ? 'left for today'
                : 'a day for the next ${s.daysLeft} days, $left left',
            style: quiet,
          ),
        ] else ...[
          _Figure(left, color: c.heroInk, after: 'left'),
          Text.rich(
            TextSpan(
              text: 'Safe to spend ',
              children: [
                TextSpan(
                  text: perDay,
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                    color: perDayColor(c),
                  ),
                ),
                TextSpan(
                  text: last ? ' today' : '/day for next ${s.daysLeft} days',
                ),
              ],
            ),
            style: quiet,
          ),
        ],
        if (s.bills > 0)
          Text(
            'after ${formatMoney(s.bills, currency)} for bills to come',
            style: quiet,
          ),
      ],
    );
  }
}

/// Blue while there is enough, gold when it runs low, and red past the limit.
Color _barColor(Palette p, BudgetStatus s) => s.exceeded
    ? overBar(p)
    : s.strain > 0
    ? p.gold
    : p.lit;

/// One bar that fills with spending, and a mark for how far the month is.
class _OneBar extends StatelessWidget {
  const _OneBar(this.status, this.now);

  final BudgetStatus status;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = status;
    final month = now.day / s.days;
    final used = '${(s.used * 100).round()}% used';
    final gone = '${(month * 100).round()}% of the month gone';
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: '$used, $gone',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 4,
        children: [
          SizedBox(
            height: 26,
            child: Stack(
              alignment: Alignment.center,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(7),
                  child: Container(
                    height: 14,
                    color: c.heroInk.withValues(alpha: 0.24),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      key: const ValueKey('used'),
                      widthFactor: s.used.clamp(0, 1).toDouble(),
                      heightFactor: 1,
                      child: ColoredBox(color: _barColor(c, s)),
                    ),
                  ),
                ),
                Align(
                  alignment: Alignment(month * 2 - 1, 0),
                  child: Container(
                    width: 7,
                    decoration: BoxDecoration(
                      color: c.heroInk,
                      border: Border.symmetric(
                        vertical: BorderSide(color: c.hero, width: 2),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Align(
            alignment: Alignment(month * 2 - 1, 0),
            child: Text(
              'Today',
              style: TextStyle(fontSize: 13, color: c.heroInk),
            ),
          ),
          Text(
            '$used, $gone',
            style: TextStyle(fontSize: 13, color: c.heroMute),
          ),
        ],
      ),
    );
  }
}

/// Ten blocks, each a tenth of the budget.
class _Blocks extends StatelessWidget {
  const _Blocks(this.status);

  final BudgetStatus status;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = status;
    // All ten only when all of it is used, and none only when none is.
    final lit = s.used >= 1
        ? 10
        : (s.used * 10).round().clamp(s.spent > 0 ? 1 : 0, 9);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 6,
      children: [
        Row(
          spacing: 5,
          children: [
            for (var i = 0; i < 10; i++)
              Expanded(
                child: Container(
                  key: ValueKey('block ${i + 1}'),
                  height: 14,
                  decoration: BoxDecoration(
                    color: i < lit
                        ? _barColor(c, s)
                        : c.heroInk.withValues(alpha: 0.24),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
          ],
        ),
        Text(
          '${(s.used * 100).round()}% of the budget used',
          style: TextStyle(fontSize: 13, color: c.heroMute),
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
