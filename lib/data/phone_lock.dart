import 'package:flutter/services.dart';

const _channel = MethodChannel('magpence/lock');

/// How the person answered the phone's own prompt. [none] means that the phone
/// has no screen lock to ask for.
enum LockAnswer { passed, cancelled, none }

/// Something that the app opened on top of itself. Coming back from it isn't
/// coming back to the app, unless it took longer than [allowed]. That is short,
/// as whoever closes it before then is in the app without unlocking.
enum Errand {
  prompt(Duration(minutes: 1)),
  picker(Duration(minutes: 2));

  const Errand(this.allowed);

  final Duration allowed;
}

/// Shows the phone's own prompt for a fingerprint, face or PIN.
Future<LockAnswer> askPhoneLock(String title) async =>
    LockAnswer.values.asNameMap()[await _ask<String>('ask', title)] ??
    LockAnswer.cancelled;

/// Tells the phone what to keep out of sight while the app isn't open, and
/// whether the lock [isCovered] the app now, so that going back is up to it.
Future<void> protect({
  required bool on,
  required bool hidesRecents,
  required bool isCovered,
  required int colour,
}) => _ask('protect', {
  'on': on,
  'hidesRecents': hidesRecents,
  'isCovered': isCovered,
  'colour': colour,
});

/// Goes to the home screen of the phone, with everything left as it is. The
/// phone shows [message] there for a moment.
Future<void> leaveApp([String? message]) => _ask('leave', message);

/// Whether hiding the app in the list of recent apps stops screenshots too.
Future<bool> hidingStopsScreenshots() async =>
    await _ask<bool>('stopsScreenshots') ?? false;

/// Opens the settings where a screen lock can be set.
Future<void> openLockSettings() => _ask('openSettings');

/// Calls [onBack] when the app is opened again, before anything else happens,
/// and [goBack] for the back button while the lock covers the app. The phone
/// keeps the app out of sight until the future of [onBack] is done.
void listenToPhoneLock({
  required Future<void> Function(Duration away, Errand? errand) onBack,
  required void Function() goBack,
}) => _channel.setMethodCallHandler((call) async {
  switch (call.method) {
    case 'back':
      final details = call.arguments as Map;
      await onBack(
        Duration(milliseconds: details['away'] as int),
        Errand.values.asNameMap()[details['errand']],
      );
    case 'goBack':
      goBack();
  }
});

void stopListeningToPhoneLock() => _channel.setMethodCallHandler(null);

/// Null where there is no such lock, as in a test.
Future<T?> _ask<T>(String method, [Object? details]) async {
  try {
    return await _channel.invokeMethod<T>(method, details);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}
