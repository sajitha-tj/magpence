import 'package:flutter/services.dart';

const _channel = MethodChannel('magpence/reminders');

/// Hands the phone every reminder for the days to come, and what the ones that
/// it shows now should say. It takes away those that no longer hold. This fails
/// when the phone couldn't do it, so that it can be tried again.
Future<void> updateReminders(String data) =>
    _channel.invokeMethod('update', data);

/// Whether the phone lets the app send notifications. Null where there are
/// none, as in a test.
Future<bool?> canRemind() => _ask('allowed');

/// Has the phone ask whether the app may send notifications, if it still does.
Future<void> askToRemind() => _ask('ask');

/// Opens the settings where notifications can be allowed.
Future<void> openReminderSettings() => _ask('openSettings');

/// A reminder that can't be sent must never get in the way of the app itself.
Future<T?> _ask<T>(String method, [Object? details]) async {
  try {
    return await _channel.invokeMethod<T>(method, details);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}
