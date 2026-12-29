import 'package:material_ui/material_ui.dart';

import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// What the choices of light or dark are called.
const brightnessNames = {
  'system': 'Same as phone',
  'light': 'Light',
  'dark': 'Dark',
};

/// `Magpie` for `magpie`.
String themeName(String theme) {
  // The app shows this one in place of a theme that it doesn't know.
  final name = palettes.containsKey(theme) ? theme : 'magpie';
  return name[0].toUpperCase() + name.substring(1);
}

/// The colour theme, and whether it is light or dark.
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          children: [
            Panel(
              children: [
                Text('Light or dark', style: context.title),
                Segmented(
                  options: brightnessNames,
                  selected: store.brightness,
                  onPick: store.setBrightness,
                ),
              ],
            ),
            const SizedBox(height: 12),
            Panel(
              children: [
                Text('Colour theme', style: context.title),
                LayoutBuilder(
                  builder: (context, box) {
                    const gap = 12.0;
                    // Two in a row where the names need more room.
                    final wide =
                        box.maxWidth >=
                        MediaQuery.textScalerOf(context).scale(240);
                    final inRow = wide ? 3 : 2;
                    final width = (box.maxWidth - gap * (inRow - 1)) / inRow;
                    return Wrap(
                      spacing: gap,
                      runSpacing: gap,
                      children: [
                        for (final MapEntry(key: theme, value: (light, night))
                            in palettes.entries)
                          SizedBox(
                            width: width.floorToDouble(),
                            child: _ThemeChoice(
                              themeName(theme),
                              dark ? night : light,
                              selected: store.theme == theme,
                              onTap: () => store.setTheme(theme),
                            ),
                          ),
                      ],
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

/// A small Home in the colours of a theme, with its name below.
class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice(
    this.name,
    this.look, {
    required this.selected,
    required this.onTap,
  });

  final String name;
  final Palette look;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget card(double height, Color color) => Container(
      height: height,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(8),
      ),
    );
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Column(
          spacing: 4,
          children: [
            // The ring keeps its room, so nothing moves when it appears.
            Container(
              padding: const EdgeInsets.all(3),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  width: 2,
                  color: selected ? c.ink : Colors.transparent,
                ),
              ),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: look.bg,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: c.line),
                ),
                child: Stack(
                  children: [
                    Column(
                      spacing: 6,
                      children: [
                        card(36, look.hero),
                        card(22, look.card),
                        card(22, look.card),
                      ],
                    ),
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: CircleAvatar(
                        radius: 11,
                        backgroundColor: look.main,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: selected ? c.ink : c.mute,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
