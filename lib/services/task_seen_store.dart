
import 'package:shared_preferences/shared_preferences.dart';

class TaskSeenStore {
  // Har task ki description alag save hogi.
  static String _key(int taskId) => 'seen_desc_$taskId';

  // Task start hote waqt current description save karo.
  static Future<void> remember(int taskId, String description) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(taskId), description);
    } catch (_) {}
  }

  // Badge dismiss karte waqt latest description save karo.
  static Future<void> markSeen(int taskId, String description) =>
      remember(taskId, description);

  // Check karo ke teacher ne In Progress task ki description change ki hai ya nahi.
  static Future<Set<int>> findUpdated(List<dynamic> tasks) async {
    final updated = <int>{};

    try {
      final prefs = await SharedPreferences.getInstance();

      for (final t in tasks) {
        final status = (t['status'] as String? ?? '').toLowerCase();
        final id = t['taskId'] as int;
        final desc = t['description'] as String? ?? '';
        final key = _key(id);

        if (status == 'in progress') {
          final seen = prefs.getString(key);

          if (seen == null) {
            // Pehli dafa task dekha ja raha hai.
            await prefs.setString(key, desc);
          } else if (seen != desc) {
            // Description pehle wali description se different hai.
            updated.add(id);
          }
        } else if (status == 'completed') {
          // Completed task ki saved description remove karo.
          await prefs.remove(key);
        }
      }
    } catch (_) {}

    return updated;
  }
}
