import 'package:material_ui/material_ui.dart';

import '../data/phone_widgets.dart';
import '../data/store.dart';
import '../domain/entry.dart';
import 'budget_status.dart';
import 'entry_screen.dart';
import 'interest_screen.dart';
import 'matured.dart';
import 'scope.dart';
import 'widgets.dart';

/// Counts a record that waited, and says so with Undo. One without all of its
/// amounts is opened instead.
Future<void> approveEntry(BuildContext context, Entry e) async {
  final store = context.readStore;
  if (store.needsAmounts(e)) return openEntryScreen(context, entry: e);
  final messenger = ScaffoldMessenger.of(context);
  final before = store.budgetStatus(e.when);
  await store.approve(e.id);
  say(
    messenger,
    'Approved${budgetAlert(store, e.when, before)}',
    onUndo: () => store.unapprove(e.id),
    above: roomForSave,
  );
}

/// Counts several records that waited, and says so with one Undo. The first
/// without all of its amounts is opened when only such ones are left.
Future<void> approveEntries(BuildContext context, List<Entry> all) async {
  final store = context.readStore;
  final ready = [
    for (final e in all)
      if (!store.needsAmounts(e)) e.id,
  ];
  if (ready.length < 2) {
    return approveEntry(
      context,
      all.firstWhere((e) => !store.needsAmounts(e), orElse: () => all.first),
    );
  }
  final messenger = ScaffoldMessenger.of(context);
  await store.setAllPending(ready, false);
  say(
    messenger,
    'Approved ${ready.length} records',
    onUndo: () => store.setAllPending(ready, true),
    above: roomForSave,
  );
}

/// Moves a record that waited to the trash, and says so with Undo.
Future<void> skipEntry(BuildContext context, Entry e) async {
  final store = context.readStore;
  final messenger = ScaffoldMessenger.of(context);
  await store.moveToTrash(e.id);
  say(
    messenger,
    'Skipped',
    onUndo: () => store.restore(e.id),
    above: roomForSave,
  );
}

/// Does what a button of a notification said. The app has to be unlocked. The
/// record may have been dealt with since, and then nothing changes.
Future<void> decideFromReminder(BuildContext context, WidgetTap tap) async {
  final store = context.readStore;
  if (tap.account case final id?) {
    if (store.hasMatured(id)) return openMatured(context, id);
    return say(
      ScaffoldMessenger.of(context),
      'That deposit isn’t waiting any more',
      above: roomForSave,
    );
  }
  final (id, date) = tap.record ?? ('', DateTime(0));
  final e = store.recordOnDate(id, date);
  if (e != null && e.pending && e.deletedAt == null && !store.isLocked(e)) {
    return switch (tap.place) {
      'approve' => approveEntry(context, e),
      'skip' => skipEntry(context, e),
      _ => openInterest(context, e),
    };
  }
  say(ScaffoldMessenger.of(context), _whyNot(store, e), above: roomForSave);
}

String _whyNot(AppStore store, Entry? e) {
  if (e == null) return 'That record isn’t waiting any more';
  final name = store.nameOfEntry(e);
  return e.deletedAt != null
      ? '$name was skipped already'
      : e.pending
      ? '${archivedText(store.archivedIn(e))}, so nothing was changed'
      : '$name was approved already';
}
