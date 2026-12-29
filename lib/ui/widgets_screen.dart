import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../data/phone_widgets.dart';
import '../domain/entry.dart';
import 'icons.dart';
import 'pickers.dart';
import 'scope.dart';
import 'theme.dart';
import 'widget_data.dart';
import 'widgets.dart';

/// Shows the widgets for the home screen, and adds them to it.
class WidgetsScreen extends StatefulWidget {
  const WidgetsScreen({super.key});

  @override
  State<WidgetsScreen> createState() => _WidgetsScreenState();
}

class _WidgetsScreenState extends State<WidgetsScreen> {
  /// Null until the phone has answered.
  bool? _canAdd;

  /// What the pictures were drawn from.
  (String, bool)? _drawn;
  Map<PhoneWidget, Uint8List> _pictures = const {};

  @override
  void initState() {
    super.initState();
    canAddWidgets().then((can) {
      if (mounted) setState(() => _canAdd = can);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _draw();
  }

  Future<void> _draw() async {
    final from = (
      widgetData(context.store, sample: true),
      Theme.of(context).brightness == Brightness.dark,
    );
    if (from == _drawn) return;
    _drawn = from;
    final pictures = {
      for (final w in PhoneWidget.values)
        w: ?await pictureOf(w, from.$1, dark: from.$2),
    };
    // Something may have changed again since.
    if (mounted && from == _drawn) setState(() => _pictures = pictures);
  }

  Future<void> _add(PhoneWidget widget) async {
    final messenger = ScaffoldMessenger.of(context);
    if (await addWidget(widget)) return;
    say(messenger, 'Your home screen can’t add it from here.');
    if (mounted) setState(() => _canAdd = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Widgets')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            if (_canAdd == false) ...[
              Text(
                'To add one, touch and hold an empty place on your home '
                'screen, tap Widgets and look for Magpence.',
                style: context.muted,
              ),
              const SizedBox(height: 12),
            ],
            Panel(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const _Words(
                    'Hide amounts',
                    'Shows dots in place of the numbers',
                  ),
                  value: store.hideOnWidgets,
                  onChanged: store.setHideOnWidgets,
                ),
              ],
            ),
            for (final w in PhoneWidget.values) ...[
              const SizedBox(height: 12),
              _card(w),
            ],
          ],
        ),
      ),
    );
  }

  Widget _card(PhoneWidget w) {
    final c = context.colors;
    final picture = _pictures[w];
    return Panel(
      gap: 0,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      children: [
        ExcludeSemantics(
          child: Container(
            // Kept free, so that nothing jumps when the picture comes.
            height: w.height * 0.62 + 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: c.bg,
              borderRadius: BorderRadius.circular(14),
            ),
            child: picture == null
                ? null
                : Image.memory(
                    picture,
                    width: w.width * 0.62,
                    height: w.height * 0.62,
                    gaplessPlayback: true,
                  ),
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Row(
            spacing: 12,
            children: [
              Expanded(child: _Words(w.label, w.about)),
              if (_canAdd ?? false)
                FilledButton(
                  onPressed: () => _add(w),
                  style: FilledButton.styleFrom(
                    backgroundColor: c.tint,
                    foregroundColor: c.link,
                    minimumSize: const Size(64, 44),
                  ),
                  child: Text('Add', semanticsLabel: 'Add ${w.label}'),
                ),
            ],
          ),
        ),
        if (w == PhoneWidget.categories) ...[
          const Divider(),
          LinkRow(
            leading: const MagIcon('bag'),
            title: 'Categories',
            subtitle: context.store.quickCategories
                .map((c) => c.name)
                .join(', '),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute<void>(
                builder: (_) => const QuickCategoriesScreen(),
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _Words extends StatelessWidget {
  const _Words(this.title, this.about);

  final String title, about;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
        ),
        Text(about, style: context.muted),
      ],
    ),
  );
}

/// Chooses the categories on the Quick add widget.
class QuickCategoriesScreen extends StatelessWidget {
  const QuickCategoriesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final picked = store.quickCategories;
    return Scaffold(
      appBar: AppBar(title: const Text('Quick add categories')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Text(
              'Tap one to change it. They are in the same order on the widget.',
              style: context.muted,
            ),
            const SizedBox(height: 12),
            Panel(
              gap: 0,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              children: [
                for (final (i, c) in picked.indexed)
                  LinkRow(
                    leading: CategoryBadge(c.id),
                    title: c.name,
                    onTap: () async {
                      final id = await pickCategory(
                        context,
                        EntryType.expense,
                        c.id,
                      );
                      if (id != null) await store.setQuickCategory(i, id);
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
