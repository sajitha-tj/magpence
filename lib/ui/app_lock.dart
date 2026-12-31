import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/phone_lock.dart';
import '../data/phone_widgets.dart';
import '../data/store.dart';
import '../domain/entry.dart';
import 'entry_screen.dart';
import 'icons.dart';
import 'scope.dart';
import 'theme.dart';
import 'widgets.dart';

/// Decides when the app is locked, and what is on the screen then: the lock, or
/// a record that is added from a widget without unlocking.
///
/// It is made before the app's own screens, so that it hears about the back
/// button before they do.
class AppLock extends ChangeNotifier with WidgetsBindingObserver {
  AppLock(this._store) : _isLocked = _store.appLock {
    _shouldAsk = _isLocked;
    _store.addListener(_protect);
    listenToPhoneLock(onBack: _onBack, goBack: _goBack);
    WidgetsBinding.instance.addObserver(this);
  }

  final AppStore _store;
  bool _isLocked;

  /// Whether the phone's prompt opens by itself. It does so once each time the
  /// lock screen appears, and not again after it was cancelled.
  late bool _shouldAsk;
  bool _isAsking = false;

  /// Whether it is known if a widget was tapped to start the app.
  bool _isStarted = false;

  /// A tap on the lock screen of the phone opens the app, and Android stops and
  /// starts it once more while that goes away. Nobody has left it then.
  static const _blink = Duration(seconds: 2);

  /// What to open once the app is unlocked.
  WidgetTap? _tap;
  _Apart? _apart;

  /// Whether the record that is added apart is behind the lock too, as it was
  /// left for too long with something typed in it.
  bool _apartIsLocked = false;

  bool get isLocked => _isLocked;

  /// Whether a record is being added apart from the app, and can be seen.
  bool get _showsApart => _apart != null && !(_isLocked && _apartIsLocked);
  bool get _showsLock => _isLocked && !_showsApart;
  bool get _coversApp => _isLocked || _apart != null;

  /// Shows a message in the app itself.
  void Function(String text)? _say;

  /// Behind the app while it is covered by the phone.
  Color? _colour;
  Object? _protected;

  void _protect() {
    final colour = _colour;
    if (colour == null) return;
    final now = (
      on: _store.appLock,
      hidesRecents: _store.hideInRecents,
      isCovered: _coversApp,
      colour: colour.toARGB32(),
    );
    if (now == _protected) return;
    _protected = now;
    unawaited(
      protect(
        on: now.on,
        hidesRecents: now.hidesRecents,
        isCovered: now.isCovered,
        colour: now.colour,
      ),
    );
  }

  @override
  void notifyListeners() {
    super.notifyListeners();
    _protect();
  }

  /// Goes on once it is known what the app was started for.
  void start() {
    _isStarted = true;
    _askByItself();
  }

  // Leaving and coming back

  /// Locks the app when it was [away] for too long. Done when the screen shows
  /// what it should.
  Future<void> _onBack(Duration away, Errand? errand) async {
    if (!_store.appLock) return;
    final after = Duration(minutes: _store.lockAfter);
    final allowed = errand != null && errand.allowed > after
        ? errand.allowed
        : after;
    final isLate = away >= allowed;
    // The lock screen appears again, unless this is from its own prompt.
    if (_isLocked && (errand == null || away >= errand.allowed)) {
      _shouldAsk = true;
      if (away > _blink) _tap = null;
    }
    if (isLate) {
      if (!_isLocked) _isLocked = _shouldAsk = true;
      if (_apart != null) {
        if (isEmptyEntryOpen) {
          _apart = null;
        } else {
          _apartIsLocked = true;
        }
      }
    }
    notifyListeners();
    final binding = WidgetsBinding.instance;
    // The first of these can still be on its way to the screen.
    await binding.endOfFrame;
    await binding.endOfFrame;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _askByItself();
  }

  @override
  Future<bool> didPopRoute() async {
    if (!_coversApp) return false;
    _goBack();
    return true;
  }

  void _goBack() {
    if (_showsApart) {
      _apart!.navigator.currentState?.maybePop();
    } else if (_isLocked) {
      unawaited(leaveApp());
    }
  }

  // The phone's prompt

