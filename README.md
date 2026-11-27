# 2048 Glow

A polished take on the classic number-merging puzzle, built with Flutter.
Slide the tiles, join matching numbers, and reach **2048**.

<p align="center">
  <img src="screenshots/menu.png" width="260" alt="2048 Glow menu with the GLOW title, 2048 tiles, best score and Continue button">
  <img src="screenshots/game.png" width="260" alt="A game in progress with the 2048 tile made">
</p>

## Features

- **Smooth play**: tiles slide and pop when they merge; quick swipes are queued so no move is lost.
- **Swipe or keyboard**: swipe on a phone, or use the arrow keys / WASD on desktop and web.
- **Undo**: take back your last move.
- **Keep going**: after making 2048 you can carry on for a higher score.
- **Continue where you left off**: the board is saved after every move, so closing the app loses nothing.
- **High scores**: your ten best games are kept on the device, with a best-score badge.
- **Sound and haptics**: a soft slide, a rising note for each merge, and phone vibration, with an on/off switch.
- **Premium look**: deep purple background, glossy gradient tiles that glow at higher values, and an animated splash screen.

## How to play

1. Swipe up, down, left or right. Every tile slides as far as it can.
2. Two tiles with the same number join into one: 2 + 2 = 4, 4 + 4 = 8, and so on.
3. A new tile appears after each move.
4. Make the **2048** tile to win. The game ends when the board is full and nothing can merge.

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.38 or newer.

```bash
flutter pub get
flutter run
```

## Build an Android APK

```bash
flutter build apk --release
```

The file is written to `build/app/outputs/flutter-apk/app-release.apk`.
It is signed with Flutter's default debug key, which is fine for installing on your own phone.
Publishing to the Play Store needs your own release key.

## Project layout

| Path | What it holds |
|---|---|
| `lib/main.dart` | App setup, theme, and the game screen (board, moves, merges, saving) |
| `lib/menu.dart` | Splash screen, menu, high scores, and how-to-play sheet |
| `lib/scores.dart` | Top-ten score list |
| `lib/sound.dart` | Sound effects and haptics |
| `assets/sounds/` | Sound effects (WAV) |
| `assets/icon/` | App icon source images |
| `screenshots/` | Images used in this README |
| `test/` | Widget tests, plus `snapshot_test.dart` that renders the screenshots |

## Built with

- Flutter and Dart
- [`shared_preferences`](https://pub.dev/packages/shared_preferences) for saved games and scores
- [`audioplayers`](https://pub.dev/packages/audioplayers) for sound
- [`google_fonts`](https://pub.dev/packages/google_fonts) (Outfit)
- [`flutter_launcher_icons`](https://pub.dev/packages/flutter_launcher_icons) and [`flutter_native_splash`](https://pub.dev/packages/flutter_native_splash)

The sound effects and app icon were made for this game.

## Tests

```bash
flutter test
```
