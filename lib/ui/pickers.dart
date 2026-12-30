import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../domain/entry.dart';
import '../domain/money.dart';
import '../domain/period.dart';
import '../domain/reminders.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// A box that shows a choice and opens it when tapped.
class FieldBox extends StatelessWidget {
  const FieldBox({
    super.key,
    this.height = 60,
    required this.label,
    required this.text,
    required this.onTap,
    this.leading,
  });

  final double height;
  final String label;
  final String text;
  final Widget? leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Material(
      color: c.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: c.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          constraints: BoxConstraints(minHeight: height),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            spacing: 10,
            children: [
              ?leading,
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: context.muted.copyWith(fontSize: 12),
                    ),
                    Text(
                      text,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              MagIcon('down', size: 18, color: c.mute),
            ],
          ),
        ),
      ),
    );
  }
}

/// Asks for a category of [type], and returns its ID.
Future<String?> pickCategory(
  BuildContext context,
  EntryType type,
  String? current,
) => showPanel<String>(
  context,
  title: 'Choose a category',
  builder: (context) => ListView(
    shrinkWrap: true,
    children: [
      for (final c in context.store.categories)
        if (c.type == type && (!c.archived || c.id == current))
          _SheetChoice(
            leading: CategoryBadge(c.id),
            label: c.name,
            selected: c.id == current,
            onTap: () => Navigator.pop(context, c.id),
          ),
    ],
  ),
);

/// Asks which of [ids] to show. Returns null for all of them, or [current] when
/// nothing was picked.
Future<String?> pickCategoryToShow(
  BuildContext context,
  List<String> ids,
  String? current,
) async {
  final picked = await showPanel<(String?,)>(
    context,
    title: 'Show one category',
    builder: (context) => ListView(
      shrinkWrap: true,
      children: [
        for (final id in [null, ...ids])
          _SheetChoice(
            leading: id == null
                ? IconBadge('list', context.colors.link)
                : CategoryBadge(id),
            label: id == null
                ? 'All categories'
                : context.store.category(id)?.name ?? '',
            selected: id == current,
            onTap: () => Navigator.pop(context, (id,)),
          ),
      ],
    ),
  );
  return picked == null ? current : picked.$1;
}

/// Asks for an account other than [except], and returns its ID.
Future<String?> pickAccount(
  BuildContext context,
  String? current, {
  String title = 'Choose an account',
  String? except,
  bool separateToo = false,
}) => showPanel<String>(
  context,
  title: title,
  builder: (context) {
    final store = context.store;
    return ListView(
      shrinkWrap: true,
      children: [
        for (final a in store.accounts)
          if (a.id != except &&
              ((!a.archived && (separateToo || !a.separate)) ||
                  a.id == current))
            _SheetChoice(
              leading: IconBadge(a.icon, context.colors.link),
              label: a.name,
              // Not for whoever only has the phone, and not its lock.
              detail: context.addsApart == null
                  ? formatMoney(store.balanceOf(a.id), store.currencyOf(a.id))
                  : null,
              selected: a.id == current,
              onTap: () => Navigator.pop(context, a.id),
            ),
      ],
    );
  },
);

/// Lets tags be picked and added.
Future<void> pickTags(
  BuildContext context,
  List<String> selected, {
  required ValueChanged<List<String>> onChanged,
}) => showPanel<void>(
  context,
  title: 'Choose tags',
  builder: (_) => _TagSheet(selected: selected, onChanged: onChanged),
);

/// Lets days of the week be picked, where 1 is Monday. One always stays.
Future<void> pickDays(
  BuildContext context,
  Set<int> selected, {
  required ValueChanged<Set<int>> onChanged,
}) {
  var days = selected;
  return showPanel<void>(
    context,
    title: 'Choose days',
    builder: (_) => StatefulBuilder(
      builder: (context, setState) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 16,
        children: [
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final (i, name) in dayNames.indexed)
                  _SheetChoice(
                    label: name,
                    selected: days.contains(i + 1),
                    onTap: () {
                      final next = days.contains(i + 1)
                          ? days.difference({i + 1})
                          : {...days, i + 1};
                      if (next.isEmpty) return;
                      setState(() => days = next);
                      onChanged(next);
                    },
                  ),
              ],
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      ),
    ),
  );
}

/// Asks for one of [choices], which are given with what they are called.
Future<T?> pickOne<T>(
  BuildContext context,
  String title,
  Map<T, String> choices,
  T current,
) => showPanel<T>(
  context,
  title: title,
  builder: (context) => ListView(
    shrinkWrap: true,
    children: [
      for (final MapEntry(:key, :value) in choices.entries)
        _SheetChoice(
          label: value,
          selected: key == current,
          onTap: () => Navigator.pop(context, key),
        ),
    ],
  ),
);

/// Asks how many days before a bill is due its reminder comes.
Future<int?> pickDaysBefore(BuildContext context, int current) => pickOne(
  context,
  'When to remind you',
  {for (final days in daysBeforeChoices) days: describeBefore(days)},
  current,
);

class _SheetChoice extends StatelessWidget {
  const _SheetChoice({
    this.leading,
    required this.label,
    this.detail,
    required this.selected,
    required this.onTap,
  });

  final Widget? leading;
  final String label;
  final String? detail;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      selected: selected,
      selectedTileColor: c.tint,
      selectedColor: c.ink,
      leading: leading,
      title: Text(
        label,
        style: TextStyle(
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        ),
      ),
      subtitle: detail == null ? null : Text(detail!, style: context.muted),
      trailing: selected ? MagIcon('check', color: c.link) : null,
      onTap: onTap,
    );
  }
}

class _TagSheet extends StatefulWidget {
  const _TagSheet({required this.selected, required this.onChanged});

  final List<String> selected;
  final ValueChanged<List<String>> onChanged;

  @override
  State<_TagSheet> createState() => _TagSheetState();
}

class _TagSheetState extends State<_TagSheet> {
  late List<String> _selected = widget.selected;
  final _name = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _change(List<String> tags) {
    if (mounted) setState(() => _selected = tags);
    widget.onChanged(tags);
  }

  Future<void> _add() async {
    final name = cleanTagName(_name.text);
    if (name.isEmpty) return;
    _name.clear();
    final id = await context.readStore.addTag(name);
    if (!_selected.contains(id)) _change([..._selected, id]);
  }

  @override
  Widget build(BuildContext context) {
    final tags = context.store.tags;
    return LayoutBuilder(
      builder: (context, box) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: 8,
        children: [
          if (tags.isEmpty)
            Text('You have no tags yet. Type one below.', style: context.muted),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final t in tags)
                  _SheetChoice(
                    label: '#${t.name}',
                    selected: _selected.contains(t.id),
                    onTap: () => _change(
                      _selected.contains(t.id)
                          ? _selected.where((id) => id != t.id).toList()
                          : [..._selected, t.id],
                    ),
                  ),
              ],
            ),
          ),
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
                  onSubmitted: (_) => unawaited(_add()),
                ),
              ),
              TextButton(onPressed: _add, child: const Text('Add')),
            ],
          ),
          // On a phone on its side the keyboard leaves no room for this one.
          if (box.maxHeight > 180)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Done'),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tags are shown with a `#` that is not part of the name.
String cleanTagName(String text) => text.replaceAll(RegExp(r'[#,]'), '').trim();
