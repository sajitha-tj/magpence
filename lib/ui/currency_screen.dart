import 'package:material_ui/material_ui.dart';

import '../domain/currencies.dart';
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

class CurrencyList extends StatefulWidget {
  const CurrencyList({
    super.key,
    this.header = const [],
    required this.selected,
    required this.onPick,
  });

  /// Shown above the search field. It scrolls away with the list, which leaves
  /// room on a small phone or with large text.
  final List<Widget> header;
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
    final c = context.colors;
    final query = _query.trim().toLowerCase();
    final found = [_first, ...currencies.where((x) => x.code != _first.code)]
        .where(
          (x) =>
              '${x.code} ${x.name} ${x.symbol}'.toLowerCase().contains(query),
        )
        .toList();
    Widget row(int i) {
      final x = found[i];
      return Material(
        color: c.card,
        clipBehavior: Clip.antiAlias,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(i == 0 ? 20 : 0),
          bottom: Radius.circular(i == found.length - 1 ? 20 : 0),
        ),
        child: ListTile(
          selected: x.code == widget.selected.code,
          selectedTileColor: c.tint,
          selectedColor: c.ink,
          title: Text(x.name),
          subtitle: Text(x.code, style: context.muted),
          trailing: Text(x.symbol, style: context.amount),
          onTap: () => widget.onPick(x),
        ),
      );
    }

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: widget.header,
          ),
        ),
        PinnedHeaderSliver(
          child: ColoredBox(
            color: c.bg,
            child: Padding(
              padding: EdgeInsets.only(
                top: widget.header.isEmpty ? 0 : 12,
                bottom: 12,
              ),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Search currencies',
                ),
                onChanged: (text) => setState(() => _query = text),
              ),
            ),
          ),
        ),
        if (found.isEmpty)
          const SliverToBoxAdapter(
            child: EmptyNote(
              'Nothing found',
              'Try the country or the code, like LKR.',
            ),
          )
        else
          SliverList.builder(
            itemCount: found.length,
            itemBuilder: (_, i) => row(i),
          ),
      ],
    );
  }
}
