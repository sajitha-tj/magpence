import 'package:material_ui/material_ui.dart';

import '../domain/currencies.dart';
import 'currency_screen.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// What a new user sees: a few pages about what the app does, and then the
/// choice of currency.
class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  static const _pages = [
    _Page(
      'Welcome to Magpence',
      'See what you spend, what you earn and what you keep.',
      _LogoPicture(),
    ),
    _Page(
      'Add a record in seconds',
      'Type an amount or a whole sum, pick a category, and save. Notes and '
          'tags help you find it later.',
      _AddPicture(),
    ),
    _Page(
      'Know where it goes',
      'Home adds up each month and shows the categories that cost the most.',
      _CategoriesPicture(),
    ),
    _Page(
      'All your accounts together',
      'Keep cash, bank and cards side by side. Moving money between them does '
          'not count as spending.',
      _AccountsPicture(),
    ),
    _Page(
      'It stays on your phone',
      'There is nothing to sign up for, and it works without the internet.',
      _PrivatePicture(),
    ),
  ];

  final _controller = PageController();
  int _page = 0;
  late Currency _currency = currencyForCountry(
    WidgetsBinding.instance.platformDispatcher.locale.countryCode,
  );

  bool get _last => _page == _pages.length;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int page) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.jumpToPage(page);
    } else {
      _controller.animateToPage(
        page,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PopScope(
      canPop: _page == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) _go(_page - 1);
      },
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 12,
              children: [
                Expanded(
                  child: PageView(
                    controller: _controller,
                    onPageChanged: (page) => setState(() => _page = page),
                    children: [
                      ..._pages,
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: CurrencyList(
                          header: [
                            Text(
                              'Which currency do you use?',
                              style: context.heading,
                            ),
                            Text(
                              'You can change it later in Settings.',
                              style: TextStyle(fontSize: 15, color: c.mute),
                            ),
                          ],
                          selected: _currency,
                          onPick: (currency) =>
                              setState(() => _currency = currency),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!_last) _Dots(count: _pages.length + 1, page: _page),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _last
                      ? FilledButton(
                          onPressed: () =>
                              context.readStore.setCurrency(_currency.code),
                          child: Text('Continue with ${_currency.name}'),
                        )
                      : Row(
                          spacing: 12,
                          children: [
                            TextButton(
                              onPressed: () => _go(_pages.length),
                              child: const Text('Skip'),
                            ),
                            Expanded(
                              child: FilledButton(
                                onPressed: () => _go(_page + 1),
                                child: const Text('Next'),
                              ),
                            ),
                          ],
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.page});

  final int count;
  final int page;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Page ${page + 1} of $count',
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      spacing: 6,
      children: [
        for (var i = 0; i < count; i++)
          Container(
            width: i == page ? 22 : 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == page ? context.colors.link : context.colors.line,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
      ],
    ),
  );
}

/// A picture with a title and a sentence or two below it.
class _Page extends StatelessWidget {
  const _Page(this.title, this.text, this.picture);

  final String title;
  final String text;
  final Widget picture;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: box.maxHeight),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // The pictures are examples, and mean nothing when read out.
            ExcludeSemantics(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 340),
                child: picture,
              ),
            ),
            const SizedBox(height: 32),
            Text(title, textAlign: TextAlign.center, style: context.heading),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                height: 1.4,
                color: context.colors.mute,
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _LogoPicture extends StatelessWidget {
  const _LogoPicture();

  @override
  Widget build(BuildContext context) => const MagpieLogo(size: 144);
}

class _AddPicture extends StatelessWidget {
  const _AddPicture();

  @override
  Widget build(BuildContext context) => Panel(
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text('1450+780', style: context.muted.copyWith(fontSize: 15)),
          Text('2,230', style: context.amount.copyWith(fontSize: 44)),
        ],
      ),
      const Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 12,
        children: [
          CategoryBadge('expense-food'),
          CategoryBadge('expense-groceries'),
          CategoryBadge('expense-transport'),
          CategoryBadge('expense-housing'),
          CategoryBadge('expense-shopping'),
        ],
      ),
    ],
  );
}

class _CategoriesPicture extends StatelessWidget {
  const _CategoriesPicture();

  @override
  Widget build(BuildContext context) {
    final store = context.store;
    return Panel(
      children: [
        for (final (id, share) in const [
          ('expense-housing', 1.0),
          ('expense-groceries', 0.62),
          ('expense-food', 0.4),
          ('expense-transport', 0.22),
        ])
          Row(
            spacing: 12,
            children: [
              CategoryBadge(id),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 6,
                  children: [
                    Text(store.category(id)?.name ?? ''),
                    ShareBar(
                      fraction: share,
                      color: Color(store.category(id)?.color ?? 0),
                    ),
                  ],
                ),
              ),
            ],
          ),
      ],
    );
  }
}

class _AccountsPicture extends StatelessWidget {
  const _AccountsPicture();

  @override
  Widget build(BuildContext context) => Panel(
    children: [
      for (final (icon, name, balance) in const [
        ('wallet', 'Cash', '8,450'),
        ('bank', 'Bank', '142,000'),
        ('card', 'Card', '−12,300'),
      ])
        Row(
          spacing: 12,
          children: [
            IconBadge(icon, context.colors.link),
            Expanded(child: Text(name)),
            Text(
              balance,
              style: context.amount.copyWith(
                color: balance.startsWith('−') ? context.colors.expense : null,
              ),
            ),
          ],
        ),
    ],
  );
}

class _PrivatePicture extends StatelessWidget {
  const _PrivatePicture();

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    spacing: 16,
    children: [
      IconBadge('phone', context.colors.link, size: 112, iconSize: 60),
      IconBadge('shield', context.colors.income, size: 112, iconSize: 60),
    ],
  );
}
