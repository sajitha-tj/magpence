import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/store.dart';
import 'ui/currency_screen.dart';
import 'ui/scope.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';

class MagpenceApp extends StatelessWidget {
  const MagpenceApp({super.key, required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) => StoreScope(
    store: store,
    child: Builder(
      builder: (context) {
        final store = context.store;
        final (light, dark) = palettes[store.theme] ?? palettes['magpie']!;
        return MaterialApp(
          title: 'Magpence',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(light, Brightness.light),
          darkTheme: buildTheme(dark, Brightness.dark),
          themeMode: switch (store.brightness) {
            'light' => ThemeMode.light,
            'dark' => ThemeMode.dark,
            _ => ThemeMode.system,
          },
          builder: (context, child) {
            // Clear bars at the top and bottom, with icons that show up on
            // the colour behind them.
            final dark = Theme.of(context).brightness == Brightness.dark;
            final icons = dark ? Brightness.light : Brightness.dark;
            return AnnotatedRegion(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: icons,
                statusBarBrightness: Theme.of(context).brightness,
                systemNavigationBarColor: context.colors.card,
                systemNavigationBarIconBrightness: icons,
              ),
              child: child!,
            );
          },
          home: store.isSetUp ? const Shell() : const WelcomeScreen(),
        );
      },
    ),
  );
}
