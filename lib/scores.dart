import 'package:shared_preferences/shared_preferences.dart';

/// Keeps the ten best finished games on the device.
class ScoreBook {
  static const _key = 'scores';
  static const keep = 10;

  static Future<List<int>> top() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_key) ?? []).map(int.parse).toList();
  }

  static Future<void> add(int score) async {
    if (score <= 0) return;
    final prefs = await SharedPreferences.getInstance();
    final list = (prefs.getStringList(_key) ?? []).map(int.parse).toList()
      ..add(score)
      ..sort((a, b) => b - a);
    await prefs.setStringList(_key, list.take(keep).map((s) => '$s').toList());
  }

  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key);
    await prefs.remove('best');
  }
}
