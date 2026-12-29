import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../domain/entry.dart';
import '../domain/money.dart';
import 'day_panel.dart';
import 'icons.dart';
import 'pickers.dart';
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
                    _TagLine(
                      t,
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => _TagScreen(t.id),
                        ),
                      ),
                      onRemove: () => _remove(t, store.tagUses(t.id)),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

Iterable<Entry> _recordsOf(BuildContext context, String tag) =>
    context.store.entries.where((e) => e.tagIds.contains(tag));

/// Income and expenses, each with an arrow. One that is zero is left out.
class _TagTotals extends StatelessWidget {
  const _TagTotals(this.records);

  final Iterable<Entry> records;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final totals = Totals.of(records);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final (name, icon, amount, color) in [
          ('Income', 'rise', totals.income, c.income),
          ('Expenses', 'fall', totals.expense, c.expense),
        ])
          if (amount > 0)
            FitAmount(
              Row(
                spacing: 4,
                children: [
                  MagIcon(icon, color: color, size: 16),
                  Text(
                    formatMoney(amount, context.store.currency),
                    semanticsLabel:
                        '$name ${formatMoney(amount, context.store.currency)}',
                    style: context.amount.copyWith(color: color),
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// All the records with one tag, and what they add up to.
class _TagScreen extends StatelessWidget {
  const _TagScreen(this.id);

  final String id;

  @override
  Widget build(BuildContext context) {
    final tag = context.store.tag(id);
    final records = _recordsOf(context, id).toList();
    final days = splitByDay(records);
    return Scaffold(
      appBar: AppBar(
        title: Text('#${tag?.name ?? ''}'),
        actions: [
          if (tag != null)
            IconTap(
              'edit',
              'Rename tag',
              () => showPanel<void>(
                context,
                title: 'Rename tag',
                builder: (_) => _RenameForm(tag),
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          itemCount: 1 + days.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, i) => i > 0
              ? DayPanel(days[i - 1])
              : records.isEmpty
              ? const EmptyNote(
                  'No records with this tag',
                  'Add the tag to a transaction, and it shows here.',
                )
              : Panel(
                  children: [
                    Row(
                      spacing: 12,
                      children: [
                        Expanded(
                          child: Text(
                            records.length == 1
                                ? '1 record'
                                : '${records.length} records',
                            style: context.title,
                          ),
                        ),
                        _TagTotals(records),
                      ],
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

/// A tag with its records, and the income and expenses they add up to.
class _TagLine extends StatelessWidget {
  const _TagLine(this.tag, {required this.onTap, required this.onRemove});

  final TagRow tag;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final uses = context.store.tagUses(tag.id);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 60),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '#${tag.name}',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    uses == 1 ? '1 record' : '$uses records',
                    style: context.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            _TagTotals(_recordsOf(context, tag.id)),
            IconTap('trash', 'Remove tag ${tag.name}', onRemove, color: c.mute),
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
