import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Stands in for the phone's own screens for saving and opening files.
class FakeFiles {
  FakeFiles(this._tester) {
    final messenger = _tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(_channel, _answer);
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  }

  static const _channel = MethodChannel('magpence/files');
  final WidgetTester _tester;

  /// What was saved last.
  String? name;
  Uint8List? bytes;

  /// Whether the person goes back without picking anything.
  bool cancels = false;

  /// The code of an error to answer with.
  String? fails;

  /// The files that the phone kept after a save that didn't finish.
  final kept = <Map<String, Object?>>[];

  void hold(String name, String text) {
    this.name = name;
    bytes = utf8.encode(text);
  }

  Future<Object?> _answer(MethodCall call) async {
    if (call.method == 'kept') return kept;
    if (fails != null) throw PlatformException(code: fails!);
    if (call.method == 'dropKept') {
      kept.removeWhere((f) => f['id'] == call.arguments);
      return null;
    }
    if (call.method == 'open') {
      return cancels ? null : {'name': name, 'bytes': bytes};
    }
    if (cancels) return false;
    final arguments = call.arguments as Map;
    name = arguments['name'] as String;
    if (call.method == 'saveKept') {
      kept.removeWhere((f) => f['id'] == arguments['id']);
      return true;
    }
    bytes = arguments['bytes'] as Uint8List;
    return true;
  }
}
