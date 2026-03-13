import 'dart:convert';

class Habit {
  final int? id;
  final String name;
  final bool archived;
  // daysOfWeek: list of ints 1(Mon)..7(Sun); empty means daily
  final List<int> daysOfWeek;
  final String? reminderTime; // HH:mm (24h), optional

  const Habit({
    this.id,
    required this.name,
    this.archived = false,
    this.daysOfWeek = const [],
    this.reminderTime,
  });

  Habit copyWith({
    int? id,
    String? name,
    bool? archived,
    List<int>? daysOfWeek,
    String? reminderTime,
  }) => Habit(
    id: id ?? this.id,
    name: name ?? this.name,
    archived: archived ?? this.archived,
    daysOfWeek: daysOfWeek ?? this.daysOfWeek,
    reminderTime: reminderTime ?? this.reminderTime,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'archived': archived ? 1 : 0,
    'days_of_week': jsonEncode(daysOfWeek),
    'reminder_time': reminderTime,
  };

  static Habit fromMap(Map<String, Object?> map) => Habit(
    id: map['id'] as int?,
    name: map['name'] as String,
    archived: (map['archived'] as int) == 1,
    daysOfWeek: List<int>.from(
      jsonDecode((map['days_of_week'] as String?) ?? '[]'),
    ),
    reminderTime: map['reminder_time'] as String?,
  );
}

class HabitEntry {
  final int? id;
  final int habitId;
  final DateTime date; // stored as yyyy-MM-dd
  final bool done;

  const HabitEntry({
    this.id,
    required this.habitId,
    required this.date,
    required this.done,
  });

  Map<String, Object?> toMap() => {
    'id': id,
    'habit_id': habitId,
    'date': _fmt(date),
    'done': done ? 1 : 0,
  };

  static HabitEntry fromMap(Map<String, Object?> map) => HabitEntry(
    id: map['id'] as int?,
    habitId: map['habit_id'] as int,
    date: DateTime.parse(map['date'] as String),
    done: (map['done'] as int) == 1,
  );
}

class MoodEntry {
  final int? id;
  final DateTime date;
  final int mood; // 1..5
  final String? note;

  const MoodEntry({this.id, required this.date, required this.mood, this.note});

  Map<String, Object?> toMap() => {
    'id': id,
    'date': _fmt(date),
    'mood': mood,
    'note': note,
  };

  static MoodEntry fromMap(Map<String, Object?> map) => MoodEntry(
    id: map['id'] as int?,
    date: DateTime.parse(map['date'] as String),
    mood: map['mood'] as int,
    note: map['note'] as String?,
  );
}

String _fmt(DateTime d) =>
    DateTime(d.year, d.month, d.day).toIso8601String().split('T').first;

class Activity {
  final int? id;
  final String name;
  final bool archived;

  const Activity({this.id, required this.name, this.archived = false});

  Activity copyWith({int? id, String? name, bool? archived}) => Activity(
    id: id ?? this.id,
    name: name ?? this.name,
    archived: archived ?? this.archived,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'name': name,
    'archived': archived ? 1 : 0,
  };

  static Activity fromMap(Map<String, Object?> map) => Activity(
    id: map['id'] as int?,
    name: map['name'] as String,
    archived: (map['archived'] as int) == 1,
  );
}

class ActivityOccurrence {
  final int? id;
  final int activityId;
  final DateTime timestamp;

  const ActivityOccurrence({
    this.id,
    required this.activityId,
    required this.timestamp,
  });

  ActivityOccurrence copyWith({
    int? id,
    int? activityId,
    DateTime? timestamp,
  }) => ActivityOccurrence(
    id: id ?? this.id,
    activityId: activityId ?? this.activityId,
    timestamp: timestamp ?? this.timestamp,
  );

  Map<String, Object?> toMap() => {
    'id': id,
    'activity_id': activityId,
    'timestamp': timestamp.toIso8601String(),
  };

  static ActivityOccurrence fromMap(Map<String, Object?> map) =>
      ActivityOccurrence(
        id: map['id'] as int?,
        activityId: map['activity_id'] as int,
        timestamp: DateTime.parse(map['timestamp'] as String),
      );
}
