import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Short sound effects + haptics. Sounds live in assets/sounds/*.wav.
class Sfx {
  Sfx._();
  static final Sfx instance = Sfx._();

  static const _names = [
    'move', 'merge0', 'merge1', 'merge2', 'merge3', 'merge4', 'merge5', //
    'win', 'over', 'undo',
  ];

  final Map<String, AudioPool> _pools = {};
  final ValueNotifier<bool> enabled = ValueNotifier(true);

  /// Tests turn this off so no audio plugin is touched.
  static bool disabled = false;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    enabled.value = prefs.getBool('sound') ?? true;
    if (disabled) return;
    try {
      // Let the player's own music keep playing under the game sounds.
      await AudioPlayer.global.setAudioContext(
        AudioContextConfig(focus: AudioContextConfigFocus.mixWithOthers).build(),
      );
    } catch (_) {}
    for (final n in _names) {
      try {
        _pools[n] = await AudioPool.create(
          source: AssetSource('sounds/$n.wav'),
          maxPlayers: n == 'move' ? 4 : 3,
        );
      } catch (_) {
        // A missing sound should never break the game.
      }
    }
  }

  Future<void> toggle() async {
    enabled.value = !enabled.value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('sound', enabled.value);
    if (enabled.value) play('merge2', volume: 0.6);
  }

  void play(String name, {double volume = 1}) {
    if (!enabled.value || disabled) return;
    _pools[name]?.start(volume: volume).catchError((_) => () async {});
  }

  void haptic([HapticKind kind = HapticKind.light]) {
    if (!enabled.value || disabled || kIsWeb) return;
    switch (kind) {
      case HapticKind.light:
        HapticFeedback.lightImpact();
      case HapticKind.medium:
        HapticFeedback.mediumImpact();
      case HapticKind.heavy:
        HapticFeedback.heavyImpact();
    }
  }
}

enum HapticKind { light, medium, heavy }
