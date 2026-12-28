// Draws the launcher icons for older Android phones and for iPhone from the
// logo in lib/ui/icons.dart. Run it after changing the logo:
//
//   flutter test tool/launcher_icons.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magpence/ui/icons.dart';
import 'package:material_ui/material_ui.dart';

const _background = Color(0xFFDCEBFF);

void main() {
  testWidgets('draw the launcher icons', (tester) async {
    final files = [
      ...Directory('android/app/src/main/res')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('ic_launcher.png')),
      ...Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset')
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.png')),
    ];
    for (final file in files) {
      final side = _width(file);
      // Apple rounds the corners itself and does not accept clear ones.
      final square = file.path.contains('ios');
      final key = GlobalKey();
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: square ? _background : const Color(0x00000000),
                child: const MagpieLogo(
                  size: 200,
                  background: _background,
                  wing: Color(0xFF6AABF1),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: side / 200);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        file.writeAsBytesSync(data!.buffer.asUint8List());
      });
    }
  });
}

/// The width in the header of a PNG file.
int _width(File file) {
  final b = file.readAsBytesSync();
  return b[16] << 24 | b[17] << 16 | b[18] << 8 | b[19];
}
