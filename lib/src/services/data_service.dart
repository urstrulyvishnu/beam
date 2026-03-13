import 'dart:convert';
import '../data/repositories.dart';
import '../data/models.dart';

class DataService {
  final HabitRepository habitRepo;
  final HabitEntryRepository entryRepo;
  final MoodRepository moodRepo;
  final ActivityRepository activityRepo;
  final ActivityOccurrenceRepository occurrenceRepo;

  DataService({
    required this.habitRepo,
    required this.entryRepo,
    required this.moodRepo,
    required this.activityRepo,
    required this.occurrenceRepo,
  });

  Future<String> exportData() async {
    final habits = await habitRepo.listHabits(includeArchived: true);
    final entries = await entryRepo.listAllEntries();
    final moods = await moodRepo.listMoods();
    final activities = await activityRepo.listActivities(includeArchived: true);
    final occurrences = await occurrenceRepo.listAllOccurrences();

    final data = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'habits': habits.map((h) => h.toMap()).toList(),
      'entries': entries.map((e) => e.toMap()).toList(),
      'moods': moods.map((m) => m.toMap()).toList(),
      'activities': activities.map((a) => a.toMap()).toList(),
      'occurrences': occurrences.map((o) => o.toMap()).toList(),
    };

    return jsonEncode(data);
  }

  Future<void> importData(String jsonString) async {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;

    // Clear all existing data from repositories
    await habitRepo.clearAll();
    await entryRepo.clearAll();
    await moodRepo.clearAll();
    await activityRepo.clearAll();
    await occurrenceRepo.clearAll();

    // Import habits
    if (data['habits'] != null) {
      final habitsData = data['habits'] as List;
      final habits = habitsData
          .map((h) => Habit.fromMap(h as Map<String, dynamic>))
          .toList();
      await habitRepo.importHabits(habits);
    }

    // Import entries
    if (data['entries'] != null) {
      final entriesData = data['entries'] as List;
      final entries = entriesData
          .map((e) => HabitEntry.fromMap(e as Map<String, dynamic>))
          .toList();
      await entryRepo.importEntries(entries);
    }

    // Import moods
    if (data['moods'] != null) {
      final moodsData = data['moods'] as List;
      final moods = moodsData
          .map((m) => MoodEntry.fromMap(m as Map<String, dynamic>))
          .toList();
      await moodRepo.importMoods(moods);
    }

    // Import activities
    if (data['activities'] != null) {
      final activitiesData = data['activities'] as List;
      final activities = activitiesData
          .map((a) => Activity.fromMap(a as Map<String, dynamic>))
          .toList();
      await activityRepo.importActivities(activities);
    }

    // Import occurrences
    if (data['occurrences'] != null) {
      final occurrencesData = data['occurrences'] as List;
      final occurrences = occurrencesData
          .map((o) => ActivityOccurrence.fromMap(o as Map<String, dynamic>))
          .toList();
      await occurrenceRepo.importOccurrences(occurrences);
    }
  }
}
