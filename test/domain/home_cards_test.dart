import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/home_cards.dart';

void main() {
  test('starts with every card shown', () {
    expect(homeFromText(null), startingHome);
    expect(homeFromText(''), startingHome);
    expect(startingHome.every((s) => s.shown), isTrue);
  });

  test('reads back what it wrote', () {
    final slots = [
      for (final (i, s) in startingHome.reversed.indexed)
        (card: s.card, shown: i.isEven),
    ];
    expect(homeFromText(homeToText(slots)), slots);
  });

  test('adds cards it has not seen, and skips odd or repeated names', () {
    final slots = homeFromText('recent,-budget,gone,-,recent,budget');
    expect(slots.take(2), [
      (card: HomeCard.recent, shown: true),
      (card: HomeCard.budget, shown: false),
    ]);
    expect(slots.map((s) => s.card).toSet(), HomeCard.values.toSet());
    expect(slots, hasLength(HomeCard.values.length));
    expect(slots.skip(2).every((s) => s.shown), isTrue);
  });
}
