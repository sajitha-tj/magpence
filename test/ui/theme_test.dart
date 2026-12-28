import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/ui/theme.dart';
import 'package:material_ui/material_ui.dart';

double _contrast(Color a, Color b) {
  final (x, y) = (a.computeLuminance(), b.computeLuminance());
  return x > y ? (x + 0.05) / (y + 0.05) : (y + 0.05) / (x + 0.05);
}

void main() {
  for (final MapEntry(key: name, value: (light, dark)) in palettes.entries) {
    for (final (mode, p) in [('light', light), ('dark', dark)]) {
      test('$name in $mode is easy to read', () {
        for (final (what, text, behind) in [
          ('text', p.ink, p.card),
          ('quiet text', p.mute, p.card),
          ('quiet text on the screen', p.mute, p.bg),
          ('income', p.income, p.card),
          ('expenses', p.expense, p.card),
          ('links', p.link, p.card),
          ('buttons', p.onMain, p.main),
          ('the strong card', p.heroInk, p.hero),
          ('quiet text on the strong card', p.heroMute, p.hero),
        ]) {
          expect(_contrast(text, behind), greaterThan(4.5), reason: what);
        }
      });

      test('$name in $mode has a red that is not orange or pink', () {
        for (final red in [p.expense, p.expenseBar]) {
          final hsl = HSLColor.fromColor(red);
          expect(hsl.hue, anyOf(greaterThan(345), lessThan(5)));
          expect(hsl.saturation, greaterThan(0.7));
          expect(hsl.lightness, lessThan(0.7));
        }
      });
    }
  }
}
