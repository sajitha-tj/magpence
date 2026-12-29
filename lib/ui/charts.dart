import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../domain/all_time.dart';
import '../domain/analytics.dart';
import '../domain/budget.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

const _dash = [6.0, 4.0];

void _dashed(Canvas canvas, double y, double width, Color color) {
  final paint = Paint()
    ..color = color
    ..strokeWidth = 1.5;
  for (var x = 0.0; x < width; x += _dash[0] + _dash[1]) {
    canvas.drawLine(Offset(x, y), Offset(min(x + _dash[0], width), y), paint);
  }
}

Paint _stroke(Color color) => Paint()
  ..color = color
  ..style = PaintingStyle.stroke
  ..strokeWidth = 2
  ..strokeJoin = StrokeJoin.round
  ..strokeCap = StrokeCap.round;

/// A dot with a ring of the card's colour, so that it stands clear of lines.
void _dot(Canvas canvas, Offset at, double radius, Color color, Color ring) {
  canvas
    ..drawCircle(at, radius + 2, Paint()..color = ring)
    ..drawCircle(at, radius, Paint()..color = color);
}

/// How spending adds up over a month, against the limit.
class BudgetLine extends StatelessWidget {
  const BudgetLine(this.status, {super.key, required this.until});

  final BudgetStatus status;

  /// The last day to draw.
  final int until;

  static const _height = 120.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final s = status;
    final top = max(s.budget.limit, s.spent) * 1.1;
    final limitY = _height * (1 - s.budget.limit / top);
    final low = limitY > _height / 2;
    return Column(
      spacing: 4,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: _height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _BudgetPainter(
                    byDay: s.byDay.sublist(0, until),
                    days: s.days,
                    top: top,
                    limitY: limitY,
                    colors: c,
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: low ? null : limitY + 3,
                bottom: low ? _height - limitY + 3 : null,
                child: Text(
                  'Limit ${formatNumber(s.budget.limit, context.store.currency)}',
                  style: context.muted,
                ),
              ),
            ],
          ),
        ),
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1', style: context.muted),
              Text('${s.days}', style: context.muted),
            ],
          ),
        ),
      ],
    );
  }
}

class _BudgetPainter extends CustomPainter {
  _BudgetPainter({
    required this.byDay,
    required this.days,
    required this.top,
    required this.limitY,
    required this.colors,
  });

  final List<int> byDay;
  final int days;
  final double top;
  final double limitY;
  final Palette colors;

  @override
  void paint(Canvas canvas, Size size) {
    var spent = 0;
    final points = [Offset(0, size.height)];
    for (final (i, amount) in byDay.indexed) {
      spent += amount;
      points.add(
        Offset((i + 1) / days * size.width, size.height * (1 - spent / top)),
      );
    }
    final line = Path()..addPolygon(points, false);
    final area = Path.from(line)
      ..lineTo(points.last.dx, size.height)
      ..close();
    canvas
      ..drawPath(area, Paint()..color = colors.link.withValues(alpha: 0.12))
      ..drawLine(
        Offset(0, size.height),
        Offset(size.width, size.height),
        Paint()..color = colors.line,
      );
    _dashed(canvas, limitY, size.width, colors.mute);
    // The part above the limit is red.
    canvas
      ..save()
      ..clipRect(Rect.fromLTRB(-9, limitY, size.width + 9, size.height + 9))
      ..drawPath(line, _stroke(colors.link))
      ..restore()
      ..save()
      ..clipRect(Rect.fromLTRB(-9, -9, size.width + 9, limitY))
      ..drawPath(line, _stroke(colors.expense))
      ..restore();
    final over = points.last.dy < limitY;
    _dot(
      canvas,
      points.last,
      5,
      over ? colors.expense : colors.link,
      colors.card,
    );
  }

  @override
  bool shouldRepaint(_BudgetPainter old) => true;
}

/// The colour of a day in the calendar, for a level from 0 to 4.
Color levelColor(Palette p, int level) => Color.lerp(p.bar, p.link, level / 4)!;

/// White or near black, whichever reads better on [fill].
Color inkOn(Color fill) {
  final light = fill.computeLuminance();
  const dark = Color(0xFF0D0F12);
  final onDark = (light + 0.05) / (dark.computeLuminance() + 0.05);
  final onWhite = 1.05 / (light + 0.05);
  return onDark > onWhite ? dark : Colors.white;
}

