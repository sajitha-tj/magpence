import 'package:material_ui/material_ui.dart';

import '../domain/currencies.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Changes the currency later on.
class CurrencyScreen extends StatelessWidget {
  const CurrencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Scaffold(
      appBar: AppBar(title: const Text('Currency')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: CurrencyList(
            selected: store.currency,
            onPick: (picked) async {
              if (picked.code == store.currency.code) return;
              final navigator = Navigator.of(context);
              final yes = await confirm(
                context,
                title: 'Change to ${picked.name}?',
                text:
                    'Your amounts keep their numbers and are not converted. '
                    '100 ${store.currency.code} becomes 100 ${picked.code}.',
                action: 'Change',
              );
              if (!yes) return;
              await store.setCurrency(picked.code);
              navigator.pop();
            },
          ),
        ),
      ),
    );
  }
}

/// Every currency, with a search field that stays at the top.
class CurrencyList extends StatefulWidget {
  const CurrencyList({
    super.key,
    this.fromRegion = false,
    required this.selected,
    required this.onPick,
  });

  /// Whether the first one was found from the phone's region.
  final bool fromRegion;
  final Currency selected;
  final ValueChanged<Currency> onPick;

  @override
  State<CurrencyList> createState() => _CurrencyListState();
}

class _CurrencyListState extends State<CurrencyList> {
  String _query = '';

  /// The one in use when the list opened stays at the top.
  late final Currency _first = widget.selected;

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    final found = [_first, ...currencies.where((x) => x.code != _first.code)]
        .where(
          (x) =>
              '${x.code} ${x.name} ${x.symbol}'.toLowerCase().contains(query),
        )
        .toList();
    return CustomScrollView(
      slivers: [
        PinnedHeaderSliver(
          child: ColoredBox(
            color: context.colors.bg,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search currencies',
                  prefixIcon: Center(widthFactor: 1, child: MagIcon('search')),
                ),
                onChanged: (text) => setState(() => _query = text),
              ),
            ),
          ),
        ),
        if (found.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
              child: Text(
                'No currency matches that. Try its three-letter code.',
                style: context.muted,
              ),
            ),
          )
        else
          SliverList.builder(
            itemCount: found.length,
            itemBuilder: (_, i) => _CurrencyRow(
              found[i],
              note: widget.fromRegion && found[i].code == _first.code
                  ? "${found[i].code}, from your phone's region"
                  : found[i].code,
              selected: found[i].code == widget.selected.code,
              onTap: () => widget.onPick(found[i]),
            ),
          ),
      ],
    );
  }
}

class _CurrencyRow extends StatelessWidget {
  const _CurrencyRow(
    this.currency, {
    required this.note,
    required this.selected,
    required this.onTap,
  });

  final Currency currency;
  final String note;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          selected: selected,
          selectedTileColor: c.tint,
          selectedColor: c.ink,
          leading: Container(
            width: 44,
            height: 44,
            padding: const EdgeInsets.all(4),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Brand.gold : c.bar,
              borderRadius: BorderRadius.circular(14),
            ),
            child: FittedBox(
              child: Text(
                currency.symbol,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: selected ? Brand.ink : c.ink,
                ),
              ),
            ),
          ),
          title: Text(
            currency.name,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Text(note, style: context.muted),
          trailing: selected ? MagIcon('check', color: c.link) : null,
          onTap: onTap,
        ),
      ),
    );
  }
}
