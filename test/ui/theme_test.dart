import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/ui/analytics_screen.dart';
import 'package:magpence/ui/budget_card.dart';
import 'package:magpence/ui/home_screen.dart';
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
          ('a deposit that is over', p.goldText, p.card),
          ('buttons', p.onMain, p.main),
          ('the strong card', p.heroInk, p.hero),
          ('quiet text on the strong card', p.heroMute, p.hero),
          ('a small label on the strong card', p.heroFaint, p.hero),
        ]) {
          expect(_contrast(text, behind), greaterThan(4.5), reason: what);
        }
      });

      test('$name in $mode has day bars that can be told apart', () {
        final bars = [p.lit, p.gold, overBar(p)];
        for (final bar in [p.lit, overBar(p)]) {
          expect(_contrast(bar, p.hero), greaterThan(2), reason: '$bar');
        }
        // Today is also named below its bar.
        expect(_contrast(p.gold, p.hero), greaterThan(1.5));
        expect(bars.toSet(), hasLength(3));
      });

      test('$name in $mode has a daily amount that is easy to read', () {
        // Large and bold, so 3 is enough.
        expect(_contrast(perDayColor(p), p.hero), greaterThan(3));
      });

      test('$name in $mode has a red overspent card that stands out', () {
        expect(_contrast(overspentInk, overspentCard), greaterThan(4.5));
        expect(_contrast(overspentMute, overspentCard), greaterThan(4.5));
        expect(_contrast(overspentCard, p.bg), greaterThan(3));
        expect(overspentCard, isNot(p.hero));
      });

      test('$name in $mode has quiet colours for saved and lost', () {
        final (saved, lost) = (netColor(p, 1), netColor(p, -1));
        expect({saved, lost, netColor(p, 0)}, hasLength(3));
        for (final color in [saved, lost]) {
          expect(_contrast(color, p.card), greaterThan(4.5));
        }
        expect(saved.g, greaterThan(saved.r));
        expect(lost.r, greaterThan(lost.g));
        double strength(Color c) => HSVColor.fromColor(c).saturation;
        expect(strength(saved), lessThan(strength(p.income)));
        expect(strength(lost), lessThan(strength(p.expense)));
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
