import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/store.dart';
import 'package:magpence/domain/home_cards.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

/// Drags a card's dots over [rows] rows, down or up.
Future<void> move(AppDriver app, String card, int rows) async {
  final handle = find.byTooltip('Move $card');
  final drag = await app.tester.startGesture(app.tester.getCenter(handle));
  // The first move only picks the card up.
  await drag.moveBy(Offset(0, rows.sign * 20));
  for (var i = 0; i < 10; i++) {
    await drag.moveBy(Offset(0, rows * 56 / 10));
    await app.tester.pump(const Duration(milliseconds: 50));
  }
  await drag.up();
  await app.settle();
}

Finder toggle(String card) => find.descendant(
  of: find.ancestor(of: find.text(card), matching: find.byType(Row)).first,
  matching: find.byType(Switch),
);

List<HomeCard> order(AppStore store) => [
  for (final s in store.homeCards) s.card,
];

void main() {
  appTest('moves a card by its dots', (app) async {
    await app.save([record(300)]);
    await app.tap('Arrange Home');
    await move(app, 'Recent transactions', -7);
    expect(order(app.store).first, HomeCard.recent);
    await move(app, 'Recent transactions', 2);
    expect(order(app.store).take(3), [
      HomeCard.budget,
      HomeCard.month,
      HomeCard.recent,
    ]);
    await app.back();
    await app.tester.drag(find.byType(ListView), const Offset(0, 9000));
    await app.settle();
    double top(String text) => app.tester.getTopLeft(find.text(text)).dy;
    expect(top('Recent transactions'), greaterThan(top('This month')));
    expect(top('Recent transactions'), lessThan(top('2026')));
  });

  appTest('hides a card, shows it again, and goes back to the start', (
    app,
  ) async {
    await app.tap('Arrange Home');
    app.doesNotSee('Back to how it was');
    await app.tap(toggle('This month'));
    expect(app.store.homeCards[1], (card: HomeCard.month, shown: false));
    await app.back();
    app.doesNotSee('This month');
    await app.tab('Settings');
    await app.tap('Arrange Home');
    await app.tap(toggle('This month'));
    expect(app.store.homeCards, startingHome);
    await app.tap(toggle('Budget'));
    await move(app, 'Accounts', -2);
    await app.tap('Back to how it was');
    expect(app.store.homeCards, startingHome);
    app.doesNotSee('Back to how it was');
  });

  appTest('can be arranged again after every card is turned off', (app) async {
    await app.tap('Arrange Home');
    for (final card in HomeCard.values) {
      await app.tap(toggle(card.label));
    }
    await app.back();
    await app.tap('Arrange Home');
    app.sees('Back to how it was');
  });

  appTest('keeps the arrangement when the app opens again', (app) async {
    await app.tap('Arrange Home');
    await move(app, 'Accounts', -4);
    await app.tap(toggle('All time'));
    final saved = app.store.homeCards;
    expect(saved.first.card, HomeCard.accounts);
    final reopened = await newStore(app.db);
    expect(reopened.homeCards, saved);
  });
}
