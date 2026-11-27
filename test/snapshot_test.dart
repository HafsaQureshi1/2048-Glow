import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_2048/main.dart';
import 'package:game_2048/sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Renders README screenshots to PNG. Does nothing unless SNAPSHOT_DIR is set.
/// Optional FONT_DIR: Flutter's material_fonts folder, so text and icons render
/// for real instead of as boxes.
///
///   SNAPSHOT_DIR=screenshots FONT_DIR=FLUTTER_SDK/bin/cache/artifacts/material_fonts flutter test test/snapshot_test.dart
Future<void> _loadFonts(String fontDir) async {
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(File('$fontDir/$name').readAsBytesSync());
  final roboto = FontLoader('Roboto');
  for (final f in ['roboto-regular.ttf', 'roboto-medium.ttf', 'roboto-bold.ttf', 'roboto-black.ttf']) {
    roboto.addFont(read(f));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(read('materialicons-regular.otf'))).load();
}

/// A game well under way, used for the gameplay screenshot.
const _sampleGame = '15832|true|true|'
    '2048,0,0;1024,0,1;512,0,2;256,0,3;'
    '16,1,0;32,1,1;64,1,2;128,1,3;'
    '8,2,0;4,2,1;2,2,2;4,2,3;'
    '2,3,0;2,3,3';

void main() {
  final dir = Platform.environment['SNAPSHOT_DIR'];
  final fontDir = Platform.environment['FONT_DIR'];

  Future<void> shoot(WidgetTester tester, Widget app, String name) async {
    if (fontDir != null) await tester.runAsync(() => _loadFonts(fontDir));
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final key = GlobalKey();
    await tester.pumpWidget(RepaintBoundary(key: key, child: app));
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      Directory(dir!).createSync(recursive: true);
      File('$dir/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
    });
  }

  setUp(() {
    kUseGoogleFonts = false;
    Sfx.disabled = true;
  });

  testWidgets('snapshot: menu', (tester) async {
    if (dir == null) return;
    SharedPreferences.setMockInitialValues({'flutter.best': 20480, 'flutter.game': _sampleGame});
    await shoot(tester, const Game2048App(), 'menu');
  });

  testWidgets('snapshot: game', (tester) async {
    if (dir == null) return;
    SharedPreferences.setMockInitialValues({'flutter.best': 20480, 'flutter.game': _sampleGame});
    await shoot(tester, const MaterialApp(debugShowCheckedModeBanner: false, home: GameScreen()), 'game');
  });
}
