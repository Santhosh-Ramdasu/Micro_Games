import 'package:shared_preferences/shared_preferences.dart';

class StorageManager {
  static const String _highScoreKey = 'high_score';
  static const String _levelKey = 'unlocked_level'; // New Key

  // --- SCORE ---
  Future<void> saveHighScore(int score) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_highScoreKey, score);
  }

  Future<int> loadHighScore() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_highScoreKey) ?? 0;
  }

  // --- LEVEL PROGRESS ---
  Future<void> saveLevelProgress(int levelIndex) async {
    final prefs = await SharedPreferences.getInstance();
    // Only save if this is a NEW record (don't downgrade)
    int currentMax = prefs.getInt(_levelKey) ?? 0;
    if (levelIndex > currentMax) {
      await prefs.setInt(_levelKey, levelIndex);
    }
  }

  Future<int> loadLevelProgress() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_levelKey) ?? 0; // Default to Level 0 (First Level)
  }
}
