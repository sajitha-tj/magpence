import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../domain/entry.dart';
import 'scope.dart';
import 'widgets.dart';

class TrashScreen extends StatelessWidget {
  const TrashScreen({super.key});

  Future<void> _restore(BuildContext context, Entry entry) async {
    final store = context.readStore;
    final locked = store.archivedIn(entry);
    if (locked.isNotEmpty) {
      final yes = await confirm(
        context,
        title: '${useAgainText(locked)}?',
        text:
            '${archivedText(locked)}, so this record can’t be brought back '
            'without that.',
        action: 'Use again and restore',
      );
      if (!yes) return;
      await store.useAgain(locked.map((a) => a.id));
    }
    await store.restore(entry.id);
  }

  Future<void> _delete(BuildContext context, Entry entry) async {
    final store = context.readStore;
    final yes = await confirm(
      context,
      title: 'Delete for good?',
      text: 'This record cannot be brought back afterwards.',
      action: 'Delete',
    );
    if (yes) await store.deleteForever(entry.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Trash')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            if (store.trash.isEmpty)
              const EmptyNote(
                'The trash is empty',
                'Records you delete stay here for $trashDays days.',
                icon: 'trash',
              )
            else ...[
              Text(
                'Records are deleted for good after $trashDays days.',
                style: context.muted,
              ),
              const SizedBox(height: 12),
              Panel(
                gap: 0,
                padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                children: [
                  for (final e in store.trash)
                    EntryTile(
                      e,
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconTap(
                            'restore',
                            'Restore',
                            () => _restore(context, e),
                          ),
                          IconTap(
                            'trash',
                            'Delete for good',
                            () => _delete(context, e),
                          ),
                        ],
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
