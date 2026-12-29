import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/data/record_files.dart';
import 'package:magpence/domain/entry.dart';
import 'package:material_ui/material_ui.dart';

import '../support/app.dart';
import '../support/files.dart';

void main() {
  group('Backup', () {
    Future<FakeFiles> open(AppDriver app) async {
      final files = FakeFiles(app.tester);
      await app.tab('Settings');
      await app.tap('Backup');
      return files;
    }

    appTest('saves a file and says when', (app) async {
      await app.save([record(100)]);
      final files = await open(app);
      app.sees('Never');
      await app.tap('Save a backup');
      app.sees('Backup saved');
      expect(files.name, 'Magpence backup 2026-12-28.json');
      app.sees('28 December 2026, 1:45 PM');
      await app.back();
      app.sees('Last saved on 28 December 2026');
    });

    appTest('says what became of the file it would replace', (app) async {
      final files = await open(app);
      for (final (code, text) in [
        ('keep', 'so it was left as it was. Save under another name.'),
        ('broken', 'may be damaged now. Save again under another name.'),
        ('failed', 'The file couldn’t be saved.'),
      ]) {
        files.fails = code;
        await app.tap('Save a backup');
        expect(find.textContaining(text), findsOneWidget, reason: code);
      }
      app.sees('Never');
    });

    appTest('is not counted when it was not saved', (app) async {
      final files = await open(app);
      files.cancels = true;
      await app.tap('Save a backup');
      app.sees('Never');
      files
        ..cancels = false
        ..fails = 'failed';
      await app.tap('Save a backup');
      app.sees('The file couldn’t be saved.');
      app.sees('Never');
    });

    appTest('brings everything back, and can be undone', (app) async {
      await app.save([record(100, note: 'Old')]);
      final files = await open(app);
      await app.tap('Save a backup');
      await app.save([record(5, note: 'New')]);
      await app.store.setTheme('kingfisher');
      await app.tap('Restore a backup');
      app.sees('This will be replaced');
      expect(files.bytes, isNotNull);
      await app.tap('Cancel');
      expect(app.store.entries, hasLength(2));

      await app.tap('Restore a backup');
      await app.tap('Replace everything');
      app.sees('Everything is back');
      expect(app.store.entries.single.note, 'Old');
      expect(app.store.theme, 'magpie');

      await app.tap('Before a restore');
      await app.tap('Replace everything');
      expect(app.store.entries, hasLength(2));
      expect(app.store.theme, 'kingfisher');
    });

    appTest('with settings that are not known leaves them all working', (
      app,
    ) async {
      final files = await open(app);
      await app.tap('Save a backup');
      final backup = jsonDecode(utf8.decode(files.bytes!)) as Map;
      final settings = (backup['tables'] as Map)['settings'] as List;
      const odd = ['theme', 'brightness', 'budgetFigure', 'budgetBars'];
      settings
        ..removeWhere((s) => odd.contains((s as Map)['key']))
        ..addAll([
          for (final key in odd)
            {'key': key, 'value': key == 'theme' ? '' : 'purple'},
          {'key': 'homeCards', 'value': 'purple,-'},
        ]);
      files.hold('b.json', jsonEncode(backup));
      await app.tap('Restore a backup');
      await app.tap('Replace everything');
      app.sees('Before a restore');
      await app.back();
      app.sees('Magpie, same as phone');
      await app.tap('Appearance');
      await app.back();
      await app.tab('Home');
    });

    appTest('says when a file is not a backup', (app) async {
      final files = await open(app);
      files.hold('notes.txt', 'Hello');
      await app.tap('Restore a backup');
      app.sees('This file isn’t a Magpence backup.');
      files.fails = 'big';
      await app.tap('Restore a backup');
      app.sees('This file is too big.');
    });
  });

  group('Export', () {
    Future<FakeFiles> open(AppDriver app) async {
      final files = FakeFiles(app.tester);
      await app.save([
        record(100, note: 'Now'),
        record(200, note: 'November', when: DateTime(2026, 11, 5)),
        record(300, note: 'Last year', when: DateTime(2025, 3, 4)),
      ]);
      await app.tab('Settings');
      await app.tap('Export and import');
      await app.tap('Export records');
      return files;
    }

    int rows(FakeFiles files) => sheetFromFile(files.bytes!).length - 1;

    appTest('writes the time that is picked', (app) async {
      final files = await open(app);
      await app.tap('Save the file');
      app.sees('3 records exported');
      expect(files.name, 'Magpence all records.xlsx');
      expect(rows(files), 3);

      await app.tap('CSV');
      await app.tap('Year');
      await app.tap('Save the file');
      expect(files.name, 'Magpence 2026.csv');
      expect(rows(files), 2);

      await app.tap('Month');
      await app.tap('Save the file');
      expect(files.name, 'Magpence December 2026.csv');
      expect(rows(files), 1);
      await app.button('Earlier');
      await app.button('Earlier');
      app.sees('There are no records in this time.');
    });

    appTest('takes any two dates, the last day included', (app) async {
      final files = await open(app);
      await app.tap('Dates');
      app.sees('1 December 2026');
      await app.tap('To');
      await app.tap('5');
      await app.tap('OK');
      app.sees('There are no records in this time.');
      await app.tap('From');
      await app.tap(find.byTooltip('Previous month'));
      await app.tap('5');
      await app.tap('OK');
      await app.tap('Save the file');
      expect(files.name, 'Magpence 2026-11-05 to 2026-12-05.xlsx');
      expect(rows(files), 1);
    });
  });

  group('Import', () {
    Future<FakeFiles> pick(AppDriver app, String text) async {
      final files = FakeFiles(app.tester)..hold('bank.csv', text);
      await app.tab('Settings');
      await app.tap('Export and import');
      await app.tap('Import records');
      return files;
    }

    appTest('of its own file goes straight to the check', (app) async {
      await app.save([record(100, id: 'a', note: 'Lunch')]);
      final text = textFromFile(recordsToCsv(app.store, app.store.entries))
          .replaceFirst('LKR', 'USD');
      await app.store.deleteForever('a');
      await pick(app, text);
      app.sees('Check before adding');
      expect(find.textContaining('are in USD'), findsOneWidget);
      await app.doubleTap('Add 1 record');
      app.sees('1 record added');
      expect(app.store.entries.single.id, 'a');
      await app.tap('Undo');
      expect(app.store.entries, isEmpty);
    });

    appTest('of another file asks what the columns are', (app) async {
      await pick(
        app,
        'Txn date,Sum of money,Remarks,Kind of thing\n'
        '03/12/2026,540,Lunch,Pets\n'
        '04/12/2026,free,Tea,\n',
      );
      app.sees('Match the columns');
      Finder next() => find.widgetWithText(FilledButton, 'Next');
      await app.scrollTo(next());
      expect(app.tester.widget<FilledButton>(next()).onPressed, isNull);
      await app.tester.drag(find.byType(ListView), const Offset(0, 3000));
      await app.settle();
      await app.tap('Category');
      await app.tap('Kind of thing');
      await app.scrollTo(next());
      expect(app.tester.widget<FilledButton>(next()).onPressed, isNull);
      await app.tap('The day');
      await app.scrollTo(next());
      app.sees('3 December 2026');
      await app.tap(next());
      app.sees('Category: Pets');
      app.sees('1 row will be left out');
      await app.tap('Add 1 record');
      final e = app.store.entries.single;
      expect(e.when, DateTime(2026, 12, 3, 12));
      expect(e.note, 'Lunch');
      expect(app.store.category(e.categoryId)!.name, 'Pets');
    });

    appTest('holds back what looks the same, until told', (app) async {
      await app.save([record(300, note: 'Coffee')]);
      await pick(app, 'Date,Amount,Note\n2026-12-28,300,Coffee\n');
      await app.tap('Next');
      app.sees('Nothing new to add');
      await app.tap('Add 1 that looks the same');
      await app.tap('Add 1 record');
      expect(app.store.entries, hasLength(2));
    });

    appTest('says when a file is empty or of another kind', (app) async {
      final files = await pick(app, ' \n,,\n');
      app.sees('There is nothing in this file.');
      files.hold('x.bin', 'a\u0000b');
      await app.tap('Import records');
      app.sees('This isn’t an Excel or CSV file.');
      files.cancels = true;
      await app.tap('Import records');
      app.sees('Import records');
      expect(
        app.store.entries.where((e) => e.type == EntryType.income),
        isEmpty,
      );
    });
  });

  appTest('a file from before an unfinished save can be saved', (app) async {
    final files = FakeFiles(app.tester)
      ..kept.addAll([
        for (final id in ['a', 'b'])
          {
            'id': id,
            'name': 'Backup $id.json',
            'savedAt': DateTime(2026, 12, 20, 9).millisecondsSinceEpoch,
          },
      ]);
    await app.tab('Settings');
    await app.tap('Backup');
    app.sees('From a save that didn’t finish');
    files.cancels = true;
    await app.tap('Backup a.json');
    app.sees('Backup a.json');
    files.cancels = false;
    await app.tap('Backup a.json');
    expect(files.name, 'Backup a.json');
    app.sees('File saved');
    app.doesNotSee('Backup a.json');

    await app.button('Delete this copy');
    app.sees('Delete this copy?');
    await app.tap('Cancel');
    app.sees('Backup b.json');
    await app.button('Delete this copy');
    await app.tap('Delete');
    app.doesNotSee('From a save that didn’t finish');
    expect(files.kept, isEmpty);
  });
}
