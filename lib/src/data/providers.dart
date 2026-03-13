import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'repositories.dart';
import 'models.dart';
import '../services/data_service.dart';
import '../services/reminder_service.dart';
import '../services/notification_service.dart';

final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(),
);

final habitRepositoryProvider = Provider((ref) => HabitRepository());
final entryRepositoryProvider = Provider((ref) => HabitEntryRepository());
final moodRepositoryProvider = Provider((ref) => MoodRepository());
final activityRepositoryProvider = Provider((ref) => ActivityRepository());
final activityOccurrenceRepositoryProvider = Provider(
  (ref) => ActivityOccurrenceRepository(),
);

final dataServiceProvider = Provider(
  (ref) => DataService(
    habitRepo: ref.watch(habitRepositoryProvider),
    entryRepo: ref.watch(entryRepositoryProvider),
    moodRepo: ref.watch(moodRepositoryProvider),
    activityRepo: ref.watch(activityRepositoryProvider),
    occurrenceRepo: ref.watch(activityOccurrenceRepositoryProvider),
  ),
);

final reminderServiceProvider = Provider(
  (ref) => ReminderService(
    ref.watch(habitRepositoryProvider),
    NotificationService.instance,
  ),
);

final selectedDateProvider = StateProvider<DateTime>((ref) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
});

final allHabitsProvider = FutureProvider<List<Habit>>((ref) async {
  final repo = ref.watch(habitRepositoryProvider);
  return repo.listHabits();
});

final entriesForDateProvider = FutureProvider<List<HabitEntry>>((ref) async {
  final repo = ref.watch(entryRepositoryProvider);
  final date = ref.watch(selectedDateProvider);
  return repo.entriesForRange(date, date);
});

final allMoodsProvider = FutureProvider<List<MoodEntry>>((ref) async {
  final repo = ref.watch(moodRepositoryProvider);
  return repo.listMoods();
});

final habitHistoryProvider = FutureProvider<Map<int, Map<DateTime, bool>>>((
  ref,
) async {
  final entryRepo = ref.watch(entryRepositoryProvider);
  final now = DateTime.now();
  // Fetch at least 70 days for the 10 weeks view
  final start = now.subtract(const Duration(days: 70));

  final entries = await entryRepo.entriesForRange(start, now);

  final map = <int, Map<DateTime, bool>>{};
  for (final e in entries) {
    if (!map.containsKey(e.habitId)) map[e.habitId] = {};
    final date = DateTime(e.date.year, e.date.month, e.date.day);
    map[e.habitId]![date] = e.done;
  }
  return map;
});

final habitsForDateProvider =
    FutureProvider<List<({Habit habit, bool done, int streak})>>((ref) async {
      final habits = await ref.watch(allHabitsProvider.future);
      final entries = await ref.watch(entriesForDateProvider.future);
      final entryRepo = ref.watch(entryRepositoryProvider);
      final date = ref.watch(selectedDateProvider);

      final weekday = date.weekday;
      final filtered = habits
          .where((h) => h.daysOfWeek.isEmpty || h.daysOfWeek.contains(weekday))
          .toList();

      final results = <({Habit habit, bool done, int streak})>[];

      for (final h in filtered) {
        final done = entries.any((e) => e.habitId == h.id && e.done);
        final habitEntries = await entryRepo.entriesForHabitInRange(
          h.id!,
          date.subtract(const Duration(days: 90)),
          date,
        );
        final streak = _calculateStreak(habitEntries, h, date);
        results.add((habit: h, done: done, streak: streak));
      }
      return results;
    });

int _calculateStreak(List<HabitEntry> entries, Habit habit, DateTime onDate) {
  if (entries.isEmpty) return 0;
  final entryMap = {
    for (final e in entries)
      DateTime(e.date.year, e.date.month, e.date.day): e.done,
  };
  int streak = 0;
  DateTime currentCheck = onDate;
  if (!(entryMap[currentCheck] ?? false)) {
    currentCheck = currentCheck.subtract(const Duration(days: 1));
  }
  while (true) {
    final weekday = currentCheck.weekday;
    bool isTargetDay =
        habit.daysOfWeek.isEmpty || habit.daysOfWeek.contains(weekday);
    if (isTargetDay) {
      if (entryMap[currentCheck] ?? false) {
        streak++;
      } else {
        break;
      }
    }
    currentCheck = currentCheck.subtract(const Duration(days: 1));
    if (streak > 365) break;
    if (currentCheck.isBefore(onDate.subtract(const Duration(days: 365))))
      break;
  }
  return streak;
}

final allActivitiesProvider = FutureProvider<List<Activity>>((ref) async {
  final repo = ref.watch(activityRepositoryProvider);
  return repo.listActivities();
});

final activitiesWithLatestOccurrenceProvider =
    FutureProvider<List<({Activity activity, ActivityOccurrence? latest})>>((
      ref,
    ) async {
      final activities = await ref.watch(allActivitiesProvider.future);
      final occurrenceRepo = ref.watch(activityOccurrenceRepositoryProvider);

      final results = <({Activity activity, ActivityOccurrence? latest})>[];
      for (final a in activities) {
        final latest = await occurrenceRepo.latestOccurrence(a.id!);
        results.add((activity: a, latest: latest));
      }

      // Sort by latest occurrence (most recent first)
      results.sort((a, b) {
        if (a.latest == null && b.latest == null) return 0;
        if (a.latest == null) return 1;
        if (b.latest == null) return -1;
        return b.latest!.timestamp.compareTo(a.latest!.timestamp);
      });

      return results;
    });

final activityHistoryProvider =
    FutureProvider.family<List<ActivityOccurrence>, int>((
      ref,
      activityId,
    ) async {
      final repo = ref.watch(activityOccurrenceRepositoryProvider);
      return repo.occurrencesForActivity(activityId);
    });

final themeModeProvider = StateProvider<ThemeMode>((ref) => ThemeMode.system);

enum InsightsMode { days30, weeks10 }

final insightsModeProvider = StateProvider<InsightsMode>(
  (ref) => InsightsMode.days30,
);

class UserProfile {
  final String firstName;
  final String lastName;
  UserProfile({required this.firstName, required this.lastName});
}

final userProfileProvider =
    StateNotifierProvider<UserProfileNotifier, UserProfile?>((ref) {
      final prefs = ref.watch(sharedPreferencesProvider);
      return UserProfileNotifier(prefs);
    });

class UserProfileNotifier extends StateNotifier<UserProfile?> {
  final SharedPreferences prefs;
  UserProfileNotifier(this.prefs) : super(null) {
    _load();
  }

  void _load() {
    final firstName = prefs.getString('first_name');
    final lastName = prefs.getString('last_name');
    if (firstName != null && lastName != null) {
      state = UserProfile(firstName: firstName, lastName: lastName);
    }
  }

  Future<void> updateName(String first, String last) async {
    await prefs.setString('first_name', first);
    await prefs.setString('last_name', last);
    state = UserProfile(firstName: first, lastName: last);
  }
}
