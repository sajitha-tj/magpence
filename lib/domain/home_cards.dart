/// The cards of the Home screen, in the order they start in.
enum HomeCard {
  budget('Budget'),
  month('This month'),
  year('This year'),
  allTime('All time'),
  accounts('Accounts'),
  upcoming('Next 7 days'),
  categories('Categories this month'),
  recent('Recent transactions');

  const HomeCard(this.label);

  final String label;
}

/// A card and whether Home shows it.
typedef HomeSlot = ({HomeCard card, bool shown});

/// How Home looks until somebody arranges it.
final List<HomeSlot> startingHome = [
  for (final card in HomeCard.values) (card: card, shown: true),
];

/// Writes an arrangement as names in order, with a minus before hidden ones.
String homeToText(List<HomeSlot> slots) =>
    slots.map((s) => '${s.shown ? '' : '-'}${s.card.name}').join(',');

/// Reads what [homeToText] wrote. Cards that a newer version added go last,
/// and names this version doesn't know are left out.
List<HomeSlot> homeFromText(String? text) {
  final slots = <HomeCard, HomeSlot>{};
  for (final part in (text ?? '').split(',')) {
    final shown = !part.startsWith('-');
    final card = HomeCard.values.asNameMap()[shown ? part : part.substring(1)];
    if (card != null) slots.putIfAbsent(card, () => (card: card, shown: shown));
  }
  for (final slot in startingHome) {
    slots.putIfAbsent(slot.card, () => slot);
  }
  return slots.values.toList();
}
