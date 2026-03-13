import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import '../../data/providers.dart';
import '../../services/notification_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final userProfile = ref.watch(userProfileProvider);
    final isDark =
        themeMode == ThemeMode.dark ||
        (themeMode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _Section(
            title: 'Profile',
            children: [
              ListTile(
                leading: const Icon(Icons.person_outline_rounded),
                title: Text(
                  '${userProfile?.firstName} ${userProfile?.lastName}',
                ),
                subtitle: const Text('Tap to edit name'),
                onTap: () => _showEditNameDialog(context, ref, userProfile),
              ),
            ],
          ),
          _Section(
            title: 'Appearance',
            children: [
              SwitchListTile(
                value: isDark,
                onChanged: (val) {
                  ref.read(themeModeProvider.notifier).state = val
                      ? ThemeMode.dark
                      : ThemeMode.light;
                },
                title: const Text('Dark mode'),
                secondary: const Icon(Icons.dark_mode_rounded),
              ),
            ],
          ),
          _Section(
            title: 'Notifications',
            children: [
              ListTile(
                leading: const Icon(Icons.notification_important_rounded),
                title: const Text('Test Notification'),
                subtitle: const Text('Trigger a test reminder'),
                onTap: () async {
                  await NotificationService.instance.showTestNotification();
                },
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.timer_rounded),
                title: const Text('Test 10s Delay'),
                subtitle: const Text('Schedule for 10s from now'),
                onTap: () async {
                  await NotificationService.instance.scheduleTestInTenSeconds();
                },
              ),
            ],
          ),
          _Section(
            title: 'Data Management',
            children: [
              ListTile(
                leading: const Icon(Icons.download_rounded),
                title: const Text('Export data'),
                subtitle: const Text('Copy backup to clipboard'),
                onTap: () async {
                  final data = await ref.read(dataServiceProvider).exportData();
                  await Clipboard.setData(ClipboardData(text: data));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Backup copied to clipboard'),
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  }
                },
              ),
              const Divider(height: 1, indent: 56),
              ListTile(
                leading: const Icon(Icons.upload_rounded),
                title: const Text('Import data'),
                subtitle: const Text('Restore from clipboard'),
                onTap: () => _showImportDialog(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 100),
          Center(
            child: Opacity(
              opacity: 0.5,
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.asset(
                      'assets/logo.png',
                      width: 48,
                      height: 48,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('Beam v1.0.0', style: TextStyle(fontSize: 12)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _showEditNameDialog(
    BuildContext context,
    WidgetRef ref,
    UserProfile? profile,
  ) {
    final firstController = TextEditingController(text: profile?.firstName);
    final lastController = TextEditingController(text: profile?.lastName);

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Edit Profile'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: firstController,
              decoration: const InputDecoration(labelText: 'First Name'),
            ),
            TextField(
              controller: lastController,
              decoration: const InputDecoration(labelText: 'Last Name'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final first = firstController.text.trim();
              final last = lastController.text.trim();
              if (first.isNotEmpty && last.isNotEmpty) {
                await ref
                    .read(userProfileProvider.notifier)
                    .updateName(first, last);
                if (ctx.mounted) Navigator.pop(ctx);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context, WidgetRef ref) {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Import Data'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Paste the backup JSON here. This will OVERWRITE all current data.',
            ),
            const SizedBox(height: 16),
            TextField(
              controller: controller,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: '{ "version": 1, ... }',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              try {
                await ref.read(dataServiceProvider).importData(controller.text);
                ref.invalidate(allHabitsProvider);
                ref.invalidate(habitsForDateProvider);
                ref.invalidate(allMoodsProvider);
                if (ctx.mounted) {
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Data imported successfully!'),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              } catch (e) {
                if (ctx.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid backup data'),
                      backgroundColor: Colors.red,
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                }
              }
            },
            child: const Text('Import'),
          ),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _Section({required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, top: 24, bottom: 8),
          child: Text(
            title.toUpperCase(),
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Card(
          margin: EdgeInsets.zero,
          elevation: 0,
          color: Theme.of(context).colorScheme.surfaceContainerLow,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(children: children),
        ),
      ],
    );
  }
}
