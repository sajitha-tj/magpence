import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'data/database.dart';
import 'data/store.dart';
import 'ui/about_screen.dart';
import 'ui/widget_updates.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Newer versions of Android always draw behind the bars. This makes older
  // ones the same.
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  registerOwnLicence();
  final store = AppStore(AppDatabase());
  await store.load();
  WidgetUpdates(store);
  ReminderUpdates(store);
  runApp(MagpenceApp(store: store));
}
