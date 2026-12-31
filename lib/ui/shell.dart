import 'dart:async';

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../data/phone_widgets.dart';
import '../domain/entry_filter.dart';
import '../domain/period.dart';
import 'analytics_screen.dart';
import 'app_lock.dart';
import 'approval.dart';
import 'backup_screen.dart';
import 'budget_screen.dart';
import 'entry_screen.dart';
import 'home_screen.dart';
import 'icons.dart';
import 'recurring_screen.dart';
import 'scope.dart';
import 'settings_screen.dart';
import 'theme.dart';
import 'transactions_screen.dart';

/// The four main screens, with the bar and the Add button below them.
class Shell extends StatefulWidget {
  const Shell({super.key});

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  Period _period = Period.monthOf(clock.now());
  EntryFilter _filter = const EntryFilter();
  late final AppLifecycleListener _opened;
  late final AppLock _lock = context.readLock;

  @override
  void initState() {
    super.initState();
    // The app may have been open since yesterday.
    _opened = AppLifecycleListener(
      onResume: () async {
        await context.readStore.catchUp();
        if (mounted) setState(() {});
      },
    );
    _lock.addListener(_unlocked);
    onWidgetTap(_tapped);
    openedWidget().then((tap) {
      if (tap != null) _tapped(tap);
      _lock.start();
    });
  }

  void _tapped(WidgetTap tap) {
    if (mounted && !_lock.takes(tap)) _openFromWidget(tap);
  }

  /// Opens what was tapped before the app was unlocked.
  void _unlocked() {
    if (_lock.takeTap() case final tap?) _tapped(tap);
  }

  /// Goes to what a widget or a notification was tapped for.
  void _openFromWidget(WidgetTap tap) {
    final place = tap.place;
    final navigator = Navigator.of(context);
    if (tap.adds) {
      final category = categoryOfTap(context.readStore, tap);
      if (continueEntry(category: category, type: tap.type)) return;
      openEntryScreen(context, category: category, type: tap.type);
    } else if (tap.decides || tap.showsInterest || tap.account != null) {
      unawaited(_decide(tap));
    } else if (_places.contains(place)) {
      // A record that is being typed stays where it is, and so does a screen
      // that would ask before it is left, like a budget with changes.
      var isBusy = false;
      navigator.popUntil((route) {
        isBusy =
            route is PageRoute &&
            (route.fullscreenDialog
                ? !isEmptyEntry(route)
                : !route.isFirst &&
                      route.popDisposition == RoutePopDisposition.doNotPop);
        return route.isFirst || isBusy;
      });
      if (isBusy) return;
      if (place == 'home') return setState(() => _tab = 0);
      if (place == 'analytics') return setState(() => _tab = 2);
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => switch (place) {
            'recurring' => const RecurringScreen(),
            'backup' => const BackupScreen(),
            _ => const BudgetScreen(),
          },
        ),
      );
    }
  }

  static const _places = {'home', 'analytics', 'budget', 'recurring', 'backup'};

  /// Approves, skips or shows a record from its notification, wherever the app
  /// is.
  Future<void> _decide(WidgetTap tap) async {
    // The record is made when the app is opened, which can be just now.
    await context.readStore.catchUp();
    if (!mounted || _lock.isLocked) return;
    await decideFromReminder(context, tap);
  }

  @override
  void dispose() {
    onWidgetTap(null);
    _lock.removeListener(_unlocked);
    _opened.dispose();
    super.dispose();
  }

  void _openTransactions([
    EntryFilter filter = const EntryFilter(),
    Period? period,
  ]) => setState(() {
    _tab = 1;
    _filter = filter;
    _period = period ?? Period.monthOf(clock.now());
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return PopScope(
      canPop: _tab == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) setState(() => _tab = 0);
      },
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: switch (_tab) {
            0 => HomeScreen(openTransactions: _openTransactions),
            1 => TransactionsScreen(
              period: _period,
              filter: _filter,
              onPeriod: (p) => setState(() => _period = p),
              onFilter: (f) => setState(() => _filter = f),
            ),
            2 => AnalyticsScreen(openTransactions: _openTransactions),
            _ => const SettingsScreen(),
          },
        ),
        floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
        floatingActionButton: MediaQuery.viewInsetsOf(context).bottom > 0
            ? null
            : SizedBox.square(
                dimension: 62,
                child: FloatingActionButton(
                  heroTag: null,
                  tooltip: 'Add a transaction',
                  shape: const CircleBorder(),
                  backgroundColor: c.main,
                  foregroundColor: c.onMain,
                  elevation: 4,
                  onPressed: () => openEntryScreen(context),
                  child: MagIcon('plus', size: 28, color: c.onMain),
                ),
              ),
        bottomNavigationBar: BottomAppBar(
          color: c.card,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.black,
          elevation: 8,
          height: 68,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          shape: const CircularNotchedRectangle(),
          notchMargin: 7,
          child: Row(
            children: [
              _item(0, 'home', 'Home'),
              _item(1, 'list', 'Transactions'),
              const SizedBox(width: 78),
              _item(2, 'chart', 'Analytics'),
              _item(3, 'sliders', 'Settings'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _item(int tab, String icon, String label) {
    final on = tab == _tab;
    final color = on ? context.colors.link : context.colors.mute;
    return Expanded(
      child: Semantics(
        selected: on,
        button: true,
        child: InkResponse(
          onTap: () => tab == 1 && !on
              ? _openTransactions()
              : setState(() => _tab = tab),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 3,
            children: [
              MagIcon(icon, color: color),
              // The longest one has no room to grow, so the others stop early,
              // which keeps the four close to one size.
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  textScaler: MediaQuery.textScalerOf(context)
                      .clamp(maxScaleFactor: 1.15),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
