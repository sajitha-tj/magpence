import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show AppLifecycleState;

/// Stands in for the lock of the phone, and for leaving the app.
class FakeLock {
  FakeLock({this.opened}) {
    final messenger = _messenger;
    // As it is on a phone once the app has been opened.
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged(
      AppLifecycleState.resumed,
    );
    messenger
      ..setMockMethodCallHandler(_channel, _answer)
      ..setMockMethodCallHandler(_widgets, (call) async {
        return call.method == 'opened' ? opened : null;
      });
    addTearDown(() {
      messenger
        ..setMockMethodCallHandler(_channel, null)
        ..setMockMethodCallHandler(_widgets, null);
    });
  }

  static const _channel = MethodChannel('magpence/lock');
  static const _widgets = MethodChannel('magpence/widgets');
  static TestDefaultBinaryMessenger get _messenger =>
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  /// The tap on a widget that started the app.
  final String? opened;

  /// What the person does with the prompt: `passed`, `cancelled` or `none`.
  /// Null leaves it open until [finish].
  String? answer = 'cancelled';
  Completer<String>? _open;

  /// The titles of the prompts that were shown.
  final asked = <String>[];

  /// What the phone was told last to keep out of sight.
  Map<Object?, Object?> protected = const {};

  /// The messages with which the app went to the home screen.
  final left = <String?>[];
  int openedSettings = 0;
  bool stopsScreenshots = false;

  void finish(String answer) => _open!.complete(answer);

  Future<Object?> _answer(MethodCall call) async {
    switch (call.method) {
      case 'ask':
        asked.add(call.arguments as String);
        return answer ?? (_open = Completer()).future;
      case 'protect':
        protected = call.arguments as Map;
      case 'leave':
        left.add(call.arguments as String?);
      case 'openSettings':
        openedSettings++;
      case 'stopsScreenshots':
        return stopsScreenshots;
    }
    return null;
  }

  Future<void> _send(MethodChannel channel, String method, [Object? details]) =>
      _messenger.handlePlatformMessage(
        channel.name,
        channel.codec.encodeMethodCall(MethodCall(method, details)),
        null,
      );

  /// Leaves the app and comes back after [away], by [tapping] a widget or
  /// not. [shown] is called for the first frame after that. With [blinks] the
  /// phone stops and starts the app once more on the way.
  Future<void> leave(
    WidgetTester tester,
    Duration away, {
    String? errand,
    String? tapping,
    bool blinks = false,
    void Function()? whileAway,
    void Function()? shown,
  }) async {
    final binding = tester.binding;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    whileAway?.call();
    unawaited(
      _send(_channel, 'back', {'away': away.inMilliseconds, 'errand': errand}),
    );
    if (tapping != null) unawaited(_send(_widgets, 'open', tapping));
    if (blinks) unawaited(_send(_channel, 'back', {'away': 23}));
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      binding.handleAppLifecycleStateChanged(state);
    }
    await tester.pump();
    shown?.call();
    await tester.pumpAndSettle();
  }

  /// The back gesture, as newer phones tell of it while the app is covered.
  Future<void> goBack(WidgetTester tester) async {
    unawaited(_send(_channel, 'goBack'));
    await tester.pumpAndSettle();
  }
}
