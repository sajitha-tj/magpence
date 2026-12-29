import 'package:flutter/services.dart';

import 'backup.dart';

const _channel = MethodChannel('magpence/files');

/// Asks where to save a file, with the phone's own screen for that. Returns
/// false when nothing was picked, and throws a [FileProblem] when it failed.
///
/// The app never sees any other file, so it needs no permission.
Future<bool> saveFile(String name, String type, Uint8List bytes) =>
    _save('save', {'name': name, 'type': type, 'bytes': bytes});

Future<bool> _save(String method, Map<String, Object?> arguments) async {
  try {
    return await _channel.invokeMethod<bool>(method, arguments) ?? false;
  } on PlatformException catch (e) {
    throw FileProblem(switch (e.code) {
      'keep' =>
        'The file with this name couldn’t be replaced, so it was left as it '
            'was. Save under another name.',
      'broken' =>
        'The file couldn’t be saved, and the one with this name may be '
            'damaged now. Save again under another name.',
      _ => 'The file couldn’t be saved.',
    });
  } on MissingPluginException {
    throw _notHere;
  }
}

/// Lets the person pick a file. Returns null when nothing was picked.
Future<({String name, Uint8List bytes})?> openFile() async {
  try {
    final file = await _channel.invokeMapMethod<String, Object?>('open');
    if (file == null) return null;
    return (name: file['name']! as String, bytes: file['bytes']! as Uint8List);
  } on PlatformException catch (e) {
    throw FileProblem(
      e.code == 'big'
          ? 'This file is too big.'
          : 'The file couldn’t be opened.',
    );
  } on MissingPluginException {
    throw _notHere;
  }
}

/// A file as it was before a save over it that didn't finish. The app keeps it
/// when it can't put it back.
class KeptFile {
  const KeptFile({required this.id, required this.name, required this.savedAt});

  final String id;
  final String name;

  /// When the save that didn't finish was started.
  final DateTime savedAt;
}

Future<List<KeptFile>> keptFiles() async {
  try {
    final files = await _channel.invokeListMethod<Map<Object?, Object?>>(
      'kept',
    );
    return [
      for (final f in files ?? const <Map<Object?, Object?>>[])
        KeptFile(
          id: f['id']! as String,
          name: f['name'] as String? ?? 'Magpence file',
          savedAt: DateTime.fromMillisecondsSinceEpoch(f['savedAt']! as int),
        ),
    ];
  } on PlatformException {
    return const [];
  } on MissingPluginException {
    return const [];
  }
}

/// Saves a kept file where the person picks, like [saveFile]. The app stops
/// keeping it once it is there.
Future<bool> saveKeptFile(KeptFile file) =>
    _save('saveKept', {'id': file.id, 'name': file.name});

Future<void> dropKeptFile(KeptFile file) async {
  try {
    await _channel.invokeMethod<void>('dropKept', file.id);
  } on PlatformException {
    throw const FileProblem('The file couldn’t be deleted.');
  }
}

const _notHere = FileProblem('This phone can’t open files from here.');
