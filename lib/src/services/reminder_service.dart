import '../data/repositories.dart';
import 'notification_service.dart';

class ReminderService {
  final HabitRepository _habitRepo;
  final NotificationService _notificationService;

  ReminderService(this._habitRepo, this._notificationService);

  Future<void> resyncAllReminders() async {
    // Optional: Cancel all first to start clean
    // await _notificationService.cancelAll();

    final habits = await _habitRepo.listHabits();
    for (final habit in habits) {
      if (habit.reminderTime != null && !habit.archived) {
        await _notificationService.scheduleHabitReminders(habit);
      } else {
        await _notificationService.cancelHabitReminders(habit.id!);
      }
    }
  }

  Future<void> resyncHabit(int habitId) async {
    final habits = await _habitRepo.listHabits();
    final habit = habits.where((h) => h.id == habitId).firstOrNull;

    if (habit != null && habit.reminderTime != null && !habit.archived) {
      await _notificationService.scheduleHabitReminders(habit);
    } else {
      await _notificationService.cancelHabitReminders(habitId);
    }
  }
}
