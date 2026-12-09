import 'package:shared_preferences/shared_preferences.dart';

class ProfileStorage {
  static const String _key = 'movie_profile_completed';

  static Future<bool> isCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_key) ?? false; // use the SAME key as setCompleted()
  }

  static Future<void> setCompleted() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_key, true);
    } catch (_) {}
  }

  // Useful for testing, or a "reset profile" option
  static Future<void> reset() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key);
    } catch (_) {}
  }
}