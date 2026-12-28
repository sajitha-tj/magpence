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

      test('$name in $mode is easy to read when the budget runs low', () {
        for (final strain in [0.25, 0.5, 0.75, 1.0]) {
          final card = strainedHero(p, strain);
          expect(card, isNot(p.hero));
          expect(_contrast(p.heroInk, card), greaterThan(4.5));
          expect(_contrast(p.heroMute, card), greaterThan(4.5));
        }
        expect(strainedHero(p, 0), p.hero);
        // Red is the strongest colour in it well before it is exceeded.
        final low = strainedHero(p, 0.8);
        expect(low.r, greaterThan(low.g));
        expect(low.r, greaterThan(low.b * 1.3));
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
