import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../../services/widget_service.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habitsAsync = ref.watch(habitsForDateProvider);
    final selectedDate = ref.watch(selectedDateProvider);
    final userProfile = ref.watch(userProfileProvider);
    final cs = Theme.of(context).colorScheme;

    // Sync with Home Widget
    ref.listen(habitsForDateProvider, (previous, next) {
      next.whenData((data) {
        // Only update widget for today's habits
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        if (selectedDate.isAtSameMomentAs(today)) {
          WidgetService.refreshWithHabits(data);
        }
      });
    });

    return Scaffold(
      appBar: AppBar(
        title: Text('Hello, ${userProfile?.firstName ?? 'there'}'),
        actions: [
          IconButton(
            onPressed: () async {
              final DateTime? picked = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime(2030),
                builder: (context, child) {
                  return Theme(
                    data: Theme.of(context).copyWith(colorScheme: cs),
                    child: child!,
                  );
                },
              );
              if (picked != null) {
                ref.read(selectedDateProvider.notifier).state = DateTime(
                  picked.year,
                  picked.month,
                  picked.day,
                );
              }
            },
            icon: const Icon(Icons.calendar_month_rounded),
            tooltip: 'Select Date',
          ),
          IconButton(
            onPressed: () {
              final now = DateTime.now();
              ref.read(selectedDateProvider.notifier).state = DateTime(
                now.year,
                now.month,
                now.day,
              );
            },
            icon: const Icon(Icons.today_rounded),
            tooltip: 'Back to Today',
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: Text(
              DateFormat("EEE, MMM d ''yy").format(selectedDate),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: cs.primary,
              ),
            ),
          ),
          const _DateScroller(),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: Builder(
                key: ValueKey(selectedDate),
                builder: (context) => habitsAsync.when(
                  data: (habits) {
                    if (habits.isEmpty) {
                      return const Center(child: _HomeEmptyState());
                    }
                    final completed = habits.where((h) => h.done).length;
                    final total = habits.length;
                    final progress = total > 0 ? completed / total : 0.0;

                    return ListView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      children: [
                        _ProgressCard(
                          progress: progress,
                          completed: completed,
                          total: total,
                        ),
                        const SizedBox(height: 16),
                        ...habits.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 8.0),
                            child: _HomeHabitTile(item: item),
                          ),
                        ),
                      ],
                    );
                  },
                  loading: () =>
                      const Center(child: CircularProgressIndicator()),
                  error: (e, st) => Center(child: Text('Error: $e')),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DateScroller extends ConsumerStatefulWidget {
  const _DateScroller();

  @override
  ConsumerState<_DateScroller> createState() => _DateScrollerState();
}

class _DateScrollerState extends ConsumerState<_DateScroller> {
  late ScrollController _scrollController;
  final double itemWidth = 63.0; // 55 width + 8 horizontal padding
  final int _range = 100; // +/- 100 days

