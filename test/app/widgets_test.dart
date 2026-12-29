import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/domain/budget.dart';
import 'package:magpence/ui/widget_updates.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';

const _channel = MethodChannel('magpence/widgets');

/// Plays the phone, and returns what the app asked it.
List<MethodCall> phone({bool canAdd = true, String? opened}) {
  final calls = <MethodCall>[];
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(_channel, (call) async {
    calls.add(call);
    return switch (call.method) {
      'canAdd' || 'add' => canAdd,
      'opened' => opened,
      _ => null,
    };
  });
  addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
  return calls;
}

/// Taps a widget on the home screen while the app is running.
Future<void> tapWidget(AppDriver app, String link) async {
  await app.tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    _channel.name,
    _channel.codec.encodeMethodCall(MethodCall('open', link)),
    null,
  );
  await app.settle();
}

void main() {
  appTest('adds a widget from Settings', (app) async {
    final calls = phone();
    await app.tab('Settings');
    await app.tap('Widgets');
    expect(find.text('Add'), findsWidgets);
    await app.tap(
      find.descendant(
        of: find.ancestor(
          of: find.text('Budget left'),
          matching: find.byType(Row),
        ),
        matching: find.text('Add'),
      ),
    );
    final add = calls.singleWhere((c) => c.method == 'add');
    expect(add.arguments, {'kind': 'bar'});
  });

  appTest('explains it where the home screen can’t be asked', (app) async {
    phone(canAdd: false);
    await app.tab('Settings');
    await app.tap('Widgets');
    expect(find.text('Add'), findsNothing);
    expect(find.textContaining('touch and hold'), findsOneWidget);
  });

  appTest('hides the amounts', (app) async {
    phone();
    await app.tab('Settings');
    await app.tap('Widgets');
    expect(app.store.hideOnWidgets, isFalse);
    await app.tap(find.text('Hide amounts'));
    expect(app.store.hideOnWidgets, isTrue);
  });

  appTest('changes a category of Quick add', (app) async {
    phone();
    await app.tab('Settings');
    await app.tap('Widgets');
    await app.tap('Categories');
    await app.tap('Shopping');
    await app.tap('Health');
    app
      ..sees('Health')
      ..doesNotSee('Shopping');
  });

  appTest('opens the Add screen with the category', (app) async {
    await tapWidget(app, 'add:$transport');
    app.sees('Transport');
    await app.keys('50');
    // Another tap goes on with the same record.
    await tapWidget(app, 'add');
    await tapWidget(app, 'add:$food');
    await app.tap('Save');
    expect(app.store.entries.single.categoryId, food);
    expect(app.store.entries.single.amount, 50000);
    app.sees('Magpence');
  });

  appTest('ignores a category that is gone', (app) async {
    await app.store.setCategoryArchived(transport, true);
    await tapWidget(app, 'add:$transport');
    app.sees('Food');
  });

  appTest('opens the budget and Analytics', (app) async {
    await tapWidget(app, 'budget');
    app.sees('Budget');
    await tapWidget(app, 'analytics');
    app.doesNotSee('Budget');
    final icon = find.descendant(
      of: find.byType(BottomAppBar),
      matching: find.text('Analytics'),
    );
    expect(app.tester.widget<Text>(icon).style!.fontWeight, FontWeight.w700);
  });

  appTest('never closes a record that is being typed', (app) async {
    await app.add();
    await app.keys('75');
    await tapWidget(app, 'analytics');
    await tapWidget(app, 'budget');
    await app.tap('Save');
    expect(app.store.entries.single.amount, 75000);
  });

  appTest('never closes a budget with changes', (app) async {
    await tapWidget(app, 'budget');
    await app.tester.enterText(find.byType(TextField).first, '640');
    await app.settle();
    await tapWidget(app, 'budget');
    await tapWidget(app, 'analytics');
    app.sees('640');
    // Adding a record leaves it open underneath.
    await tapWidget(app, 'add');
    await app.button('Close');
    app.sees('640');
    await app.tap('Save budget');
    expect(app.store.budget(budgetId(testNow))!.limit, 640000);
    await tapWidget(app, 'budget');
    await tapWidget(app, 'analytics');
    app.doesNotSee('Save budget');
  });

  appTest('a restore never shows hidden amounts', (app) async {
    final shown = await app.store.makeBackup();
    await app.store.setHideOnWidgets(true);
    await app.store.restoreBackup(shown, fromFile: true);
    expect(app.store.hideOnWidgets, isTrue);
    // And a backup that hides them does so on this phone too.
    final hidden = await app.store.makeBackup();
    await app.store.setHideOnWidgets(false);
    await app.store.restoreBackup(hidden, fromFile: true);
    expect(app.store.hideOnWidgets, isTrue);
    await app.store.setHideOnWidgets(false);
    await app.store.restoreBackup(shown, fromFile: true);
    expect(app.store.hideOnWidgets, isFalse);
  });

  appTest('leaves an Add screen in which nothing was typed', (app) async {
    await tapWidget(app, 'add:$transport');
    await tapWidget(app, 'add');
    app
      ..sees('Food')
      ..doesNotSee('Transport');
    await tapWidget(app, 'analytics');
    app.doesNotSee('Save');
    // Only the one screen was open.
    await tapWidget(app, 'add');
    await app.keys('20');
    await app.tap('Save');
    app.doesNotSee('Save');
  });

  appTest('tells the widgets about each change once', (app) async {
    final calls = phone();
    final updates = WidgetUpdates(app.store);
    addTearDown(updates.dispose);
    Iterable<MethodCall> sent() => calls.where((c) => c.method == 'update');
    expect(sent(), hasLength(1));
    await app.save([record(10), record(20)]);
    await app.tester.pump(const Duration(seconds: 1));
    expect(sent(), hasLength(2));
    expect('${sent().last.arguments}', contains('Rs 30'));
  });
}
