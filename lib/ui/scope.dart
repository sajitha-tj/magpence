import 'package:flutter/widgets.dart';

import '../data/store.dart';

/// Hands the store to every screen, and rebuilds the ones that use it when
/// something changes.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
    : super(notifier: store);
}

/// Is around a screen that adds a record while the app is locked. Such a screen
/// must not show what is in the app already.
class AddingApart extends InheritedWidget {
  const AddingApart({super.key, required this.onSaved, required super.child});

  /// Says that the record was saved, in place of the screen itself: its own
  /// message would tell how the budget is doing.
  final VoidCallback onSaved;

  @override
  bool updateShouldNotify(AddingApart old) => false;
}

extension StoreOf on BuildContext {
  /// Null in the app itself.
  AddingApart? get addsApart => getInheritedWidgetOfExactType<AddingApart>();

  /// The store, for use while building. The widget rebuilds with it.
  AppStore get store =>
      dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;

  /// The store, for use in a tap handler.
  AppStore get readStore =>
      getInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}
