import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/silo_monitor/presentation/providers/silo_monitor_providers.dart';
import 'features/silo_monitor/presentation/screens/silo_dashboard_shell.dart';
import 'features/splash/presentation/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  try {
    await Firebase.initializeApp();
  } catch (error) {
    debugPrint(
      'SiloSense Firebase native init notice (using RTDB REST fallback if unconfigured): $error',
    );
  }

  final container = ProviderContainer();

  // Initialize threshold notifications & request runtime permission cleanly.
  final notificationService = container.read(alarmNotificationServiceProvider);
  await notificationService.initialize();
  await notificationService.requestRuntimePermissions();

  // Load saved threshold alert preferences immediately on startup.
  final alarmPrefsService = container.read(alarmPreferencesServiceProvider);
  final savedAlarmPrefs = await alarmPrefsService.loadAll();
  container
      .read(siloDashboardProvider.notifier)
      .applyLoadedPreferences(savedAlarmPrefs);

  // Configure and start the lightweight silent background monitor when alerts are ON.
  final initialArmed = container.read(siloDashboardProvider).isAlarmArmed;
  final backgroundService = container.read(backgroundMonitorServiceProvider);
  await backgroundService.initialize(startImmediately: initialArmed);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const SiloSenseApp(),
    ),
  );
}

/// Root application widget for SiloSense - IoT Smart Grain Silo Monitor.
class SiloSenseApp extends StatelessWidget {
  const SiloSenseApp({
    super.key,
    this.enable3dModelViewer = true,
    this.showSplash = true,
  });

  final bool enable3dModelViewer;
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SiloSense',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: AppTheme.darkTheme,
      theme: AppTheme.darkTheme,
      home: showSplash
          ? SplashScreen(enable3dModelViewer: enable3dModelViewer)
          : SiloDashboardShell(enable3dModelViewer: enable3dModelViewer),
    );
  }
}
