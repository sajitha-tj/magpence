import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/all_time.dart';
import '../domain/period.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Steps through months or years, up to this one. A tap on the name jumps to
/// any other.
class PeriodBar extends StatelessWidget {
  const PeriodBar(this.period, this.onPick, {super.key});

  final Period period;
  final ValueChanged<Period> onPick;

  @override
  Widget build(BuildContext context) {
    final current = period.contains(clock.now());
    return Row(
      children: [
        IconTap('left', 'Earlier', () => onPick(period.step(-1))),
        Expanded(
          child: Center(
            child: Tooltip(
              message: period.mode == PeriodMode.year
                  ? 'Pick a year'
                  : 'Pick a month',
              child: TextButton(
                onPressed: () async {
                  final picked = await _pickPeriod(context, period);
                  if (picked != null) onPick(picked);
                },
                child: Text(
                  period.label,
                  textAlign: TextAlign.center,
                  style: context.title.copyWith(fontSize: 18),
                ),
              ),
            ),
          ),
        ),
        IconTap(
          'right',
          'Later',
          current ? null : () => onPick(period.step(1)),
          color: current ? context.colors.line : null,
        ),
      ],
    );
  }
}

/// `Since 4 March 2024`, in the place of the arrows.
class SinceLine extends StatelessWidget {
  const SinceLine({super.key});

  @override
  Widget build(BuildContext context) {
    final first = firstDay(context.store.entries, clock.now());
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      child: Text(
        'Since ${first.day} ${monthNames[first.month - 1]} ${first.year}',
        style: context.muted,
      ),
    );
  }
}

Future<Period?> _pickPeriod(BuildContext context, Period period) =>
    showPanel<Period>(
      context,
      title: period.mode == PeriodMode.year ? 'Pick a year' : 'Pick a month',
      builder: (_) => _PeriodGrid(period),
    );

class _PeriodGrid extends StatefulWidget {
  const _PeriodGrid(this.period);

  final Period period;

  @override
  State<_PeriodGrid> createState() => _PeriodGridState();
}

class _PeriodGridState extends State<_PeriodGrid> {
  late int _year = widget.period.year;

  @override
  Widget build(BuildContext context) {
    final now = clock.now();
    final p = widget.period;
    Widget grid(List<(String, Period, bool)> choices) => Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final (label, period, selected) in choices)
          IntrinsicWidth(
            child: PillChoice(
              label,
              selected,
              () => Navigator.pop(context, period),
            ),
          ),
      ],
    );
    if (p.mode == PeriodMode.year) {
      // From the first record on, and never without the year on the screen.
      var first = p.year < now.year ? p.year : now.year;
      for (final e in context.store.entries) {
        if (e.when.year < first) first = e.when.year;
      }
      return SingleChildScrollView(
        padding: const EdgeInsets.only(top: 8),
        child: grid([
          for (var year = now.year; year >= first; year--)
            ('$year', Period(p.mode, year, p.month), year == p.year),
        ]),
      );
    }
    final last = _year < now.year ? 12 : now.month;
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          Row(
            children: [
              IconTap('left', 'Year before', () => setState(() => _year -= 1)),
              Expanded(
                child: Text(
                  '$_year',
                  textAlign: TextAlign.center,
                  style: context.title,
                ),
              ),
              IconTap(
                'right',
                'Year after',
                _year < now.year ? () => setState(() => _year += 1) : null,
                color: _year < now.year ? null : context.colors.line,
              ),
            ],
          ),
          grid([
            for (var month = 1; month <= last; month++)
              (
                monthNames[month - 1],
                Period(p.mode, _year, month),
                _year == p.year && month == p.month,
              ),
          ]),
        ],
      ),
    );
  }
}