/// A month of days, each in a stronger colour the more was spent on it.
class DayCalendar extends StatelessWidget {
  const DayCalendar(
    this.days, {
    super.key,
    required this.month,
    required this.now,
    required this.picked,
    required this.onPick,
  });

  /// What was spent on each day.
  final List<int> days;
  final DateTime month;
  final DateTime now;
  final int? picked;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    final levels = dayLevels(days);
    final before = DateTime(month.year, month.month).weekday - 1;
    final cells = [
      for (var i = 0; i < before; i++) const SizedBox(),
      for (var day = 1; day <= days.length; day++)
        _day(context, day, levels[day - 1]),
    ];
    while (cells.length % 7 != 0) {
      cells.add(const SizedBox());
    }
    return Column(
      spacing: 4,
      children: [
        ExcludeSemantics(
          child: Row(
            children: [
              for (final name in dayNames)
                Expanded(
                  child: Text(
                    name[0],
                    textAlign: TextAlign.center,
                    style: context.muted,
                  ),
                ),
            ],
          ),
        ),
        for (var i = 0; i < cells.length; i += 7)
          Row(
            spacing: 4,
            children: [
              for (final cell in cells.sublist(i, i + 7)) Expanded(child: cell),
            ],
          ),
      ],
    );
  }

  Widget _day(BuildContext context, int day, int level) {
    final c = context.colors;
    final date = DateTime(month.year, month.month, day);
    final toCome = date.isAfter(now) && days[day - 1] == 0;
    final fill = levelColor(c, level);
    final spent = days[day - 1] == 0
        ? 'nothing spent'
        : '${formatMoney(days[day - 1], context.store.currency)} spent';
    return Semantics(
      container: true,
      button: !toCome,
      selected: day == picked,
      label: toCome ? longDate(date) : '${longDate(date)}, $spent',
      excludeSemantics: true,
      onTap: toCome ? null : () => onPick(day),
      child: Material(
        key: ValueKey('day $day'),
        color: fill,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(9),
          side: day == picked
              ? BorderSide(
                  color: c.ink,
                  width: 2,
                  strokeAlign: BorderSide.strokeAlignOutside,
                )
              : BorderSide.none,
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(9),
          ),
          onTap: toCome ? null : () => onPick(day),
          child: Container(
            height: 38,
            alignment: Alignment.center,
            padding: const EdgeInsets.all(2),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '$day',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: toCome
                      ? c.mute
                      : level == 0
                      ? c.ink
                      : inkOn(fill),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// `Less ▪▪▪▪▪ More`, for the colours of the calendar.
class LevelLegend extends StatelessWidget {
  const LevelLegend({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    container: true,
    excludeSemantics: true,
    label: 'A stronger colour is a more expensive day',
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          Text('Less', style: context.muted),
          const SizedBox(),
          for (var level = 0; level <= 4; level++)
            Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: levelColor(context.colors, level),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          const SizedBox(),
          Text('More', style: context.muted),
        ],
      ),
    ),
  );
}

/// Income above and expenses below, for each month of a year.
class MonthBars extends StatelessWidget {
  const MonthBars(
    this.months, {
    super.key,
    required this.strong,
    required this.picked,
    required this.onPick,
  });

  final List<Totals> months;

  /// The month whose name stands out, from 0, if it is in this year.
  final int? strong;
  final int? picked;
  final ValueChanged<int> onPick;

  static const _side = 64.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = context.store.currency;
    final highest = max(
      1,
      months.fold(0, (m, t) => max(m, max(t.income, t.expense))),
    );
    Widget bar(int amount, Color color, {required bool up}) {
      const round = Radius.circular(4);
      return Container(
        height: _side,
        alignment: up ? Alignment.bottomCenter : Alignment.topCenter,
        child: Container(
          height: amount == 0 ? 0 : max(2, amount / highest * _side),
          constraints: const BoxConstraints(maxWidth: 14),
          decoration: BoxDecoration(
            color: color,
            borderRadius: up
                ? const BorderRadius.vertical(top: round)
                : const BorderRadius.vertical(bottom: round),
          ),
        ),
      );
    }

    return Row(
      children: [
        for (final (i, t) in months.indexed)
          Expanded(
            child: Semantics(
              container: true,
              button: true,
              selected: i == picked,
              excludeSemantics: true,
              label:
                  '${monthNames[i]}, income '
                  '${formatMoney(t.income, currency)}, expenses '
                  '${formatMoney(t.expense, currency)}',
              onTap: () => onPick(i),
              child: Material(
                key: ValueKey('month $i'),
                color: i == picked ? c.bar : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => onPick(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 6,
                      horizontal: 3,
                    ),
                    child: Column(
                      children: [
                        bar(t.income, c.incomeBar, up: true),
                        const SizedBox(height: 2),
                        bar(t.expense, c.expenseBar, up: false),
                        const SizedBox(height: 4),
                        MonthInitial(i, strong: i == strong),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// `J` for January, under a chart. [month] counts from 0.
class MonthInitial extends StatelessWidget {
  const MonthInitial(this.month, {super.key, required this.strong});

  final int month;
  final bool strong;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(
      monthNames[month][0],
      style: strong
          ? context.muted.copyWith(
              color: context.colors.ink,
              fontWeight: FontWeight.w700,
            )
          : context.muted,
    ),
  );
}

/// A small square of colour and what it stands for.
class ColorKey extends StatelessWidget {
  const ColorKey(this.color, this.label, {super.key});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    spacing: 6,
    children: [
      Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(3),
        ),
      ),
      Text(label, style: context.muted),
    ],
  );
}

/// One category, or all spending, over twelve months, with a dashed line for the average.
class TrendLine extends StatelessWidget {
  const TrendLine(this.trend, {super.key});

  final Trend trend;

  @override
  Widget build(BuildContext context) {
    final currency = context.store.currency;
    final t = trend;
    return Semantics(
      container: true,
      excludeSemantics: true,
      label: [
        for (var i = t.from; i < t.until; i++)
          '${monthNames[t.month(i).month - 1]} '
              '${formatMoney(t.amounts[i], currency)}',
      ].join(', '),
      child: Column(
        spacing: 4,
        children: [
          SizedBox(
            height: 124,
            width: double.infinity,
            child: CustomPaint(
              painter: _TrendPainter(
                t,
                colors: context.colors,
                label: (amount) => formatNumber(amount, currency),
                style: context.muted.copyWith(
                  color: context.colors.ink,
                  fontWeight: FontWeight.w600,
                ),
                scaler: MediaQuery.textScalerOf(context),
              ),
            ),
          ),
          Row(
            children: [
              for (var i = 0; i < 12; i++)
                Expanded(
                  child: Center(
                    child: MonthInitial(
                      t.month(i).month - 1,
                      strong: i == t.until - 1,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter(
    this.trend, {
    required this.colors,
    required this.label,
    required this.style,
    required this.scaler,
  });

  final Trend trend;
  final Palette colors;
  final String Function(int) label;
  final TextStyle style;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    final amounts = trend.amounts;
    final highest = max(1, amounts.reduce(max));
    var peak = trend.from;
    for (var i = trend.from; i < trend.until; i++) {
      if (amounts[i] > amounts[peak]) peak = i;
    }
    final text = TextPainter(
      text: TextSpan(text: label(amounts[peak]), style: style),
      textDirection: TextDirection.ltr,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    // The highest month has its amount above it.
    final above = text.height + 8;
    double y(num amount) =>
        size.height - amount / highest * (size.height - above);
    Offset at(int i) => Offset((i + 0.5) / 12 * size.width, y(amounts[i]));

    canvas.drawLine(
      Offset(0, size.height),
      Offset(size.width, size.height),
      Paint()..color = colors.line,
    );
    _dashed(canvas, y(trend.average), size.width, colors.mute);
    final points = [for (var i = trend.from; i < trend.until; i++) at(i)];
    canvas.drawPath(Path()..addPolygon(points, false), _stroke(colors.link));
    if (amounts[peak] > 0) {
      _dot(canvas, at(peak), 4, colors.link, colors.card);
      final x = (at(peak).dx - text.width / 2)
          .clamp(0.0, max(0.0, size.width - text.width))
          .toDouble();
      text.paint(canvas, Offset(x, at(peak).dy - above));
    }
    _dot(canvas, points.last, 5, colors.link, colors.card);
    text.dispose();
  }

  @override
  bool shouldRepaint(_TrendPainter old) => true;
}

/// All the money there was, from the first record until now.
class MoneyLine extends StatelessWidget {
  const MoneyLine(this.money, {super.key});

  final MoneyOverTime money;

  @override
  Widget build(BuildContext context) {
    final currency = context.store.currency;
    final scaler = MediaQuery.textScalerOf(context);
    return Semantics(
      container: true,
      excludeSemantics: true,
      label:
          'From ${formatMoney(money.amounts.first, currency)} to '
          '${formatMoney(money.amounts.last, currency)}',
      child: SizedBox(
        height: 106 + scaler.scale(20),
        width: double.infinity,
        child: CustomPaint(
          painter: _MoneyPainter(
            money,
            colors: context.colors,
            style: context.muted.copyWith(fontSize: 13),
            scaler: scaler,
          ),
        ),
      ),
    );
  }
}

class _MoneyPainter extends CustomPainter {
  _MoneyPainter(
    this.money, {
    required this.colors,
    required this.style,
    required this.scaler,
  });

  final MoneyOverTime money;
  final Palette colors;
  final TextStyle style;
  final TextScaler scaler;

  @override
  void paint(Canvas canvas, Size size) {
    // Room for the dot at the end, and for the names below.
    const edge = 7.0;
    final bottom = size.height - scaler.scale(20) - 6;
    final amounts = money.amounts;
    final low = min(0, amounts.reduce(min));
    // Never zero, and never the same as the lowest.
    final high = max(max(1, low + 1), amounts.reduce(max));
    double x(int i) =>
        edge + i / (amounts.length - 1) * (size.width - 2 * edge);
    double y(int amount) =>
        bottom - (amount - low) / (high - low) * (bottom - edge);
    final points = [
      for (final (i, amount) in amounts.indexed) Offset(x(i), y(amount)),
    ];
    final line = Path()..addPolygon(points, false);
    final area = Path.from(line)
      ..lineTo(points.last.dx, y(0))
      ..lineTo(points.first.dx, y(0))
      ..close();
    canvas
      ..drawPath(area, Paint()..color = colors.link.withValues(alpha: 0.12))
      ..drawLine(
        Offset(0, y(0)),
        Offset(size.width, y(0)),
        Paint()..color = colors.line,
      )
      ..drawPath(line, _stroke(colors.link));
    _dot(canvas, points.last, 5, colors.link, colors.card);

    // From the end back, leaving out names that don't fit.
    var free = size.width;
    for (final (i, name) in money.marks.reversed) {
      final text = TextPainter(
        text: TextSpan(text: name, style: style),
        textDirection: TextDirection.ltr,
        textScaler: scaler,
        maxLines: 1,
      )..layout();
      final left = (x(i) - text.width / 2)
          .clamp(0.0, max(0.0, size.width - text.width))
          .toDouble();
      if (left + text.width <= free) {
        text.paint(canvas, Offset(left, bottom + 6));
        free = left - 8;
      }
      text.dispose();
    }
  }

  @override
  bool shouldRepaint(_MoneyPainter old) => true;
}

/// A bar for each month from January to December. The highest one stands out.
class UsualBars extends StatelessWidget {
  const UsualBars(
    this.months, {
    super.key,
    required this.picked,
    required this.onPick,
  });

  final UsualMonths months;
  final int? picked;
  final ValueChanged<int> onPick;

  static const _height = 100.0;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final currency = context.store.currency;
    final top = months.highest;
    final highest = top == null ? 1 : months.averages[top];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (top != null)
          // Above its bar, or as near as the edges allow.
          Align(
            alignment: Alignment(top / 5.5 - 1, 0),
            child: FitAmount(
              Text(
                formatNumber(roundAverage(highest), currency),
                style: context.muted.copyWith(
                  color: c.ink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        Row(
          children: [
            for (final (i, amount) in months.averages.indexed)
              Expanded(
                child: Semantics(
                  container: true,
                  button: true,
                  selected: i == picked,
                  excludeSemantics: true,
                  label:
                      '${monthNames[i]}, '
                      '${months.years[i] == 0 ? 'no records' : formatMoney(roundAverage(amount), currency)}',
                  onTap: () => onPick(i),
                  child: Material(
                    key: ValueKey('usual $i'),
                    color: i == picked ? c.bar : Colors.transparent,
                    borderRadius: BorderRadius.circular(8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => onPick(i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 3,
                        ),
                        child: Column(
                          spacing: 4,
                          children: [
                            Container(
                              height: _height,
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                height: amount == 0
                                    ? 0
                                    : max(2, amount / highest * _height),
                                constraints: const BoxConstraints(maxWidth: 18),
                                decoration: BoxDecoration(
                                  color: i == top
                                      ? c.link
                                      : Color.lerp(c.card, c.link, 0.45),
                                  borderRadius: const BorderRadius.vertical(
                                    top: Radius.circular(4),
                                  ),
                                ),
                              ),
                            ),
                            MonthInitial(i, strong: i == top),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}
