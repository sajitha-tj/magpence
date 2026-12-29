import 'dart:convert';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/backup.dart';
import '../data/files.dart';
import '../data/record_files.dart';
import '../data/store.dart';
import 'analytics_screen.dart' show overspentCard, overspentInk;
import 'file_widgets.dart';
import 'icons.dart';
import 'scope.dart';
import 'widgets.dart';

/// Saves everything to one file, and brings it back from one.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> with OneAtATime {
  List<KeptFile> _kept = const [];

  @override
  void initState() {
    super.initState();
    _findKept();
  }

  Future<void> _findKept() async {
    final kept = await keptFiles();
    if (mounted) setState(() => _kept = kept);
  }

  Future<void> _saveKept(KeptFile file) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (await saveKeptFile(file)) say(messenger, 'File saved');
    } on FileProblem catch (e) {
      say(messenger, e.text);
    }
    await _findKept();
  }

  Future<void> _dropKept(KeptFile file) async {
    final messenger = ScaffoldMessenger.of(context);
    final yes = await confirm(
      context,
      title: 'Delete this copy?',
      text:
          'If ${file.name} is damaged, this is the only good copy from before.',
      action: 'Delete',
    );
    if (!yes) return;
    try {
      await dropKeptFile(file);
    } on FileProblem catch (e) {
      say(messenger, e.text);
    }
    await _findKept();
  }

  Future<void> _save() async {
    final store = context.readStore;
    final messenger = ScaffoldMessenger.of(context);
    try {
      final backup = await store.makeBackup();
      final saved = await saveFile(
        'Magpence backup ${clock.now().toIso8601String().substring(0, 10)}.json',
        backupType,
        utf8.encode(backup.toText()),
      );
      if (!saved) return;
      await store.backupSaved(backup);
      say(messenger, 'Backup saved');
    } on FileProblem catch (e) {
      say(messenger, e.text);
    }
    // It can have replaced a kept file, or left one behind.
    await _findKept();
  }

  Future<void> _open(
    Future<Backup?> Function(AppStore store) read, {
    required bool fromFile,
  }) async {
    final store = context.readStore;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final backup = await read(store);
      if (backup == null) return;
      final done = await navigator.push(
        MaterialPageRoute<bool>(
          builder: (_) => _RestoreScreen(backup, fromFile: fromFile),
        ),
      );
      if (done ?? false) say(messenger, 'Everything is back');
    } on FileProblem catch (e) {
      say(messenger, e.text);
    }
  }

  Future<Backup?> _pick(AppStore store) async {
    final file = await openFile();
    return file == null ? null : store.readBackup(textFromFile(file.bytes));
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final last = store.lastBackup;
    return Scaffold(
      appBar: AppBar(title: const Text('Backup')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Panel(
              children: [
                const Text(
                  'A backup is one file with everything in it: your records, '
                  'accounts, categories, tags, budgets, recurring records and '
                  'settings. You can bring it all back on this phone or on a '
                  'new one.',
                ),
                FactLine(
                  'Last backup',
                  last == null ? 'Never' : dateAndTime(context, last),
                ),
                FilledButton(
                  onPressed: () => once(_save),
                  child: const Text('Save a backup'),
                ),
                OutlinedButton(
                  onPressed: () => once(() => _open(_pick, fromFile: true)),
                  child: const Text('Restore a backup'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            const Caution(
              'The file isn’t encrypted. Anyone who has it can read your '
              'records, so keep it somewhere safe and not only on this phone.',
            ),
            if (_kept.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('From a save that didn’t finish', style: context.title),
              const SizedBox(height: 4),
              Text(
                'The file may be damaged, so Magpence kept it as it was '
                'before. Tap it to save it somewhere.',
                style: context.muted,
              ),
              const SizedBox(height: 12),
              Panel(
                gap: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                children: [
                  for (final f in _kept)
                    LinkRow(
                      leading: const MagIcon('restore'),
                      title: f.name,
                      subtitle: dateAndTime(context, f.savedAt),
                      onTap: () => once(() => _saveKept(f)),
                      trailing: IconTap(
                        'close',
                        'Delete this copy',
                        () => once(() => _dropKept(f)),
                      ),
                    ),
                ],
              ),
            ],
            if (store.keptCopies.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Kept on this phone', style: context.title),
              const SizedBox(height: 4),
              Text(
                'What you had before a restore or an import. Each copy is '
                'deleted after $trashDays days.',
                style: context.muted,
              ),
              const SizedBox(height: 12),
              Panel(
                gap: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                children: [
                  for (final c in store.keptCopies)
                    LinkRow(
                      leading: const MagIcon('restore'),
                      title: c.beforeImport
                          ? 'Before an import'
                          : 'Before a restore',
                      subtitle:
                          '${dateAndTime(context, c.madeAt)}, '
                          '${counted(c.records, 'record', 'records')}',
                      onTap: () => once(
                        () => _open(
                          (store) => store.readKeptCopy(c.id),
                          fromFile: false,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// What is in a backup next to what it would replace.
class _RestoreScreen extends StatefulWidget {
  const _RestoreScreen(this.backup, {required this.fromFile});

  final Backup backup;
  final bool fromFile;

  @override
  State<_RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<_RestoreScreen> with OneAtATime {
  Future<void> _restore() async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.readStore.restoreBackup(
        widget.backup,
        fromFile: widget.fromFile,
      );
      navigator.pop(true);
    } on FileProblem catch (e) {
      say(messenger, e.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final b = widget.backup;
    String day(DateTime? d) => d == null ? 'None' : fullDate(d);
    return Scaffold(
      appBar: AppBar(title: const Text('Restore')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Panel(
              gap: 8,
              children: [
                Text('In this backup', style: context.title),
                Text(
                  'Saved on ${dateAndTime(context, b.savedAt)}',
                  style: context.muted,
                ),
                FactLine('Records', '${b.records}'),
                FactLine('Last record', day(b.lastRecord)),
                FactLine('Accounts', '${b.accounts}'),
                FactLine('Budgets', '${b.budgets}'),
                FactLine('Recurring', '${b.recurring}'),
              ],
            ),
            const SizedBox(height: 12),
            Panel(
              gap: 8,
              children: [
                Text('In Magpence now', style: context.title),
                Text('This will be replaced', style: context.muted),
                FactLine('Records', '${store.records.length}'),
                FactLine('Last record', day(store.records.firstOrNull?.when)),
                FactLine('Accounts', '${store.accounts.length}'),
                FactLine('Budgets', '${store.budgetCount}'),
                FactLine('Recurring', '${store.recurring.length}'),
              ],
            ),
            const SizedBox(height: 8),
            const Caution(
              'Magpence keeps a copy of what you have now for $trashDays '
              'days. You will find it on the Backup screen if you want it '
              'back.',
            ),
            const SizedBox(height: 8),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: overspentCard,
                foregroundColor: overspentInk,
              ),
              onPressed: () => once(_restore),
              child: const Text('Replace everything'),
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
          ],
        ),
      ),
    );
  }
}
