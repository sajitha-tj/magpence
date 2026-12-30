import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../data/phone_reminders.dart';
import '../data/phone_widgets.dart';
import '../data/store.dart';
import 'reminder_data.dart';
import 'widget_data.dart';

/// Keeps what the phone shows outside the app the same as the app: after every
/// change, and whenever the app is opened or left.
abstract class _PhoneUpdates {
  _PhoneUpdates(this._store) {
    _store.addListener(_soon);
    _life = AppLifecycleListener(onResume: _soon, onPause: _now);
    unawaited(_now());
  }

  final AppStore _store;
  late final AppLifecycleListener _life;
  Timer? _timer;
  String? _last;

  String _read(AppStore store);
  Future<void> _send(String data);

  /// Several changes in a row are written down once.
  void _soon() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 300), _now);
  }

  /// Never fails, as this runs before the first screen and after every change,
  /// and the app has to work without it. What the phone has then stays as it
  /// is, and the next change or opening of the app tries again.
  Future<void> _now() async {
    _timer?.cancel();
    try {
      if (!_store.isSetUp) return;
      final data = _read(_store);
      if (data == _last) return;
      _last = data;
      await _send(data);
    } catch (e) {
      _last = null;
      if (kDebugMode) debugPrint('$runtimeType: $e');
    }
  }

  void dispose() {
    _timer?.cancel();
    _store.removeListener(_soon);
    _life.dispose();
  }
}

/// The widgets on the home screen.
class WidgetUpdates extends _PhoneUpdates {
  WidgetUpdates(super._store);

  @override
  String _read(AppStore store) => widgetData(store);

  @override
  Future<void> _send(String data) => updateWidgets(data);
}

/// The reminders that the phone sends, and the ones that it shows now.
class ReminderUpdates extends _PhoneUpdates {
  ReminderUpdates(super._store);

  @override
  String _read(AppStore store) => reminderData(store);

  @override
  Future<void> _send(String data) => updateReminders(data);
}
