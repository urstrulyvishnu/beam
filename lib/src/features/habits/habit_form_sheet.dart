import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../data/models.dart';

class HabitFormSheet extends StatefulWidget {
  final Habit? habit;
  const HabitFormSheet({super.key, this.habit});

  @override
  State<HabitFormSheet> createState() => _HabitFormSheetState();
}

class _HabitFormSheetState extends State<HabitFormSheet> {
  late TextEditingController _controller;
  late Set<int> _selected;
  String? _reminder; // HH:mm

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.habit?.name);
    _selected = widget.habit?.daysOfWeek.toSet() ?? {1, 2, 3, 4, 5, 6, 7};
    _reminder = widget.habit?.reminderTime;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final cs = Theme.of(context).colorScheme;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.habit == null ? 'Create New Habit' : 'Edit Habit',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _controller,
                autofocus: widget.habit == null,
                decoration: InputDecoration(
                  labelText: 'Habit Name',
                  hintText: 'e.g., Morning Medidation',
                  filled: true,
                  fillColor: cs.surfaceContainerLow,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: const Icon(Icons.edit_note_rounded),
                ),
              ),
              const SizedBox(height: 32),
              Text(
                'Repeat on',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                child: Row(
                  children: [
                    for (var i = 0; i < 7; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(days[i]),
                          selected: _selected.contains(i + 1),
                          showCheckmark: false,
                          selectedColor: cs.primary,
                          labelStyle: TextStyle(
                            color: _selected.contains(i + 1)
                                ? cs.onPrimary
                                : cs.onSurface,
                            fontWeight: FontWeight.bold,
                          ),
                          onSelected: (v) {
                            HapticFeedback.selectionClick();
                            setState(() {
                              if (v) {
                                _selected.add(i + 1);
                              } else {
                                if (_selected.length > 1) {
                                  _selected.remove(i + 1);
                                }
                              }
                            });
                          },
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 32),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(Icons.alarm_rounded, color: cs.primary),
                ),
                title: const Text(
                  'Reminder',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(_reminder ?? 'Not set'),
                trailing: TextButton(
                  onPressed: () async {
                    final now = TimeOfDay.now();
                    final initialTime = _reminder != null
                        ? TimeOfDay(
                            hour: int.parse(_reminder!.split(':')[0]),
                            minute: int.parse(_reminder!.split(':')[1]),
                          )
                        : now;
                    final t = await showTimePicker(
                      context: context,
                      initialTime: initialTime,
                    );
                    if (t != null) {
                      HapticFeedback.mediumImpact();
                      final h = t.hour.toString().padLeft(2, '0');
                      final m = t.minute.toString().padLeft(2, '0');
                      setState(() => _reminder = '$h:$m');
                    }
                  },
                  child: Text(_reminder == null ? 'Set Time' : 'Change'),
                ),
              ),
              if (_reminder != null)
                TextButton.icon(
                  onPressed: () {
                    HapticFeedback.lightImpact();
                    setState(() => _reminder = null);
                  },
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Remove reminder'),
                  style: TextButton.styleFrom(foregroundColor: cs.error),
                ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                height: 56,
                child: FilledButton(
                  onPressed: () {
                    final name = _controller.text.trim();
                    if (name.isEmpty) {
                      HapticFeedback.heavyImpact();
                      return;
                    }
                    HapticFeedback.mediumImpact();
                    final habit = Habit(
                      id: widget.habit?.id,
                      name: name,
                      daysOfWeek: _selected.toList(),
                      reminderTime: _reminder,
                      archived: widget.habit?.archived ?? false,
                    );
                    Navigator.of(context).pop(habit);
                  },
                  style: FilledButton.styleFrom(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    widget.habit == null ? 'Create Habit' : 'Save Changes',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }
}
