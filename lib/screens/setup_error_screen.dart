import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shown instead of crashing when Firebase is not set up yet
/// (for example `flutterfire configure` was not run).
class SetupErrorApp extends StatelessWidget {
  final String message;
  const SetupErrorApp({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.cloud_off_rounded,
                  size: 56,
                  color: AppColors.accent,
                ),
                const SizedBox(height: 20),
                Text(
                  'Firebase is not connected yet',
                  style: AppTheme.heading(26),
                ),
                const SizedBox(height: 12),
                const Text(
                  'Run these commands in the project folder, then start the app again:\n\n'
                  '  dart pub global activate flutterfire_cli\n'
                  '  flutterfire configure\n\n'
                  'Full steps are in README.md.',
                  style: TextStyle(height: 1.5),
                ),
                const SizedBox(height: 16),
                Text(
                  message,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
