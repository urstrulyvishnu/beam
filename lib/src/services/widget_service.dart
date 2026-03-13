import 'package:home_widget/home_widget.dart';
import 'package:flutter/foundation.dart';
import '../data/models.dart';

class WidgetService {
  static const String _androidWidgetName = 'HabitWidgetProvider';

  static Future<void> updateWidget({
    required int id,
    required String name,
    required String stats,
    required bool isDone,
  }) async {
    if (kIsWeb) return;

    try {
      await HomeWidget.saveWidgetData('habit_id', id);
      await HomeWidget.saveWidgetData('habit_name', name);
      await HomeWidget.saveWidgetData('habit_stats', stats);
      await HomeWidget.saveWidgetData('habit_done', isDone);

      await HomeWidget.updateWidget(androidName: _androidWidgetName);
    } catch (e) {
      debugPrint('Failed to update widget: $e');
    }
  }

  static Future<void> refreshWithHabits(
    List<({Habit habit, bool done, int streak})> habits,
  ) async {
    if (habits.isEmpty) {
      await updateWidget(
        id: -1,
        name: 'No habits for today',
        stats: 'Check back tomorrow!',
        isDone: false,
      );
      return;
    }

    // Find the first non-completed habit
    final next = habits.where((h) => !h.done).firstOrNull ?? habits.first;

    await updateWidget(
      id: next.habit.id ?? -1,
      name: next.habit.name,
      stats: '🔥 ${next.streak} day streak',
      isDone: next.done,
    );
  }
}
