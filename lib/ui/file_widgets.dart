import 'package:material_ui/material_ui.dart';

import '../domain/period.dart';
import 'icons.dart';
import 'theme.dart';
import 'widgets.dart';

/// `28 December 2026`
String fullDate(DateTime d) => '${d.day} ${monthNames[d.month - 1]} ${d.year}';

/// `28 December 2026, 1:45 PM`, the way the phone shows the time.
String dateAndTime(BuildContext context, DateTime d) =>
    '${fullDate(d)}, ${TimeOfDay.fromDateTime(d).format(context)}';

String counted(int n, String one, String many) =>
    n == 1 ? '1 $one' : '$n $many';

/// The name of something, and its value at the other end of the line. The value
/// goes below when there is no room.
class FactLine extends StatelessWidget {
  const FactLine(this.name, this.value, {super.key, this.color});

  final String name;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 16,
      children: [
        Text(name, style: context.muted.copyWith(fontSize: 15)),
        Text(value, style: context.amount.copyWith(color: color)),
      ],
    ),
  );
}

/// Something to know before pressing the button below it.
class Caution extends StatelessWidget {
  const Caution(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 10,
      children: [
        MagIcon('info', size: 20, color: context.colors.mute),
        Expanded(child: Text(text, style: context.muted)),
      ],
    ),
  );
}