  void _askByItself() {
    if (!_shouldAsk ||
        !_isStarted ||
        !_showsLock ||
        _isAsking ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    unawaited(unlock());
  }

  Future<LockAnswer> _ask(String title) async {
    if (_isAsking) return LockAnswer.cancelled;
    _isAsking = true;
    _shouldAsk = false;
    try {
      return await askPhoneLock(title);
    } finally {
      _isAsking = false;
    }
  }

  Future<void> unlock() async {
    if (!_isLocked) return;
    switch (await _ask('Unlock Magpence')) {
      case LockAnswer.passed:
        _open();
      case LockAnswer.none:
        await _turnOffWithoutPhoneLock();
      case LockAnswer.cancelled:
        // Unlocking later is for something else, so nothing changes then.
        if (_tap?.decides ?? false) _tap = null;
    }
  }

  /// Nobody could get in any more, as there is nothing left to ask for.
  Future<void> _turnOffWithoutPhoneLock() async {
    await _store.setAppLock(false);
    _open();
    _say?.call(
      'Your phone has no screen lock any more, so App lock was turned off.',
    );
  }

  void _open() {
    _isLocked = _shouldAsk = _apartIsLocked = false;
    notifyListeners();
  }

  /// Turns the lock on or off, if the person passes the phone's prompt.
  Future<LockAnswer> turn({required bool on}) async {
    final answer = await _ask('Turn ${on ? 'on' : 'off'} App lock');
    if (answer == LockAnswer.passed) {
      await _store.setAppLock(on);
      _open();
    } else if (answer == LockAnswer.none && !on) {
      await _turnOffWithoutPhoneLock();
    }
    return answer;
  }

  // Widgets

  /// What was tapped while the app was locked, once it is unlocked.
  WidgetTap? takeTap() {
    if (_isLocked) return null;
    final tap = _tap;
    _tap = null;
    return tap;
  }

  /// Whether the tap on a widget or a notification is dealt with here, and not
  /// by the app.
  bool takes(WidgetTap tap) {
    if (!_coversApp) return false;
    if (_showsApart) {
      if (isEmptyEntryOpen) {
        _apart = null;
        if (!_isLocked) {
          notifyListeners();
          return false;
        }
      } else if (tap.adds) {
        continueEntry(category: categoryOfTap(_store, tap), type: tap.type);
        return true;
      } else if (!_isLocked) {
        // What was typed stays, as it does in the app.
        if (tap.decides || tap.showsInterest || tap.account != null) {
          final done = switch (tap.place) {
            'approve' => 'approved',
            'skip' => 'skipped',
            _ => 'opened',
          };
          if (_apart!.messenger.currentState case final messenger?) {
            say(
              messenger,
              'Not $done. Finish this record first.',
              above: roomForSave,
            );
          }
        }
        return true;
      } else {
        _apartIsLocked = true;
      }
    }
    if (tap.adds &&
        _apart == null &&
        _store.addWithoutUnlocking &&
        closeEmptyEntry()) {
      _apart = _Apart(categoryOfTap(_store, tap), tap.type);
      _shouldAsk = false;
    } else {
      _tap = tap;
      _shouldAsk = true;
    }
    notifyListeners();
    _askByItself();
    return true;
  }

  /// The record that was added apart is saved or closed.
  void _closeApart(_Apart apart) {
    if (_apart != apart) return;
    _apart = null;
    _apartIsLocked = false;
    notifyListeners();
    final message = apart.isSaved ? 'Saved' : null;
    if (_isLocked) {
      unawaited(leaveApp(message));
    } else if (message != null) {
      _say?.call(message);
    }
  }

  @override
  void dispose() {
    stopListeningToPhoneLock();
    WidgetsBinding.instance.removeObserver(this);
    _store.removeListener(_protect);
    super.dispose();
  }
}

class _LockScope extends InheritedWidget {
  const _LockScope(this.lock, {required super.child});

  final AppLock lock;

  @override
  bool updateShouldNotify(_LockScope old) => lock != old.lock;
}

extension LockOf on BuildContext {
  AppLock get readLock => getInheritedWidgetOfExactType<_LockScope>()!.lock;
}

/// Puts the lock over the whole app: every screen, dialog and message in it.
/// What is behind keeps its state, and nothing can see or reach it.
class LockGate extends StatefulWidget {
  const LockGate({super.key, required this.lock, required this.child});

  final AppLock lock;
  final Widget child;

