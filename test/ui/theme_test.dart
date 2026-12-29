import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/ui/budget_card.dart';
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

      test('$name in $mode has a red glow the title can be read on', () {
        for (final strength in [0.25, 0.5, 0.75, 1.0]) {
          final [corner, end] = glowOf(p, strength).colors;
          expect(end, p.hero);
          expect(corner, isNot(p.hero));
          for (final at in [0.0, 0.25, 0.5, 0.75]) {
            final behind = Color.lerp(corner, p.hero, at)!;
            expect(_contrast(p.heroInk, behind), greaterThan(4.5));
          }
        }
        // A true red once the budget is exceeded, not brown, orange or pink.
        final red = HSLColor.fromColor(glowOf(p, 1).colors.first);
        expect(red.hue, anyOf(greaterThan(345), lessThan(5)));
        expect(red.saturation, greaterThan(0.7));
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
