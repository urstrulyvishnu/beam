import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:home_widget/home_widget.dart';

import 'src/app.dart';
import 'src/services/notification_service.dart';
import 'src/data/providers.dart';
import 'src/data/repositories.dart';

@pragma('vm:entry-point')
Future<void> backgroundCallback(Uri? uri) async {
  debugPrint('--- [HOME WIDGET] Background callback received: $uri ---');
  if (uri?.host == 'complete') {
    final habitId = int.tryParse(uri?.queryParameters['id'] ?? '');
    if (habitId != null) {
      debugPrint('[HOME WIDGET] Marking habit $habitId as DONE');
      final now = DateTime.now();
      final date = DateTime(now.year, now.month, now.day);

      try {
        await HabitEntryRepository().setDone(
          habitId: habitId,
          date: date,
          done: true,
        );
        debugPrint('[HOME WIDGET] Database update SUCCESS');

        // Update widget to 'done' state
        await HomeWidget.saveWidgetData('habit_done', true);
        await HomeWidget.updateWidget(androidName: 'HabitWidgetProvider');
        debugPrint('[HOME WIDGET] Widget UI update requested');
      } catch (e) {
        debugPrint('[HOME WIDGET] ERROR: $e');
      }
    } else {
      debugPrint('[HOME WIDGET] ERROR: habitId is null');
    }
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize timezone
  tz.initializeTimeZones();
  try {
    final timeZoneName = await FlutterTimezone.getLocalTimezone();
    var identifier = timeZoneName.identifier;

    // Fix for common alias issues on Web/certain platforms
    if (identifier == 'Asia/Calcutta') {
      identifier = 'Asia/Kolkata';
    }

    tz.setLocalLocation(tz.getLocation(identifier));
  } catch (e) {
    debugPrint('Timezone detection failed: $e. Falling back to UTC.');
    tz.setLocalLocation(tz.getLocation('UTC'));
  }

  await NotificationService.instance.init();

  // Initialize HomeWidget
  if (!kIsWeb) {
    HomeWidget.registerBackgroundCallback(backgroundCallback);
  }

  final prefs = await SharedPreferences.getInstance();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: const BeamApp(),
    ),
  );
}
