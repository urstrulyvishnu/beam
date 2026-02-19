import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'habit_form_sheet.dart';

class HabitsScreen extends ConsumerWidget {
  const HabitsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(allHabitsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('My Habits')),
      body: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
            return const Center(child: _Empty());
          }
          return RefreshIndicator(
            onRefresh: () => ref.refresh(allHabitsProvider.future),
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: habits.length,
              itemBuilder: (ctx, i) {
                final h = habits[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: _HabitCard(habit: h),
                );
              },
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          final habit = await showModalBottomSheet<Habit>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => const HabitFormSheet(),
          );
          if (habit != null) {
            await ref.read(habitRepositoryProvider).upsertHabit(habit);
            ref.invalidate(allHabitsProvider);
            ref.invalidate(habitsForDateProvider);
            ref.invalidate(habitHistoryProvider);
            if (context.mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Created ${habit.name}'), behavior: SnackBarBehavior.floating),
              );
            }
          }
        },
        icon: const Icon(Icons.add_rounded),
        label: const Text('New habit'),
      ),
    );
  }
}

class _HabitCard extends ConsumerWidget {
  final Habit habit;
  const _HabitCard({required this.habit});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final days = habit.daysOfWeek.isEmpty 
      ? 'Daily' 
      : habit.daysOfWeek.map((d) => ['Mon','Tue','Wed','Thu','Fri','Sat','Sun'][d-1]).join(' · ');

    return Card(
      child: InkWell(
        onTap: () async {
          final edited = await showModalBottomSheet<Habit>(
            context: context,
            isScrollControlled: true,
            showDragHandle: true,
            builder: (_) => HabitFormSheet(habit: habit),
          );
          if (edited != null) {
            await ref.read(habitRepositoryProvider).upsertHabit(edited);
            ref.invalidate(allHabitsProvider);
            ref.invalidate(habitsForDateProvider);
            ref.invalidate(habitHistoryProvider);
          }
        },
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: cs.primary.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.star_rounded, color: cs.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(habit.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 2),
                    Text(days, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: const Icon(Icons.more_vert_rounded),
                onSelected: (val) async {
                  if (val == 'edit') {
                    final edited = await showModalBottomSheet<Habit>(
                      context: context,
                      isScrollControlled: true,
                      showDragHandle: true,
                      builder: (_) => HabitFormSheet(habit: habit),
                    );
                    if (edited != null) {
                      await ref.read(habitRepositoryProvider).upsertHabit(edited);
                      ref.invalidate(allHabitsProvider);
                      ref.invalidate(habitsForDateProvider);
                      ref.invalidate(habitHistoryProvider);
                    }
                  } else if (val == 'delete') {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: const Text('Delete Habit?'),
                        content: Text('This will permanently delete "${habit.name}" and all its history.'),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Delete')),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await ref.read(habitRepositoryProvider).deleteHabit(habit.id!);
                      ref.invalidate(allHabitsProvider);
                      ref.invalidate(habitsForDateProvider);
                      ref.invalidate(habitHistoryProvider);
                    }
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit')),
                  const PopupMenuItem(value: 'delete', textStyle: TextStyle(color: Colors.red), child: Text('Delete')),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  const _Empty();
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.auto_awesome_rounded, size: 64, color: cs.primary.withOpacity(0.3)),
        const SizedBox(height: 16),
        Text('No habits found', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text('Start your journey by adding a habit.', textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant)),
      ],
    );
  }
}
