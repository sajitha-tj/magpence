import 'package:flutter/widgets.dart';

import '../data/store.dart';

/// Hands the store to every screen, and rebuilds the ones that use it when
/// something changes.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
    : super(notifier: store);
}

extension StoreOf on BuildContext {
  /// The store, for use while building. The widget rebuilds with it.
  AppStore get store =>
      dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// The store, for use in a tap handler.
  AppStore get readStore =>
      getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
