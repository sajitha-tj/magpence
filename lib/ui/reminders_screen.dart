import 'package:material_ui/material_ui.dart';

import '../data/phone_reminders.dart';
import '../data/store.dart';
import '../domain/reminders.dart';
import 'icons.dart';
import 'pickers.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// `9:00 AM`, the way the phone shows the time.
String timeText(BuildContext context, int minutes) =>
    TimeOfDay(hour: minutes ~/ 60, minute: minutes % 60).format(context);

/// Turns each reminder on or off, and sets when it comes.
class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends State<RemindersScreen> with OneAtATime {
  /// Whether the phone lets notifications through. Not known at first.
  bool? _allowed;
  late final AppLifecycleListener _opened;

  @override
  void initState() {
    super.initState();
    // It can have been changed in the settings of the phone.
    _opened = AppLifecycleListener(onResume: _check);
    _check();
  }

  @override
  void dispose() {
    _opened.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    final allowed = await canRemind();
    if (mounted) setState(() => _allowed = allowed);
  }

  Future<void> _turn(AppStore store, Reminder r, bool on) async {
    final isFirst = !Reminder.values.any(store.remindsOf);
    await store.setReminder(r, on);
    if (on && isFirst) await askToRemind();
    await _check();
  }

  Future<void> _pickTime(AppStore store, Reminder r) async {
    final now = store.reminderTime(r);
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: now ~/ 60, minute: now % 60),
    );
    if (t != null) await store.setReminderTime(r, t.hour * 60 + t.minute);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Reminders')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            if (_allowed == false && Reminder.values.any(store.remindsOf)) ...[
              _blocked(context),
              const SizedBox(height: 12),
            ],
            for (final r in Reminder.values) ...[
              _card(store, r),
              const SizedBox(height: 12),
            ],
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              children: [
                SwitchRow(
                  'Hide amounts',
                  'Leaves out the numbers. Names such as Rent still show.',
                  value: store.hideInReminders,
                  onChanged: store.setHideInReminders,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _blocked(BuildContext context) => Panel(
    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
    children: [
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          MagIcon('info', color: context.colors.gold),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Notifications are turned off',
                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                ),
                Text(
                  'Your phone doesn’t let Magpence send any, so no reminder '
                  'can reach you.',
                  style: context.muted,
                ),
                TextButton(
                  onPressed: openReminderSettings,
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    minimumSize: const Size(48, 48),
                    alignment: Alignment.centerLeft,
                  ),
                  child: const Text('Open phone settings'),
                ),
              ],
            ),
          ),
        ],
      ),
    ],
  );

  Widget _card(AppStore store, Reminder r) {
    final (icon, title, about) = switch (r) {
      Reminder.day => (
        'edit',
        'Record your day',
        'Only on days with nothing added yet',
      ),
      Reminder.bills => (
        'date',
        'Upcoming bills',
        'Before a recurring bill is due',
      ),
      Reminder.waiting => (
        'check',
        'Waiting for approval',
        'When a record needs your yes',
      ),
      Reminder.backup => (
        'save',
        'Backup',
        'When the last one is over $backupAge days old',
      ),
    };
    final isOn = store.remindsOf(r);
    return Panel(
      gap: 0,
      padding: EdgeInsets.fromLTRB(16, 4, 16, isOn ? 16 : 4),
      children: [
        SwitchRow(
          title,
          about,
          icon: icon,
          value: isOn,
          onChanged: (on) => once(() => _turn(store, r, on)),
        ),
        if (isOn)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              spacing: 8,
              children: [
                Expanded(
                  child: FieldBox(
                    label: 'Time',
                    text: timeText(context, store.reminderTime(r)),
                    onTap: () => once(() => _pickTime(store, r)),
                  ),
                ),
                if (r == Reminder.day)
                  Expanded(
                    child: FieldBox(
                      label: 'Days',
                      text: describeDays(store.reminderDays),
                      onTap: () => pickDays(
                        context,
                        store.reminderDays,
                        onChanged: store.setReminderDays,
                      ),
                    ),
                  ),
                if (r == Reminder.bills)
                  Expanded(
                    child: FieldBox(
                      label: 'When',
                      text: describeBefore(store.remindBefore),
                      onTap: () => once(() async {
                        final days = await pickDaysBefore(
                          context,
                          store.remindBefore,
                        );
                        if (days != null) await store.setRemindBefore(days);
                      }),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
