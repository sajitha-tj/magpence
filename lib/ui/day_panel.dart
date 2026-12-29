import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import 'entry_view.dart';
import 'scope.dart';
import 'widgets.dart';

/// Splits [entries], which are in order of time, into one list per day.
List<List<Entry>> splitByDay(Iterable<Entry> entries) {
  final days = <List<Entry>>[];
  for (final e in entries) {
    if (days.isEmpty || !sameDay(days.last.first.when, e.when)) days.add([]);
    days.last.add(e);
  }
  return days;
}

/// The records of one day, with the date and what they come to.
class DayPanel extends StatelessWidget {
  const DayPanel(this.day, {super.key});

  final List<Entry> day;

  @override
  Widget build(BuildContext context) {
    final now = clock.now();
    final net = Totals.of(day).net;
    final date = day.first.when;
    return Panel(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
      gap: 0,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                sameDay(date, now) ? 'Today' : shortDate(date, now),
                style: context.muted,
              ),
            ),
            FitAmount(
              Text(
                '${net > 0 ? '+' : ''}'
                '${formatNumber(net, context.store.currency)}',
                style: context.muted,
              ),
            ),
          ],
        ),
        for (final e in day)
          EntryTile(e, onTap: () => openEntryView(context, e)),
      ],
    );
  }
}
