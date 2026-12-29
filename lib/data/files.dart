import 'package:flutter/services.dart';

import 'backup.dart';

const _channel = MethodChannel('magpence/files');

/// Asks where to save a file, with the phone's own screen for that. Returns
/// false when nothing was picked, and throws a [FileProblem] when it failed.
///
/// The app never sees any other file, so it needs no permission.
Future<bool> saveFile(String name, String type, Uint8List bytes) async {
  try {
    return await _channel.invokeMethod<bool>('save', {
          'name': name,
          'type': type,
          'bytes': bytes,
        }) ??
        false;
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

const _notHere = FileProblem('This phone can’t open files from here.');
