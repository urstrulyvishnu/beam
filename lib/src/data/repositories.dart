import 'package:sqflite/sqflite.dart';
import 'package:flutter/foundation.dart';

import 'database.dart';
import 'models.dart';

class HabitRepository {
  // Simple in-memory fallback for web preview
  static final List<Habit> _memHabits = [];
  static int _nextId = 1;

  Future<int> upsertHabit(Habit habit) async {
    if (kIsWeb) {
      final withId = habit.id ?? _nextId++;
      final idx = _memHabits.indexWhere((h) => h.id == withId);
      if (idx >= 0) {
        _memHabits[idx] = habit.copyWith(id: withId);
      } else {
        _memHabits.insert(0, habit.copyWith(id: withId));
      }
      return withId;
    }
    final db = await AppDatabase.instance.database;
    return db.insert(
      'habits',
      habit.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Habit>> listHabits({bool includeArchived = false}) async {
    if (kIsWeb) {
      return includeArchived
          ? List.of(_memHabits)
          : _memHabits.where((h) => !h.archived).toList();
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'habits',
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'id DESC',
    );
    return maps.map((m) => Habit.fromMap(m)).toList();
  }

  Future<void> deleteHabit(int id) async {
    if (kIsWeb) {
      _memHabits.removeWhere((h) => h.id == id);
      return;
    }
    final db = await AppDatabase.instance.database;
    await db.delete('habits', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      _memHabits.clear();
      return;
    }
    final db = await AppDatabase.instance.database;
    await db.delete('habits');
  }

  Future<void> importHabits(List<Habit> habits) async {
    if (kIsWeb) {
      _memHabits.addAll(habits);
      _nextId = habits.isEmpty
          ? 1
          : habits.map((h) => h.id ?? 0).reduce((a, b) => a > b ? a : b) + 1;
      return;
    }
    final db = await AppDatabase.instance.database;
    final batch = db.batch();
    for (final h in habits) {
      batch.insert('habits', h.toMap());
    }
    await batch.commit();
  }
}

class HabitEntryRepository {
  static final Map<String, HabitEntry> _memEntries = {}; // key: habitId|date

  Future<int> setDone({
    required int habitId,
    required DateTime date,
    required bool done,
  }) async {
    if (kIsWeb) {
      final key = '$habitId|${date.toIso8601String().split('T').first}';
      _memEntries[key] = HabitEntry(habitId: habitId, date: date, done: done);
      return 1;
    }
    final db = await AppDatabase.instance.database;
    return db.insert(
      'habit_entries',
      HabitEntry(habitId: habitId, date: date, done: done).toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<HabitEntry>> entriesForRange(DateTime start, DateTime end) async {
    if (kIsWeb) {
      final s = start.toIso8601String().split('T').first;
      final e = end.toIso8601String().split('T').first;
      return _memEntries.values
          .where(
            (en) =>
                en.date.toIso8601String().split('T').first.compareTo(s) >= 0 &&
                en.date.toIso8601String().split('T').first.compareTo(e) <= 0,
          )
          .toList();
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'habit_entries',
      where: 'date BETWEEN ? AND ?',
      whereArgs: [
        start.toIso8601String().split('T').first,
        end.toIso8601String().split('T').first,
      ],
    );
    return maps.map((m) => HabitEntry.fromMap(m)).toList();
  }

  Future<List<HabitEntry>> entriesForHabitInRange(
    int habitId,
    DateTime start,
    DateTime end,
  ) async {
    if (kIsWeb) {
      final s = start.toIso8601String().split('T').first;
      final e = end.toIso8601String().split('T').first;
      return _memEntries.values
          .where((en) => en.habitId == habitId)
          .where(
            (en) =>
                en.date.toIso8601String().split('T').first.compareTo(s) >= 0 &&
                en.date.toIso8601String().split('T').first.compareTo(e) <= 0,
          )
          .toList();
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'habit_entries',
      where: 'habit_id = ? AND date BETWEEN ? AND ?',
      whereArgs: [
        habitId,
        start.toIso8601String().split('T').first,
        end.toIso8601String().split('T').first,
      ],
      orderBy: 'date ASC',
    );
    return maps.map((m) => HabitEntry.fromMap(m)).toList();
  }

  Future<List<HabitEntry>> listAllEntries() async {
    if (kIsWeb) {
      return _memEntries.values.toList();
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query('habit_entries');
    return maps.map((m) => HabitEntry.fromMap(m)).toList();
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      _memEntries.clear();
      return;
    }
    final db = await AppDatabase.instance.database;
    await db.delete('habit_entries');
  }

  Future<void> importEntries(List<HabitEntry> entries) async {
    if (kIsWeb) {
      for (final e in entries) {
        final key = '${e.habitId}|${e.date.toIso8601String().split('T').first}';
        _memEntries[key] = e;
      }
      return;
    }
    final db = await AppDatabase.instance.database;
    final batch = db.batch();
    for (final e in entries) {
      batch.insert('habit_entries', e.toMap());
    }
    await batch.commit();
  }
}

class MoodRepository {
  static final Map<String, MoodEntry> _memMoods = {}; // key: yyyy-MM-dd

  Future<int> upsertMood(MoodEntry mood) async {
    if (kIsWeb) {
      final k = mood.date.toIso8601String().split('T').first;
      _memMoods[k] = mood;
      return 1;
    }
    final db = await AppDatabase.instance.database;
    return db.insert(
      'mood_entries',
      mood.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<MoodEntry?> moodForDay(DateTime day) async {
    if (kIsWeb) {
      return _memMoods[day.toIso8601String().split('T').first];
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'mood_entries',
      where: 'date = ?',
      whereArgs: [day.toIso8601String().split('T').first],
    );
    if (maps.isEmpty) return null;
    return MoodEntry.fromMap(maps.first);
  }

  Future<List<MoodEntry>> listMoods() async {
    if (kIsWeb) {
      return _memMoods.values.toList();
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query('mood_entries');
    return maps.map((m) => MoodEntry.fromMap(m)).toList();
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      _memMoods.clear();
      return;
    }
    final db = await AppDatabase.instance.database;
    await db.delete('mood_entries');
  }

  Future<void> importMoods(List<MoodEntry> moods) async {
    if (kIsWeb) {
      for (final m in moods) {
        final k = m.date.toIso8601String().split('T').first;
        _memMoods[k] = m;
      }
      return;
    }
    final db = await AppDatabase.instance.database;
    final batch = db.batch();
    for (final m in moods) {
      batch.insert('mood_entries', m.toMap());
    }
    await batch.commit();
  }
}

class ActivityRepository {
  static final List<Activity> _memActivities = [];
  static int _nextId = 1;

  Future<int> upsertActivity(Activity activity) async {
    if (kIsWeb) {
      final withId = activity.id ?? _nextId++;
      final idx = _memActivities.indexWhere((a) => a.id == withId);
      if (idx >= 0) {
        _memActivities[idx] = activity.copyWith(id: withId);
      } else {
        _memActivities.insert(0, activity.copyWith(id: withId));
      }
      return withId;
    }
    final db = await AppDatabase.instance.database;
    return db.insert(
      'activities',
      activity.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<Activity>> listActivities({bool includeArchived = false}) async {
    if (kIsWeb) {
      return includeArchived
          ? List.of(_memActivities)
          : _memActivities.where((a) => !a.archived).toList();
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'activities',
      where: includeArchived ? null : 'archived = 0',
      orderBy: 'id DESC',
    );
    return maps.map((m) => Activity.fromMap(m)).toList();
  }

  Future<void> deleteActivity(int id) async {
    if (kIsWeb) {
      _memActivities.removeWhere((a) => a.id == id);
      return;
    }
    final db = await AppDatabase.instance.database;
    await db.delete('activities', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      _memActivities.clear();
      _nextId = 1;
      return;
    }
    final db = await AppDatabase.instance.database;
    await db.delete('activities');
  }

  Future<void> importActivities(List<Activity> activities) async {
    if (kIsWeb) {
      _memActivities.clear();
      _memActivities.addAll(activities);
      _nextId = activities.isEmpty
          ? 1
          : activities.map((a) => a.id ?? 0).reduce((a, b) => a > b ? a : b) +
                1;
      return;
    }
    final db = await AppDatabase.instance.database;
    final batch = db.batch();
    for (final a in activities) {
      batch.insert('activities', a.toMap());
    }
    await batch.commit();
  }
}

class ActivityOccurrenceRepository {
  static final List<ActivityOccurrence> _memOccurrences = [];
  static int _nextId = 1;

  Future<int> addOccurrence(ActivityOccurrence occurrence) async {
    if (kIsWeb) {
      final withId = occurrence.id ?? _nextId++;
      _memOccurrences.add(occurrence.copyWith(id: withId));
      return withId;
    }
    final db = await AppDatabase.instance.database;
    return db.insert('activity_occurrences', occurrence.toMap());
  }

  Future<List<ActivityOccurrence>> occurrencesForActivity(
    int activityId,
  ) async {
    if (kIsWeb) {
      return _memOccurrences.where((o) => o.activityId == activityId).toList();
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'activity_occurrences',
      where: 'activity_id = ?',
      whereArgs: [activityId],
      orderBy: 'timestamp DESC',
    );
    return maps.map((m) => ActivityOccurrence.fromMap(m)).toList();
  }

  Future<ActivityOccurrence?> latestOccurrence(int activityId) async {
    if (kIsWeb) {
      final filtered = _memOccurrences
          .where((o) => o.activityId == activityId)
          .toList();
      if (filtered.isEmpty) return null;
      filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      return filtered.first;
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'activity_occurrences',
      where: 'activity_id = ?',
      whereArgs: [activityId],
      orderBy: 'timestamp DESC',
      limit: 1,
    );
    if (maps.isEmpty) return null;
    return ActivityOccurrence.fromMap(maps.first);
  }

  Future<void> deleteOccurrence(int id) async {
    if (kIsWeb) {
      _memOccurrences.removeWhere((o) => o.id == id);
      return;
    }
    final db = await AppDatabase.instance.database;
    await db.delete('activity_occurrences', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<ActivityOccurrence>> listAllOccurrences() async {
    if (kIsWeb) {
      return List.of(_memOccurrences);
    }
    final db = await AppDatabase.instance.database;
    final maps = await db.query(
      'activity_occurrences',
      orderBy: 'timestamp DESC',
    );
    return maps.map((m) => ActivityOccurrence.fromMap(m)).toList();
  }

  Future<void> clearAll() async {
    if (kIsWeb) {
      _memOccurrences.clear();
      _nextId = 1;
      return;
    }
    final db = await AppDatabase.instance.database;
    await db.delete('activity_occurrences');
  }

  Future<void> importOccurrences(List<ActivityOccurrence> occurrences) async {
    if (kIsWeb) {
      _memOccurrences.clear();
      _memOccurrences.addAll(occurrences);
      _nextId = occurrences.isEmpty
          ? 1
          : occurrences.map((o) => o.id ?? 0).reduce((o, p) => o > p ? o : p) +
                1;
      return;
    }
    final db = await AppDatabase.instance.database;
    final batch = db.batch();
    for (final o in occurrences) {
      batch.insert('activity_occurrences', o.toMap());
    }
    await batch.commit();
  }
}
