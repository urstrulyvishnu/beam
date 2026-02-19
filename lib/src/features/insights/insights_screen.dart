import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/providers.dart';
import '../../data/models.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(allHabitsProvider);
    final historyAsync = ref.watch(habitHistoryProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Consistency')),
      body: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
             return const Center(child: Text('Add some habits to see insights!'));
          }
          return historyAsync.when(
            data: (history) {
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: habits.length,
                itemBuilder: (context, index) {
                  final habit = habits[index];
                  final habitHistory = history[habit.id] ?? {};
                  return _HabitInsightCard(habit: habit, history: habitHistory);
                },
              );
            },
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (e, st) => Center(child: Text('Error: $e')),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _HabitInsightCard extends StatelessWidget {
  final Habit habit;
  final Map<DateTime, bool> history;

  const _HabitInsightCard({required this.habit, required this.history});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();
    // 30 days total, shown in 2 rows of 15
    final start = now.subtract(const Duration(days: 29));

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(habit.name, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 15, // 15 days in a row
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: 30,
              itemBuilder: (context, index) {
                final date = start.add(Duration(days: index));
                final dateOnly = DateTime(date.year, date.month, date.day);
                final done = history[dateOnly] ?? false;
                final isFuture = dateOnly.isAfter(DateTime(now.year, now.month, now.day));
                
                Color color = cs.surfaceContainerHighest.withOpacity(0.3);
                if (isFuture) {
                  color = Colors.transparent;
                } else if (done) {
                  color = cs.primary;
                }

                return Container(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(2),
                    border: !isFuture && !done ? Border.all(color: cs.outlineVariant.withOpacity(0.2)) : null,
                  ),
                );
              },
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Last 30 days', style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant)),
                Text('${history.values.where((v) => v).length}/30 Days', 
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(color: cs.primary, fontWeight: FontWeight.bold)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
