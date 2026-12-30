import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/store.dart';
import 'ui/app_lock.dart';
import 'ui/scope.dart';
import 'ui/shell.dart';
import 'ui/theme.dart';
import 'ui/welcome_screen.dart';

class MagpenceApp extends StatefulWidget {
  const MagpenceApp({super.key, required this.store});

  final AppStore store;

  @override
  State<MagpenceApp> createState() => _MagpenceAppState();
}

class _MagpenceAppState extends State<MagpenceApp> {
  late final AppLock _lock;

  @override
  void initState() {
    super.initState();
    _lock = AppLock(widget.store);
  }

  @override
  void dispose() {
    _lock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => StoreScope(
    store: widget.store,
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
            // Clear bars at the top and bottom, which show the page behind
            // them, with icons that stand out on it.
            final dark = Theme.of(context).brightness == Brightness.dark;
            final icons = dark ? Brightness.light : Brightness.dark;
            return AnnotatedRegion(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness: icons,
                statusBarBrightness: Theme.of(context).brightness,
                systemNavigationBarColor: Colors.transparent,
                systemNavigationBarContrastEnforced: false,
                systemNavigationBarIconBrightness: icons,
              ),
              child: LockGate(lock: _lock, child: child!),
            );
          },
          home: store.isSetUp ? const Shell() : const WelcomeScreen(),
        );
      },
    ),
  );
}
