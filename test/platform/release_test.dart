import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _id = 'me.sajitha.magpence';
const _main = 'android/app/src/main';

String _read(String path) => File(path).readAsStringSync();

/// The parts of the phone's storage that a backup rule names with [verb].
Set<String> _domains(String rules, String verb) => {
  for (final m in RegExp(
    '<$verb domain="(\\w+)" path="\\." />',
  ).allMatches(rules))
    m[1]!,
};

void main() {
  // An update with another ID installs as a new app, without the records.
  test('the app ID stays the same', () {
    final gradle = _read('android/app/build.gradle.kts');
    expect(gradle, contains('applicationId = "$_id"'));
    // Only versions for development have an ID of their own.
    expect('applicationIdSuffix'.allMatches(gradle), hasLength(1));
    expect(
      gradle,
      matches(
        RegExp(
          r'for \(name in listOf\("debug", "profile"\)\) \{\s+'
          r'getByName\(name\) \{\s+applicationIdSuffix = "\.dev"',
        ),
      ),
    );
    // Android finds the first screen by these two.
    expect(gradle, contains('namespace = "$_id"'));
    expect(
      _read('$_main/kotlin/${_id.replaceAll('.', '/')}/MainActivity.kt'),
      contains('package $_id'),
    );

    final ids = {
      for (final m in RegExp(
        'PRODUCT_BUNDLE_IDENTIFIER = (.+);',
      ).allMatches(_read('ios/Runner.xcodeproj/project.pbxproj')))
        m[1],
    };
    expect(ids, {_id, '$_id.RunnerTests'});
  });

  // Whoever has the release key can publish updates in Magpence's name.
  test('git ignores the release key and its password', () {
    final ignored = _read('.gitignore').split(RegExp(r'\r?\n'));
    expect(
      ignored,
      containsAll(['key.properties', '*.jks', '*.keystore', '*.p12']),
    );
  });

  test('the published app asks only for what it says', () {
    final asked = RegExp(r'<uses-permission[^>]*android:name="([^"]+)"')
        .allMatches(_read('$_main/AndroidManifest.xml'));
    expect(asked.map((m) => m[1]), [
      'android.permission.INTERNET',
      'android.permission.USE_BIOMETRIC',
      'android.permission.POST_NOTIFICATIONS',
      'android.permission.RECEIVE_BOOT_COMPLETED',
    ]);
  });

  test('other apps can start only the main screen', () {
    final manifest = _read('$_main/AndroidManifest.xml');
    final parts = RegExp(
      r'<(activity|receiver|service|provider)\b[^>]*?'
      r'android:name="([^"]+)"[^>]*?android:exported="(\w+)"',
    ).allMatches(manifest).toList();
    expect(
      parts,
      hasLength(
        RegExp(r'<(activity|receiver|service|provider)\b')
            .allMatches(manifest)
            .length,
      ),
    );
    expect(
      [
        for (final m in parts)
          if (m[3] == 'true') m[2],
      ],
      ['.MainActivity'],
    );
  });

  test('what reminders say stays on this phone', () {
    final code = _read(
      '$_main/kotlin/${_id.replaceAll('.', '/')}/Reminders.kt',
    );
    expect(code, isNot(contains('filesDir,')));
    expect('noBackupFilesDir'.allMatches(code), hasLength(2));
    expect(code, isNot(contains('FLAG_MUTABLE')));
  });

  // It is used in one file, which AppStore calls after the person agreed.
  test('only one file can open an internet connection', () {
    final files = [
      for (final f in Directory('lib').listSync(recursive: true))
        if (f is File &&
            f.path.endsWith('.dart') &&
            RegExp(r'HttpClient|Socket\.|SecureSocket|package:http')
                .hasMatch(f.readAsStringSync()))
          f.path.replaceAll(r'\', '/'),
    ];
    expect(files, ['lib/data/live_rates.dart']);
  });

  // The welcome screens promise that records stay on the phone.
  test('records stay out of cloud backups', () {
    const everything = {'root', 'file', 'database', 'sharedpref', 'external'};
    final manifest = _read('$_main/AndroidManifest.xml');

    // Android 12 and later.
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
    final rules = _read('$_main/res/xml/data_extraction_rules.xml');
    final cloud = RegExp(
      '<cloud-backup>(.*)</cloud-backup>',
      dotAll: true,
    ).firstMatch(rules)![1]!;
    expect(_domains(cloud, 'exclude'), everything);
    expect(cloud, isNot(contains('<include')));

    // Android 11 and earlier.
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    final older = _read('$_main/res/xml/backup_rules.xml');
    expect(_domains(older, 'exclude'), everything);
    expect(older, isNot(contains('<include')));
  });
}
