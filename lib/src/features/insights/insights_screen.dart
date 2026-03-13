import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/providers.dart';
import '../../data/models.dart';

class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(allHabitsProvider);
    final historyAsync = ref.watch(habitHistoryProvider);
    final mode = ref.watch(insightsModeProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<InsightsMode>(
                value: mode,
                icon: Icon(Icons.tune_rounded, size: 20, color: cs.primary),
                onChanged: (InsightsMode? newValue) {
                  if (newValue != null) {
                    ref.read(insightsModeProvider.notifier).state = newValue;
                  }
                },
                items: const [
                  DropdownMenuItem(
                    value: InsightsMode.days30,
                    child: Text('Last 30 Days'),
                  ),
                  DropdownMenuItem(
                    value: InsightsMode.weeks10,
                    child: Text('Last 10 Weeks'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: habitsAsync.when(
        data: (habits) {
          if (habits.isEmpty) {
            return const Center(
              child: Text('Add some habits to see insights!'),
            );
          }
          return historyAsync.when(
            data: (history) {
              return ListView.builder(
                padding: const EdgeInsets.all(20),
                itemCount: habits.length,
                itemBuilder: (context, index) {
                  final habit = habits[index];
                  final habitHistory = history[habit.id] ?? {};
                  if (mode == InsightsMode.days30) {
                    return _HabitInsightCard(
                      habit: habit,
                      history: habitHistory,
                    );
                  } else {
                    return _HabitWeeklyCard(
                      habit: habit,
                      history: habitHistory,
                    );
                  }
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
    final start = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(const Duration(days: 29));

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              habit.name,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 15,
                mainAxisSpacing: 4,
                crossAxisSpacing: 4,
              ),
              itemCount: 30,
              itemBuilder: (context, index) {
                final date = start.add(Duration(days: index));
                final dateOnly = DateTime(date.year, date.month, date.day);
                final done = history[dateOnly] ?? false;
                final isToday = isSameDay(date, now);
                final isFuture = dateOnly.isAfter(
                  DateTime(now.year, now.month, now.day),
                );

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
                    border: isToday
                        ? Border.all(color: cs.primary, width: 1)
                        : (!isFuture && !done
                              ? Border.all(
                                  color: cs.outlineVariant.withOpacity(0.2),
                                )
                              : null),
                  ),
                );
              },
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Consistency (30d)',
                  style: Theme.of(
                    context,
                  ).textTheme.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                ),
                Text(
                  '${history.values.where((v) => v).length}/30 Days',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }
}

class _HabitWeeklyCard extends StatelessWidget {
  final Habit habit;
  final Map<DateTime, bool> history;

  const _HabitWeeklyCard({required this.habit, required this.history});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final now = DateTime.now();

    // Generate last 10 weeks data
    final List<int> weeklyStats = [];
    final List<String> weekLabels = [];

    for (int i = 9; i >= 0; i--) {
      final weekEnd = now.subtract(Duration(days: i * 7));
      final weekStart = weekEnd.subtract(const Duration(days: 6));

      int count = 0;
      for (int d = 0; d < 7; d++) {
        final date = DateTime(
          weekStart.year,
          weekStart.month,
          weekStart.day,
        ).add(Duration(days: d));
        if (history[date] ?? false) count++;
      }
      weeklyStats.add(count);
      // Label like "Feb 12"
      weekLabels.add(DateFormat('MMM d').format(weekStart));
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              habit.name,
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 100,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(10, (index) {
                  final count = weeklyStats[index];
                  final heightFactor = count / 7.0;

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        width: 24,
                        height: 70 * heightFactor + 4,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [cs.primary, cs.primary.withOpacity(0.6)],
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                          ),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Center(
                          child: Text(
                            '$count',
                            style: const TextStyle(
                              fontSize: 10,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'W${index + 1}',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontSize: 8,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Weekly performance (Last 10 weeks)',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
