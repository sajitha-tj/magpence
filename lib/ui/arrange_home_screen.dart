import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../domain/home_cards.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Moves the cards of Home by their six dots, and turns them on or off.
class ArrangeHomeScreen extends StatefulWidget {
  const ArrangeHomeScreen({super.key});

  @override
  State<ArrangeHomeScreen> createState() => _ArrangeHomeScreenState();
}

class _ArrangeHomeScreenState extends State<ArrangeHomeScreen> {
  /// Kept here too, so a dropped card doesn't jump back while it is saved.
  late List<HomeSlot> _slots = context.store.homeCards;

  void _change(List<HomeSlot> slots) {
    setState(() => _slots = slots);
    context.store.setHomeCards(slots);
  }

  void _move(int from, int to) {
    final slots = [..._slots];
    slots.insert(to, slots.removeAt(from));
    _change(slots);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(title: const Text('Arrange Home')),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              sliver: SliverToBoxAdapter(
                child: Text(
                  'Drag a card by its dots to move it. Turn off what you '
                  'don’t need. Records waiting for approval always come first.',
                  style: context.muted,
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: DecoratedSliver(
                decoration: BoxDecoration(
                  color: c.card,
                  borderRadius: BorderRadius.circular(20),
                ),
                sliver: SliverPadding(
                  padding: const EdgeInsets.all(6),
                  sliver: SliverReorderableList(
                    itemCount: _slots.length,
                    onReorderItem: _move,
                    proxyDecorator: (child, _, _) => Material(
                      color: c.bar,
                      elevation: 8,
                      shadowColor: Colors.black,
                      borderRadius: BorderRadius.circular(14),
                      child: child,
                    ),
                    itemBuilder: (_, i) => _row(i),
                  ),
                ),
              ),
            ),
            if (!listEquals(_slots, startingHome))
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                sliver: SliverToBoxAdapter(
                  child: TextButton(
                    onPressed: () => _change(startingHome),
                    child: const Text('Back to how it was'),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _row(int i) {
    final c = context.colors;
    final (:card, :shown) = _slots[i];
    return ConstrainedBox(
      key: ValueKey(card),
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          ReorderableDragStartListener(
            index: i,
            child: Tooltip(
              message: 'Move ${card.label}',
              triggerMode: TooltipTriggerMode.manual,
              child: SizedBox.square(
                dimension: 48,
                child: Center(child: MagIcon('grip', color: c.mute)),
              ),
            ),
          ),
          Expanded(
            child: Text(
              card.label,
              style: TextStyle(fontSize: 15, color: shown ? c.ink : c.mute),
            ),
          ),
          const SizedBox(width: 12),
          Semantics(
            label: 'Show ${card.label}',
            child: Switch(
              value: shown,
              onChanged: (on) => _change([
                for (final s in _slots)
                  s.card == card ? (card: card, shown: on) : s,
              ]),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
    );
  }
}
