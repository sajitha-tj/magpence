import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import 'entry_screen.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

class TagsScreen extends StatefulWidget {
  const TagsScreen({super.key});

  @override
  State<TagsScreen> createState() => _TagsScreenState();
}

class _TagsScreenState extends State<TagsScreen> {
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _add() async {
    final name = cleanTagName(_name.text);
    if (name.isEmpty) return;
    _name.clear();
    await context.readStore.addTag(name);
  }

  Future<void> _rename(TagRow tag) => showPanel<void>(
    context,
    title: 'Rename tag',
    builder: (_) => _RenameForm(tag),
  );

  Future<void> _remove(TagRow tag, int uses) async {
    final store = context.readStore;
    final yes =
        uses == 0 ||
        await confirm(
          context,
          title: 'Remove #${tag.name}?',
          text: uses == 1
              ? 'It comes off 1 record. The record itself stays.'
              : 'It comes off $uses records. The records themselves stay.',
          action: 'Remove',
        );
    if (yes) await store.removeTag(tag.id);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Tags')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Row(
              spacing: 8,
              children: [
                Expanded(
                  child: TextField(
                    controller: _name,
                    maxLength: 30,
                    decoration: const InputDecoration(
                      hintText: 'New tag',
                      counterText: '',
                    ),
                    onSubmitted: (_) => _add(),
                  ),
                ),
                FilledButton(onPressed: _add, child: const Text('Add')),
              ],
            ),
            const SizedBox(height: 12),
            if (store.tags.isEmpty)
              const EmptyNote(
                'No tags yet',
                'Tags group records across categories, like a trip or work.',
              )
            else
              Panel(
                gap: 0,
                padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
                children: [
                  for (final t in store.tags)
                    Builder(
                      builder: (context) {
                        final uses = store.tagUses(t.id);
                        return InkWell(
                          onTap: () => _rename(t),
                          child: Row(
                            children: [
                              Expanded(child: Text('#${t.name}')),
                              Flexible(
                                child: Text(
                                  uses == 1 ? '1 record' : '$uses records',
                                  textAlign: TextAlign.end,
                                  style: context.muted,
                                ),
                              ),
                              IconTap(
                                'trash',
                                'Remove tag ${t.name}',
                                () => _remove(t, uses),
                                color: context.colors.expense,
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _RenameForm extends StatefulWidget {
  const _RenameForm(this.tag);

  final TagRow tag;

  @override
  State<_RenameForm> createState() => _RenameFormState();
}

class _RenameFormState extends State<_RenameForm> with OneAtATime<_RenameForm> {
  late final _name = TextEditingController(text: widget.tag.name);
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = context.readStore;
    final name = cleanTagName(_name.text);
    final taken = store.tags.any(
      (t) =>
          t.id != widget.tag.id && t.name.toLowerCase() == name.toLowerCase(),
    );
    if (name.isEmpty || taken) {
      setState(
        () => _error = taken
            ? 'You already have this tag'
            : 'Give the tag a name',
      );
      return;
    }
    final navigator = Navigator.of(context);
    await store.renameTag(widget.tag.id, name);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.only(top: 8),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 12,
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          maxLength: 30,
          decoration: InputDecoration(counterText: '', errorText: _error),
          onSubmitted: (_) => once(_save),
        ),
        FilledButton(onPressed: () => once(_save), child: const Text('Save')),
      ],
    ),
  );
}
