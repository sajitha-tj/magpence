import 'package:material_ui/material_ui.dart';

import '../data/phone_lock.dart';
import '../data/store.dart';
import 'app_lock.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// How many minutes the app can be left before it locks.
const lockAfterNames = {
  0: 'Right away',
  1: '1 minute',
  5: '5 minutes',
  15: '15 minutes',
};

/// Turns the lock on, and sets what it does.
class AppLockScreen extends StatefulWidget {
  const AppLockScreen({super.key});

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> with OneAtATime {
  bool _stopsScreenshots = false;

  @override
  void initState() {
    super.initState();
    hidingStopsScreenshots().then((stops) {
      if (mounted) setState(() => _stopsScreenshots = stops);
    });
  }

  Future<void> _turn(bool on) async {
    final answer = await context.readLock.turn(on: on);
    if (answer != LockAnswer.none || !on || !mounted) return;
    final yes = await confirm(
      context,
      title: 'Your phone has no screen lock',
      text:
          'App lock uses the lock of your phone. Set up a PIN, pattern, '
          'password or fingerprint there first, then turn this on.',
      action: 'Open settings',
    );
    if (yes) await openLockSettings();
  }

  Future<void> _pickTime(AppStore store) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _TimeSheet(store.lockAfter),
    );
    if (picked != null) await store.setLockAfter(picked);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    const lines = EdgeInsets.symmetric(horizontal: 16, vertical: 4);
    final after = store.lockAfter;
    return Scaffold(
      appBar: AppBar(title: const Text('App lock')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Panel(
              gap: 0,
              padding: lines,
              children: [
                SwitchRow(
                  'App lock',
                  'Uses your fingerprint, face or PIN',
                  value: store.appLock,
                  onChanged: (on) => once(() => _turn(on)),
                ),
                if (store.appLock)
                  LinkRow(
                    leading: const MagIcon('lock'),
                    title: 'Lock after',
                    subtitle: after == 0
                        ? 'Right away when you leave Magpence'
                        : '${lockAfterNames[after]} away from Magpence',
                    onTap: () => once(() => _pickTime(store)),
                  ),
              ],
            ),
            if (store.appLock) ...[
              const SizedBox(height: 16),
              Text('With the lock on', style: context.title),
              const SizedBox(height: 12),
              Panel(
                gap: 0,
                padding: lines,
                children: [
                  SwitchRow(
                    'Hide in recent apps',
                    _stopsScreenshots
                        ? 'Shows an empty card there, and stops screenshots '
                              'of Magpence'
                        : 'Shows an empty card there',
                    value: store.hideInRecents,
                    onChanged: store.setHideInRecents,
                  ),
                  SwitchRow(
                    'Hide amounts on widgets',
                    'Shows dots in place of the numbers',
                    value: store.hideOnWidgets,
                    onChanged: store.setHideOnWidgets,
                  ),
                  SwitchRow(
                    'Add without unlocking',
                    'From a quick add widget or a reminder. Shows account, '
                        'category and tag names, but no amounts.',
                    value: store.addWithoutUnlocking,
                    onChanged: store.setAddWithoutUnlocking,
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            Text(
              'The lock covers the app itself. Backup and export files can be '
              'opened without it.',
              style: context.muted,
            ),
          ],
        ),
      ),
    );
  }
}

class _TimeSheet extends StatelessWidget {
  const _TimeSheet(this.current);

  final int current;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
          child: Text(
            'Lock after',
            style: context.title.copyWith(fontSize: 18),
          ),
        ),
        for (final MapEntry(key: time, value: name) in lockAfterNames.entries)
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            selected: time == current,
            selectedTileColor: context.colors.tint,
            selectedColor: context.colors.ink,
            title: Text(
              name,
              style: TextStyle(
                fontWeight: time == current ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            trailing: time == current
                ? MagIcon('check', color: context.colors.link)
                : null,
            onTap: () => Navigator.pop(context, time),
          ),
      ],
    ),
  );
}
