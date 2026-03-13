import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../data/providers.dart';
import '../../data/models.dart';

class RecencyScreen extends ConsumerWidget {
  const RecencyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activitiesAsync = ref.watch(activitiesWithLatestOccurrenceProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recency Tracker'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_rounded),
            onPressed: () => _showAddActivityDialog(context, ref),
          ),
        ],
      ),
      body: activitiesAsync.when(
        data: (activities) {
          if (activities.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.history_rounded,
                    size: 64,
                    color: cs.primary.withOpacity(0.5),
                  ),
                  const SizedBox(height: 16),
                  const Text('No activities tracked yet.'),
                  const SizedBox(height: 8),
                  FilledButton.tonal(
                    onPressed: () => _showAddActivityDialog(context, ref),
                    child: const Text('Track your first activity'),
                  ),
                ],
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: activities.length,
            itemBuilder: (context, index) {
              final item = activities[index];
              return _ActivityRecencyTile(item: item);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }

  void _showAddActivityDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New Activity to Track'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Activity Name',
            hintText: 'e.g., Watered plants, Called Mom',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = controller.text.trim();
              if (name.isNotEmpty) {
                await ref
                    .read(activityRepositoryProvider)
                    .upsertActivity(Activity(name: name));
                ref.invalidate(allActivitiesProvider);
                ref.invalidate(activitiesWithLatestOccurrenceProvider);
                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _ActivityRecencyTile extends ConsumerWidget {
  final ({Activity activity, ActivityOccurrence? latest}) item;
  const _ActivityRecencyTile({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = Theme.of(context).colorScheme;
    final activity = item.activity;
    final latest = item.latest;

    String timeAgo = 'Never done';
    String lastDate = '-';

    if (latest != null) {
      final now = DateTime.now();
      final difference = now.difference(latest.timestamp);
      final days = difference.inDays;

      if (days == 0) {
        timeAgo = 'Today';
      } else if (days == 1) {
        timeAgo = 'Yesterday';
      } else {
        timeAgo = '$days days ago';
      }

      lastDate = DateFormat('MMM d, yyyy • h:mm a').format(latest.timestamp);
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: cs.outlineVariant.withOpacity(0.5)),
      ),
      elevation: 0,
      color: cs.surface,
      child: InkWell(
        onTap: () => _showHistorySheet(context, ref, activity),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                activity.name,
                                style: Theme.of(context).textTheme.titleLarge
                                    ?.copyWith(fontWeight: FontWeight.bold),
                              ),
                            ),
                            PopupMenuButton<String>(
                              icon: Icon(
                                Icons.more_vert_rounded,
                                size: 20,
                                color: cs.onSurfaceVariant,
                              ),
                              padding: EdgeInsets.zero,
                              onSelected: (val) {
                                if (val == 'delete') {
                                  _confirmDeleteActivity(
                                    context,
                                    ref,
                                    activity,
                                  );
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'delete',
                                  child: Row(
                                    children: [
                                      Icon(
                                        Icons.delete_outline_rounded,
                                        size: 20,
                                        color: Colors.red,
                                      ),
                                      SizedBox(width: 12),
                                      Text(
                                        'Delete Activity',
                                        style: TextStyle(color: Colors.red),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Last: $lastDate',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: latest == null
                          ? cs.surfaceContainerHighest
                          : cs.primaryContainer,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      timeAgo,
                      style: TextStyle(
                        color: latest == null
                            ? cs.onSurfaceVariant
                            : cs.onPrimaryContainer,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => _recordOccurrence(
                        context,
                        ref,
                        activity.id!,
                        custom: true,
                      ),
                      icon: const Icon(Icons.calendar_month_rounded, size: 18),
                      label: const Text('Pick Date'),
                      style: OutlinedButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _recordOccurrence(
                        context,
                        ref,
                        activity.id!,
                        custom: false,
                      ),
                      icon: const Icon(Icons.add_task_rounded, size: 18),
                      label: const Text('Done Now'),
                      style: FilledButton.styleFrom(
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _confirmDeleteActivity(
    BuildContext context,
    WidgetRef ref,
    Activity activity,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Activity?'),
        content: Text(
          'This will permanently remove "${activity.name}" and all its recorded history. This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              await ref
                  .read(activityRepositoryProvider)
                  .deleteActivity(activity.id!);
              ref.invalidate(allActivitiesProvider);
              ref.invalidate(activitiesWithLatestOccurrenceProvider);
              if (context.mounted) Navigator.pop(context);
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete Everything'),
          ),
        ],
      ),
    );
  }

  void _showHistorySheet(
    BuildContext context,
    WidgetRef ref,
    Activity activity,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.6,
        minChildSize: 0.4,
        maxChildSize: 0.9,
        builder: (context, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            children: [
              Container(
                margin: const EdgeInsets.symmetric(vertical: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  '${activity.name} History',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: Consumer(
                  builder: (context, ref, child) {
                    final historyAsync = ref.watch(
                      activityHistoryProvider(activity.id!),
                    );
                    return historyAsync.when(
                      data: (occurrences) {
                        if (occurrences.isEmpty) {
                          return const Center(
                            child: Text('No recorded occurrences yet.'),
                          );
                        }
                        return ListView.separated(
                          controller: scrollController,
                          itemCount: occurrences.length,
                          separatorBuilder: (context, index) =>
                              const Divider(indent: 72, height: 1),
                          itemBuilder: (context, index) {
                            final o = occurrences[index];
                            final dateStr = DateFormat(
                              'EEEE, MMM d, yyyy',
                            ).format(o.timestamp);
                            final timeStr = DateFormat(
                              'h:mm a',
                            ).format(o.timestamp);
                            return ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: Theme.of(context)
                                      .colorScheme
                                      .primaryContainer
                                      .withOpacity(0.5),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.event_available_rounded,
                                  color: Theme.of(context).colorScheme.primary,
                                  size: 20,
                                ),
                              ),
                              title: Text(dateStr),
                              subtitle: Text(timeStr),
                              trailing: IconButton(
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                ),
                                onPressed: () async {
                                  if (o.id != null) {
                                    await ref
                                        .read(
                                          activityOccurrenceRepositoryProvider,
                                        )
                                        .deleteOccurrence(o.id!);
                                    ref.invalidate(
                                      activityHistoryProvider(activity.id!),
                                    );
                                    ref.invalidate(
                                      activitiesWithLatestOccurrenceProvider,
                                    );
                                  }
                                },
                              ),
                            );
                          },
                        );
                      },
                      loading: () =>
                          const Center(child: CircularProgressIndicator()),
                      error: (e, st) => Center(child: Text('Error: $e')),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _recordOccurrence(
    BuildContext context,
    WidgetRef ref,
    int activityId, {
    required bool custom,
  }) async {
    DateTime timestamp = DateTime.now();

    if (custom) {
      final date = await showDatePicker(
        context: context,
        initialDate: timestamp,
        firstDate: DateTime(2000),
        lastDate: DateTime.now(),
      );
      if (date == null) return;

      if (context.mounted) {
        final time = await showTimePicker(
          context: context,
          initialTime: TimeOfDay.now(),
        );
        if (time != null) {
          timestamp = DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          );
        } else {
          timestamp = DateTime(date.year, date.month, date.day);
        }
      }
    }

    await ref
        .read(activityOccurrenceRepositoryProvider)
        .addOccurrence(
          ActivityOccurrence(activityId: activityId, timestamp: timestamp),
        );

    ref.invalidate(activitiesWithLatestOccurrenceProvider);
    ref.invalidate(activityHistoryProvider(activityId));
  }
}