  @override
  State<LockGate> createState() => _LockGateState();
}

class _LockGateState extends State<LockGate> {
  AppLock get _lock => widget.lock;

  @override
  void initState() {
    super.initState();
    _lock._say = (text) {
      if (mounted) say(ScaffoldMessenger.of(context), text);
    };
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _lock
      .._colour = context.colors.bg
      .._protect();
  }

  @override
  Widget build(BuildContext context) => _LockScope(
    _lock,
    child: ListenableBuilder(
      listenable: _lock,
      child: widget.child,
      builder: (context, app) => Stack(
        fit: StackFit.expand,
        children: [
          _Behind(isHidden: _lock._coversApp, child: app!),
          if (_lock._apart case final apart?)
            _Behind(
              key: ObjectKey(apart),
              isHidden: !_lock._showsApart,
              child: _ApartScreen(_lock, apart),
            ),
          if (_lock._showsLock)
            LockScreen(key: const ValueKey('lock'), onUnlock: _lock.unlock),
        ],
      ),
    ),
  );
}

/// Something that may be behind the lock. Then it isn't drawn, and neither a
/// finger, a screen reader nor the keyboard can reach it.
class _Behind extends StatelessWidget {
  const _Behind({super.key, required this.isHidden, required this.child});

  final bool isHidden;
  final Widget child;

  @override
  Widget build(BuildContext context) => Offstage(
    offstage: isHidden,
    child: ExcludeFocus(excluding: isHidden, child: child),
  );
}

class LockScreen extends StatelessWidget {
  const LockScreen({super.key, required this.onUnlock});

  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final icons = dark ? Brightness.light : Brightness.dark;
    return AnnotatedRegion(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        statusBarBrightness: Theme.of(context).brightness,
        systemNavigationBarColor: c.bg,
        systemNavigationBarIconBrightness: icons,
      ),
      child: Material(
        color: c.bg,
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Expanded(
                  child: Center(
                    child: SingleChildScrollView(
                      child: Column(
                        spacing: 20,
                        children: [
                          const MagpieLogo(size: 92),
                          Text(
                            'Magpence is locked',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.4,
                              color: c.ink,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                FilledButton.icon(
                  onPressed: onUnlock,
                  icon: MagIcon('lock', size: 20, color: c.onMain),
                  label: const Text('Unlock'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A record that is added apart from the app.
class _Apart {
  _Apart(this.category, this.type);

  final String? category;
  final EntryType type;
  final navigator = GlobalKey<NavigatorState>();
  final messenger = GlobalKey<ScaffoldMessengerState>();
  bool isSaved = false;
}

/// The Add screen on its own. It has its own place for the pickers and messages
/// that it opens, so none of them can lead into the app.
class _ApartScreen extends StatefulWidget {
  const _ApartScreen(this.lock, this.apart);

  final AppLock lock;
  final _Apart apart;

  @override
  State<_ApartScreen> createState() => _ApartScreenState();
}

class _ApartScreenState extends State<_ApartScreen> {
  late final _closing = _WhenClosed(
    () => widget.lock._closeApart(widget.apart),
  );

  @override
  Widget build(BuildContext context) => AddingApart(
    onSaved: () => widget.apart.isSaved = true,
    // The app's own screens tell the phone about the back button.
    child: NotificationListener<NavigationNotification>(
      onNotification: (_) => true,
      child: HeroControllerScope.none(
        child: ScaffoldMessenger(
          key: widget.apart.messenger,
          child: Navigator(
            key: widget.apart.navigator,
            observers: [_closing],
            onGenerateInitialRoutes: (_, _) => [
              // Never seen, as closing the one above it closes all of this.
              PageRouteBuilder<void>(
                pageBuilder: (_, _, _) => const SizedBox(),
              ),
              MaterialPageRoute<void>(
                fullscreenDialog: true,
                builder: (_) => EntryScreen(
                  category: widget.apart.category,
                  type: widget.apart.type,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Calls [onClosed] when only the first screen is left.
class _WhenClosed extends NavigatorObserver {
  _WhenClosed(this.onClosed);

  final VoidCallback onClosed;

  void _check(Route<dynamic>? left) {
    // The navigator isn't done with it yet.
    if (left?.isFirst ?? false) scheduleMicrotask(onClosed);
  }

  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _check(previousRoute);

  @override
  void didRemove(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _check(previousRoute);
}
