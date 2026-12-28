import 'package:material_ui/material_ui.dart';

import '../domain/currencies.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// The first screen a new user sees. It asks for the currency and nothing else.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  late Currency _currency = currencyForCountry(
    WidgetsBinding.instance.platformDispatcher.locale.countryCode,
  );

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: MagpieLogo(
                  size: 64,
                  background: c.logoBg,
                  wing: c.logoWing,
                ),
              ),
              Text('Welcome to Magpence', style: context.heading),
              Text(
                'Which currency do you use? You can change it later in '
                'Settings.',
                style: TextStyle(fontSize: 15, color: c.mute),
              ),
              Expanded(
                child: CurrencyList(
                  selected: _currency,
                  onPick: (currency) => setState(() => _currency = currency),
                ),
              ),
              FilledButton(
                onPressed: () => context.readStore.setCurrency(_currency.code),
                child: Text('Continue with ${_currency.name}'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
  const CurrencyList({super.key, required this.selected, required this.onPick});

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
    return Column(
      spacing: 12,
      children: [
        TextField(
          decoration: const InputDecoration(hintText: 'Search currencies'),
          onChanged: (text) => setState(() => _query = text),
        ),
        Expanded(
          child: found.isEmpty
              ? const Align(
                  alignment: Alignment.topCenter,
                  child: EmptyNote(
                    'Nothing found',
                    'Try the country or the code, like LKR.',
                  ),
                )
              : Material(
                  color: c.card,
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: ListView.builder(
                    itemCount: found.length,
                    itemBuilder: (context, i) {
                      final x = found[i];
                      final on = x.code == widget.selected.code;
                      return ListTile(
                        selected: on,
                        selectedTileColor: c.tint,
                        selectedColor: c.ink,
                        title: Text(x.name),
                        subtitle: Text(x.code, style: context.muted),
                        trailing: Text(x.symbol, style: context.amount),
                        onTap: () => widget.onPick(x),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
