import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'data/providers.dart';
import 'features/home/home_shell.dart';

import 'features/onboarding/onboarding_screen.dart';

class BeamApp extends ConsumerStatefulWidget {
  const BeamApp({super.key});

  @override
  ConsumerState<BeamApp> createState() => _BeamAppState();
}

class _BeamAppState extends ConsumerState<BeamApp> {
  @override
  void initState() {
    super.initState();
    // Resync reminders on app start
    _resyncReminders();
  }

  Future<void> _resyncReminders() async {
    // Small delay to ensure DB and providers are ready
    await Future.delayed(const Duration(seconds: 1));
    await ref.read(reminderServiceProvider).resyncAllReminders();
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(themeModeProvider);
    final userProfile = ref.watch(userProfileProvider);
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF7C5CFF),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Beam',
      themeMode: themeMode,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        scaffoldBackgroundColor: colorScheme.surface,
        appBarTheme: AppBarTheme(
          backgroundColor: colorScheme.surface,
          elevation: 0,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          elevation: 0,
          color: colorScheme.surfaceContainerLow,
        ),
        bottomNavigationBarTheme: const BottomNavigationBarThemeData(
          elevation: 0,
        ),
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF7C5CFF),
          brightness: Brightness.dark,
          surface: const Color(0xFF121212),
        ),
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF121212),
          elevation: 0,
          centerTitle: false,
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
      ),
      home: userProfile == null ? const OnboardingScreen() : const HomeShell(),
    );
  }
}
