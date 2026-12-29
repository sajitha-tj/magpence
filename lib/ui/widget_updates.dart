import 'dart:async';

import 'package:flutter/widgets.dart';

import '../data/phone_widgets.dart';
import '../data/store.dart';
import 'widget_data.dart';

/// Keeps the widgets on the home screen the same as the app: after every
/// change, and whenever the app is opened or left.
class WidgetUpdates {
  WidgetUpdates(this._store) {
    _store.addListener(_soon);
    _life = AppLifecycleListener(onResume: _soon, onPause: _now);
    _now();
  }

  final AppStore _store;
  late final AppLifecycleListener _life;
  Timer? _timer;
  String? _last;

  /// Several changes in a row are written down once.
  void _soon() {
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 300), _now);
  }

  void _now() {
    _timer?.cancel();
    if (!_store.isSetUp) return;
    final data = widgetData(_store);
    if (data == _last) return;
    _last = data;
    unawaited(updateWidgets(data));
  }

  void dispose() {
    _timer?.cancel();
    _store.removeListener(_soon);
    _life.dispose();
  }
}
