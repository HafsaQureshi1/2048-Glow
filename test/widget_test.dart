import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:game_2048/main.dart';
import 'package:game_2048/sound.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    kUseGoogleFonts = false;
    Sfx.disabled = true;
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('splash leads to the menu, and Play opens a game', (tester) async {
    await tester.pumpWidget(const Game2048App());
    await tester.pumpAndSettle();
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('High Scores'), findsOneWidget);

    await tester.tap(find.text('High Scores'));
    await tester.pumpAndSettle();
    expect(find.text('No scores yet'), findsOneWidget);
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Play'));
    await tester.pumpAndSettle();
    expect(find.byType(TileView), findsNWidgets(2));
  });

  testWidgets('a saved board comes back after the app is closed', (tester) async {
    // Saved: score 120, not won, three tiles.
    SharedPreferences.setMockInitialValues({
      'flutter.game': '120|false|false|64,0,0;32,0,1;8,3,3',
    });
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pumpAndSettle();
    expect(find.byType(TileView), findsNWidgets(3));
    expect(find.text('64'), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
  });

  testWidgets('the menu says Continue when a game is saved', (tester) async {
    SharedPreferences.setMockInitialValues({'flutter.game': '4|false|false|2,0,0;2,1,1'});
    await tester.pumpWidget(const Game2048App());
    await tester.pumpAndSettle();
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('game fits a small phone screen', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(const MaterialApp(home: GameScreen()));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });
}