  @override
  void initState() {
    super.initState();
    final initialOffset = (_range * itemWidth);
    _scrollController = ScrollController(initialScrollOffset: initialOffset);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollToDate(ref.read(selectedDateProvider), animate: false);
    });
  }

  void _scrollToDate(DateTime date, {bool animate = true}) {
    if (!_scrollController.hasClients) return;

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final daysDiff = date.difference(today).inDays;
    final index = _range + daysDiff;

    if (index < 0 || index >= (_range * 2) + 1) return;

    final screenWidth = MediaQuery.of(context).size.width;
    final centerOffset =
        (index * itemWidth) -
        (screenWidth / 2) +
        (itemWidth / 2) +
        12; // +12 for list padding

    if (animate) {
      _scrollController.animateTo(
        centerOffset,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(centerOffset);
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedDate = ref.watch(selectedDateProvider);
    final cs = Theme.of(context).colorScheme;

    ref.listen(selectedDateProvider, (previous, next) {
      _scrollToDate(next);
    });

    final dates = List.generate((_range * 2) + 1, (index) {
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      return today.add(Duration(days: index - _range));
    });

    return Container(
      height: 90,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () {
              final newDate = selectedDate.subtract(const Duration(days: 1));
              ref.read(selectedDateProvider.notifier).state = newDate;
            },
            icon: Icon(Icons.chevron_left_rounded, color: cs.primary),
            visualDensity: VisualDensity.compact,
          ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 4),
              itemCount: dates.length,
              itemBuilder: (context, index) {
                final date = dates[index];
                final isSelected = DateUtils.isSameDay(date, selectedDate);
                final isToday = DateUtils.isSameDay(date, DateTime.now());

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: InkWell(
                    onTap: () {
                      HapticFeedback.selectionClick();
                      ref.read(selectedDateProvider.notifier).state = date;
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 55,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? cs.primary
                            : (isToday
                                  ? cs.primaryContainer.withOpacity(0.3)
                                  : Colors.transparent),
                        borderRadius: BorderRadius.circular(16),
                        border: isToday && !isSelected
                            ? Border.all(color: cs.primary.withOpacity(0.5))
                            : null,
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            DateFormat('E').format(date).toUpperCase(),
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: isSelected
                                  ? cs.onPrimary
                                  : cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            date.day.toString(),
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? cs.onPrimary : cs.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          IconButton(
            onPressed: () {
              final newDate = selectedDate.add(const Duration(days: 1));
              ref.read(selectedDateProvider.notifier).state = newDate;
            },
            icon: Icon(Icons.chevron_right_rounded, color: cs.primary),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final double progress;
  final int completed;
  final int total;

  const _ProgressCard({
    required this.progress,
    required this.completed,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      color: cs.primaryContainer.withOpacity(0.3),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: cs.primaryContainer),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Completion goal',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(
                      '$completed of $total habits completed',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Text(
                  '${(progress * 100).toInt()}%',
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: cs.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            LinearProgressIndicator(
              value: progress,
              borderRadius: BorderRadius.circular(8),
              minHeight: 8,
            ),
          ],
        ),
      ),
    );
  }
}

class _HomeEmptyState extends StatelessWidget {
  const _HomeEmptyState();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.all(24),
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withOpacity(0.5),
        borderRadius: BorderRadius.circular(32),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.event_available_rounded, size: 48, color: cs.primary),
          const SizedBox(height: 16),
          Text(
            'No habits for this day',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Try picking another date or check your schedule in the Habits tab.',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _HomeHabitTile extends ConsumerWidget {
  final ({Habit habit, bool done, int streak}) item;
  const _HomeHabitTile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final h = item.habit;
    final isDone = item.done;
    final streak = item.streak;
    final selectedDate = ref.watch(selectedDateProvider);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      decoration: BoxDecoration(
        color: isDone ? cs.primaryContainer.withOpacity(0.1) : cs.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDone ? cs.primary.withOpacity(0.2) : cs.outlineVariant,
        ),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: streak > 0
                ? Colors.orange.withOpacity(0.1)
                : cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.local_fire_department_rounded,
                color: streak > 0
                    ? Colors.orange
                    : cs.onSurfaceVariant.withOpacity(0.5),
                size: 16,
              ),
              const SizedBox(width: 2),
              Text(
                '$streak',
                style: TextStyle(
                  color: streak > 0
                      ? Colors.orange
                      : cs.onSurfaceVariant.withOpacity(0.5),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        title: Text(
          h.name,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            decoration: isDone ? TextDecoration.lineThrough : null,
            color: isDone ? cs.onSurface.withOpacity(0.5) : cs.onSurface,
          ),
        ),
        subtitle: Text(
          h.reminderTime != null
              ? 'Remind at ${h.reminderTime}'
              : 'Flexible time',
          style: TextStyle(color: cs.onSurfaceVariant.withOpacity(0.7)),
        ),
        trailing: IconButton.filledTonal(
          onPressed: () async {
            if (!isDone) {
              HapticFeedback.mediumImpact();
            } else {
              HapticFeedback.lightImpact();
            }
            await ref
                .read(entryRepositoryProvider)
                .setDone(habitId: h.id!, date: selectedDate, done: !isDone);
            ref.invalidate(entriesForDateProvider);
            ref.invalidate(habitsForDateProvider);
            ref.invalidate(habitHistoryProvider);
          },
          icon: Icon(
            isDone ? Icons.check_circle_rounded : Icons.circle_outlined,
          ),
          style: IconButton.styleFrom(
            backgroundColor: isDone ? cs.primary : cs.surfaceContainerHighest,
            foregroundColor: isDone ? cs.onPrimary : cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
