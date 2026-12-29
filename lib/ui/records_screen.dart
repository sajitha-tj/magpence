import 'package:material_ui/material_ui.dart';

import '../domain/entry.dart';
import 'day_panel.dart';
import 'scope.dart';
import 'widgets.dart';

/// The records behind one number, day by day.
class RecordsScreen extends StatelessWidget {
  const RecordsScreen(this.title, this.test, {super.key});

  final String title;
  final bool Function(Entry) test;

  @override
  Widget build(BuildContext context) {
    final days = splitByDay(context.store.entries.where(test));
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: days.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [EmptyNote('No records', 'There are none left.')],
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                itemCount: days.length,
                separatorBuilder: (_, _) => const SizedBox(height: 12),
                itemBuilder: (_, i) => DayPanel(days[i]),
              ),
      ),
    );
  }
}
