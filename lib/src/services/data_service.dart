import 'dart:convert';
import 'package:flutter/foundation.dart';
import '../data/repositories.dart';
import '../data/models.dart';

class DataService {
  final HabitRepository habitRepo;
  final HabitEntryRepository entryRepo;
  final MoodRepository moodRepo;

  DataService({
    required this.habitRepo,
    required this.entryRepo,
    required this.moodRepo,
  });

  Future<String> exportData() async {
    final habits = await habitRepo.listHabits(includeArchived: true);
    final entries = await entryRepo.listAllEntries();
    final moods = await moodRepo.listMoods();

    final data = {
      'version': 1,
      'exported_at': DateTime.now().toIso8601String(),
      'habits': habits.map((h) => h.toMap()).toList(),
      'entries': entries.map((e) => e.toMap()).toList(),
      'moods': moods.map((m) => m.toMap()).toList(),
    };

    return jsonEncode(data);
  }

  Future<void> importData(String jsonString) async {
    final data = jsonDecode(jsonString) as Map<String, dynamic>;
    
    // Clear all existing data from repositories (handles web/mobile internally)
    await habitRepo.clearAll();
    await entryRepo.clearAll();
    await moodRepo.clearAll();

    // Import habits
    final habitsData = data['habits'] as List;
    final habits = habitsData.map((h) => Habit.fromMap(h as Map<String, dynamic>)).toList();
    await habitRepo.importHabits(habits);

    // Import entries
    final entriesData = data['entries'] as List;
    final entries = entriesData.map((e) => HabitEntry.fromMap(e as Map<String, dynamic>)).toList();
    await entryRepo.importEntries(entries);

    // Import moods
    final moodsData = data['moods'] as List;
    final moods = moodsData.map((m) => MoodEntry.fromMap(m as Map<String, dynamic>)).toList();
    await moodRepo.importMoods(moods);
  }
}
