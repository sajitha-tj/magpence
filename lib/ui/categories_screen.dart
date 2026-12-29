import 'package:material_ui/material_ui.dart';

import '../data/database.dart';
import '../domain/entry.dart';
import 'accounts_screen.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

const _swatches = [
  0xFFF47230, 0xFFEC4647, 0xFFE24D8B, 0xFF6A4CE2, 0xFF257DE0, 0xFF00A888, //
  0xFF1AA7D8, 0xFFB03FC4, 0xFF8AA000,
  0xFF008A17, 0xFFD28E05, 0xFF8B6B4A, 0xFF7B838F,
];

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  EntryType _type = EntryType.expense;

  Future<void> _edit(CategoryRow? category) => showPanel<void>(
    context,
    title: category == null ? 'New category' : 'Edit category',
    builder: (_) => _CategoryForm(category, _type),
  );

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final active = store.activeCategories(_type);
    final archived = store.categories
        .where((c) => c.type == _type && c.archived)
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Segmented(
              options: const {
                EntryType.expense: 'Expense',
                EntryType.income: 'Income',
              },
              selected: _type,
              onPick: (type) => setState(() => _type = type),
            ),
            const SizedBox(height: 12),
            Text(
              'Tap a category to change it. Drag it to change the order.',
              style: context.muted,
            ),
            const SizedBox(height: 12),
            Material(
              color: context.colors.card,
              borderRadius: BorderRadius.circular(20),
              clipBehavior: Clip.antiAlias,
              child: ReorderableListView(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                buildDefaultDragHandles: false,
                onReorderItem: (from, to) {
                  final ids = [for (final c in active) c.id];
                  ids.insert(to, ids.removeAt(from));
                  store.reorderCategories(ids);
                },
                children: [
                  for (final (i, c) in active.indexed)
                    ListTile(
                      key: ValueKey(c.id),
                      leading: CategoryBadge(c.id),
                      title: Text(c.name),
                      onTap: () => _edit(c),
                      trailing: ReorderableDragStartListener(
                        index: i,
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Icon(
                            Icons.drag_indicator,
                            semanticLabel: 'Reorder ${c.name}',
                            color: context.colors.mute,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: () => _edit(null),
              child: const Text('Add a category'),
            ),
            if (archived.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text('Archived', style: context.title),
              const SizedBox(height: 8),
              Panel(
                gap: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 4,
                ),
                children: [
                  for (final c in archived)
                    LinkRow(
                      leading: CategoryBadge(c.id),
                      title: c.name,
                      onTap: () => _edit(c),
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

class _CategoryForm extends StatefulWidget {
  const _CategoryForm(this.category, this.type);

  final CategoryRow? category;
  final EntryType type;

  @override
  State<_CategoryForm> createState() => _CategoryFormState();
}

class _CategoryFormState extends State<_CategoryForm>
    with OneAtATime<_CategoryForm> {
  late final _name = TextEditingController(text: widget.category?.name);
  late String _icon = widget.category?.icon ?? 'tag';
  late int _color = widget.category?.color ?? _swatches.last;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final store = context.readStore;
    final name = _name.text.trim();
    final taken = store.categories.any(
      (c) =>
          c.type == widget.type &&
          c.id != widget.category?.id &&
          c.name.toLowerCase() == name.toLowerCase(),
    );
    if (name.isEmpty || taken) {
      setState(
        () => _error = taken
            ? 'You already have a category with this name'
            : 'Give the category a name',
      );
      return;
    }
    final navigator = Navigator.of(context);
    await store.saveCategory(
      id: widget.category?.id,
      type: widget.type,
      name: name,
      icon: _icon,
      color: _color,
    );
    navigator.pop();
  }

  Future<void> _remove() async {
    final store = context.readStore;
    final navigator = Navigator.of(context);
    final category = widget.category!;
    final uses = store.categoryUses(category.id);
    final repeats = store.categoryRepeats(category.id);
    if (uses + repeats == 0) {
      await store.removeCategory(category.id);
      navigator.pop();
      return;
    }
    final choice = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        backgroundColor: context.colors.card,
        title: Text('Remove ${category.name}?'),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            child: Text(
              repeats > 0
                  ? '$uses records and $repeats recurring use it. What should '
                        'happen to them?'
                  : uses == 1
                  ? '1 record uses it. What should happen to that record?'
                  : '$uses records use it. What should happen to them?',
            ),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(context, ''),
            child: Text('Keep them under ${category.name}, and archive it'),
          ),
          for (final c in store.activeCategories(widget.type))
            if (c.id != category.id)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(context, c.id),
                child: Text('Move to ${c.name}'),
              ),
        ],
      ),
    );
    if (choice == null) return;
    if (choice.isEmpty) {
      await store.setCategoryArchived(category.id, true);
    } else {
      await store.removeCategory(category.id, moveTo: choice);
    }
    navigator.pop();
  }

  Future<void> _restore() async {
    final navigator = Navigator.of(context);
    await context.readStore.setCategoryArchived(widget.category!.id, false);
    navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final category = widget.category;
    final last = context.store.activeCategories(widget.type).length == 1;
    return SingleChildScrollView(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 12,
        children: [
          TextField(
            controller: _name,
            maxLength: 30,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Name',
              counterText: '',
              errorText: _error,
            ),
          ),
          Wrap(
            spacing: 4,
            children: [
              for (final (i, value) in _swatches.indexed)
                Semantics(
                  label: 'Colour ${i + 1}',
                  selected: value == _color,
                  button: true,
                  child: InkResponse(
                    onTap: () => setState(() => _color = value),
                    child: SizedBox.square(
                      dimension: 48,
                      child: Center(
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: Color(value),
                            shape: BoxShape.circle,
                          ),
                          child: value == _color
                              ? const Center(
                                  child: MagIcon(
                                    'check',
                                    size: 20,
                                    color: Colors.white,
                                  ),
                                )
                              : null,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          IconPicker(
            icons: pickableIcons,
            selected: _icon,
            color: Color(_color),
            onPick: (icon) => setState(() => _icon = icon),
          ),
          FilledButton(onPressed: () => once(_save), child: const Text('Save')),
          if (category != null && category.archived)
            TextButton(
              onPressed: () => once(_restore),
              child: const Text('Use this category again'),
            )
          else if (category != null && !last)
            TextButton(
              onPressed: () => once(_remove),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.expense,
              ),
              child: const Text('Remove category'),
            ),
        ],
      ),
    );
  }
}
