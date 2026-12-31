import 'package:flutter/services.dart';

import '../domain/entry.dart';

const _channel = MethodChannel('magpence/widgets');

/// The widgets that the app has for the home screen. Android knows them by
/// these names too.
enum PhoneWidget {
  days('Day by day', 'Safe to spend, with a bar for each day', 368, 176),
  bar('Budget left', 'Safe to spend, and how much is used', 368, 176),
  month('This month', 'Income, expenses and what you saved', 368, 176),
  spending('Spending this year', 'Each month, and your average', 368, 176),
  money('Money over time', 'The change since you started', 368, 176),
  add('Quick add button', 'Opens the Add screen', 80, 80),
  categories(
    'Quick add with categories',
    'Opens it with the category picked',
    368,
    84,
  );

  const PhoneWidget(this.label, this.about, this.width, this.height);

  final String label;
  final String about;

  /// The size of its picture.
  final int width, height;
}

/// What a tap on a widget or a notification asks for: `add`, `add` with the ID
/// of a category, `income`, or a place in the app such as `budget`. `approve`
/// and `skip` come with the ID of a recurring record and the date, and so does
/// `interest`, which only shows the record. `matured` comes with the ID of an
/// account.
class WidgetTap {
  WidgetTap(String link) : this._(link.split(':'));
  WidgetTap._(this._parts);

  final List<String> _parts;

  String get place => _parts.first;
  bool get adds => place == 'add' || place == 'income';
  String? get category => place == 'add' ? _parts.elementAtOrNull(1) : null;
  EntryType get type =>
      place == 'income' ? EntryType.income : EntryType.expense;

  /// Whether it changes a record, and not only opens something.
  bool get decides => place == 'approve' || place == 'skip';

  /// Whether it shows interest that waits.
  bool get showsInterest => place == 'interest';

  /// The account whose deposit has matured, when it asks about that.
  String? get account =>
      place == 'matured' ? _parts.sublist(1).join(':') : null;

  /// The recurring record or interest that it is about, and the date.
  (String, DateTime)? get record {
    if (!decides && !showsInterest || _parts.length < 3) return null;
    final date = DateTime.tryParse(_parts.last);
    return date == null
        ? null
        : (_parts.sublist(1, _parts.length - 1).join(':'), date);
  }
}

/// Hands the widgets what they show.
Future<void> updateWidgets(String data) => _ask('update', {'data': data});

/// What the tap on a widget that started the app was for, or null.
Future<WidgetTap?> openedWidget() async {
  final link = await _ask<String>('opened');
  return link == null ? null : WidgetTap(link);
}

/// Calls [open] when a widget is tapped while the app is running.
void onWidgetTap(void Function(WidgetTap tap)? open) =>
    _channel.setMethodCallHandler(
      open == null
          ? null
          : (call) async {
              if (call.method != 'open') return;
              open(WidgetTap(call.arguments as String));
            },
    );

/// Whether the home screen can be asked to add a widget.
Future<bool> canAddWidgets() async => await _ask<bool>('canAdd') ?? false;

/// Has the home screen ask where to put [widget]. False when it can't.
Future<bool> addWidget(PhoneWidget widget) async =>
    await _ask<bool>('add', {'kind': widget.name}) ?? false;

/// A picture of [widget], drawn by the same code as the widget itself.
Future<Uint8List?> pictureOf(
  PhoneWidget widget,
  String data, {
  required bool dark,
}) => _ask('picture', {
  'kind': widget.name,
  'data': data,
  'dark': dark,
  'width': widget.width,
  'height': widget.height,
});

/// Null where there are no widgets, as in a test. A widget that can't be shown
/// must never get in the way of the app itself.
Future<T?> _ask<T>(String method, [Map<String, Object?>? details]) async {
  try {
    return await _channel.invokeMethod<T>(method, details);
  } on MissingPluginException {
    return null;
  } on PlatformException {
    return null;
  }
}
