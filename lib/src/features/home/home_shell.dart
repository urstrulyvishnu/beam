import 'package:flutter/material.dart';

import '../home/home_screen.dart';
import '../habits/habits_screen.dart';
import '../recency/recency_screen.dart';
import '../mood/mood_screen.dart';
import '../insights/insights_screen.dart';
import '../settings/settings_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  final _screens = const [
    HomeScreen(),
    HabitsScreen(),
    RecencyScreen(),
    MoodScreen(),
    InsightsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final labels = [
      "Home",
      "Habits",
      "Recency",
      "Mood",
      "Insights",
      "Settings",
    ];
    final icons = [
      Icons.home_rounded,
      Icons.format_list_bulleted_rounded,
      Icons.history_rounded,
      Icons.face_retouching_natural_rounded,
      Icons.analytics_rounded,
      Icons.settings_suggest_rounded,
    ];
    final activeIcons = [
      Icons.home_rounded,
      Icons.format_list_bulleted_rounded,
      Icons.history_rounded,
      Icons.face_retouching_natural_rounded,
      Icons.analytics_rounded,
      Icons.settings_suggest_rounded,
    ];

    return Scaffold(
      body: IndexedStack(index: _index, children: _screens),
      bottomNavigationBar: NavigationBar(
        elevation: 0,
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: [
          for (var i = 0; i < labels.length; i++)
            NavigationDestination(
              icon: Icon(icons[i]),
              selectedIcon: Icon(activeIcons[i]),
              label: labels[i],
            ),
        ],
      ),
    );
  }
}
