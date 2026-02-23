import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

class MoodScreen extends ConsumerStatefulWidget {
  const MoodScreen({super.key});

  @override
  ConsumerState<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends ConsumerState<MoodScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay = DateTime.now();

  final Map<int, (String, String, Color)> _moodInfo = {
    1: ('😫', 'Awful', Colors.red),
    2: ('🙁', 'Bad', Colors.orange),
    3: ('😐', 'Okay', Colors.amber),
    4: ('😊', 'Good', Colors.lightGreen),
    5: ('🤩', 'Great', Colors.green),
  };

  @override
  Widget build(BuildContext context) {
    final moodsAsync = ref.watch(allMoodsProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Mood Tracker'), centerTitle: true),
      body: moodsAsync.when(
        data: (moods) {
          final moodMap = <DateTime, int>{
            for (final m in moods)
              DateTime(m.date.year, m.date.month, m.date.day): m.mood,
          };

          final currentDayMood =
              moodMap[DateTime(
                _selectedDay!.year,
                _selectedDay!.month,
                _selectedDay!.day,
              )];

          return SingleChildScrollView(
            child: Column(
              children: [
                const SizedBox(height: 16),
                _MoodInputSection(
                  key: ValueKey(_selectedDay),
                  selectedDay: _selectedDay!,
                  initialMood: currentDayMood,
                  moodInfo: _moodInfo,
                  onMoodSaved: (mood) async {
                    await ref
                        .read(moodRepositoryProvider)
                        .upsertMood(MoodEntry(date: _selectedDay!, mood: mood));
                    ref.invalidate(allMoodsProvider);
                  },
                ),
                const SizedBox(height: 24),
                _buildCalendar(cs, moodMap),
                const SizedBox(height: 32),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, st) => Center(child: Text('Error: $e')),
      ),
    );
  }

  Widget _buildCalendar(ColorScheme cs, Map<DateTime, int> moodMap) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      elevation: 0,
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(8.0),
        child: TableCalendar(
          firstDay: DateTime.utc(2020, 1, 1),
          lastDay: DateTime.utc(2030, 12, 31),
          focusedDay: _focusedDay,
          selectedDayPredicate: (d) => isSameDay(d, _selectedDay),
          rowHeight: 48,
          onDaySelected: (selectedDay, focusedDay) {
            setState(() {
              _selectedDay = selectedDay;
              _focusedDay = focusedDay;
            });
          },
          calendarStyle: CalendarStyle(
            todayDecoration: BoxDecoration(
              color: cs.primary.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: cs.primary.withOpacity(0.5)),
            ),
            todayTextStyle: TextStyle(
              color: cs.primary,
              fontWeight: FontWeight.bold,
            ),
            selectedDecoration: BoxDecoration(
              color: cs.primary,
              shape: BoxShape.circle,
            ),
            outsideDaysVisible: false,
          ),
          headerStyle: const HeaderStyle(
            formatButtonVisible: false,
            titleCentered: true,
            titleTextStyle: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          calendarBuilders: CalendarBuilders(
            markerBuilder: (context, day, events) {
              final mood = moodMap[DateTime(day.year, day.month, day.day)];
              if (mood != null) {
                return Positioned(
                  bottom: 4,
                  child: Text(
                    _moodInfo[mood]!.$1,
                    style: const TextStyle(fontSize: 10),
                  ),
                );
              }
              return null;
            },
          ),
        ),
      ),
    );
  }
}

class _MoodInputSection extends StatefulWidget {
  final DateTime selectedDay;
  final int? initialMood;
  final Map<int, (String, String, Color)> moodInfo;
  final Function(int) onMoodSaved;

  const _MoodInputSection({
    super.key,
    required this.selectedDay,
    this.initialMood,
    required this.moodInfo,
    required this.onMoodSaved,
  });

  @override
  State<_MoodInputSection> createState() => _MoodInputSectionState();
}

class _MoodInputSectionState extends State<_MoodInputSection> {
  late double _currentMoodValue;
  bool _isSaved = false;

  @override
  void initState() {
    super.initState();
    _currentMoodValue = (widget.initialMood ?? 3).toDouble();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final moodInt = _currentMoodValue.round();
    final (emoji, label, color) = widget.moodInfo[moodInt]!;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity(0.15), color.withOpacity(0.05)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(32),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Text(
            isSameDay(widget.selectedDay, DateTime.now())
                ? "How are you today?"
                : "How was your day?",
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 16),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            transitionBuilder: (Widget child, Animation<double> animation) {
              return ScaleTransition(scale: animation, child: child);
            },
            child: Text(
              emoji,
              key: ValueKey(emoji),
              style: const TextStyle(fontSize: 80),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w900,
              color: color,
            ),
          ),
          const SizedBox(height: 32),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              activeTrackColor: color,
              inactiveTrackColor: color.withOpacity(0.2),
              thumbColor: Colors.white,
              overlayColor: color.withOpacity(0.1),
              trackHeight: 12,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 14),
              tickMarkShape: const RoundSliderTickMarkShape(tickMarkRadius: 0),
            ),
            child: Slider(
              value: _currentMoodValue,
              min: 1,
              max: 5,
              divisions: 4,
              onChanged: (val) {
                if (val.round() != _currentMoodValue.round()) {
                  HapticFeedback.selectionClick();
                }
                setState(() {
                  _currentMoodValue = val;
                  _isSaved = false;
                });
              },
              onChangeEnd: (val) {
                HapticFeedback.mediumImpact();
                widget.onMoodSaved(val.round());
                setState(() => _isSaved = true);
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                for (var i = 1; i <= 5; i++)
                  Text(
                    widget.moodInfo[i]!.$1,
                    style: TextStyle(
                      fontSize: 18,
                      color: i == moodInt
                          ? Colors.black
                          : Colors.grey.withOpacity(0.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          AnimatedOpacity(
            opacity: _isSaved ? 1.0 : 0.0,
            duration: const Duration(milliseconds: 300),
            child: Text(
              "Mood saved!",
              style: TextStyle(color: color, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
