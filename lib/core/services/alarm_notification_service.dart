import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Manages single-fire heads-up threshold push notifications (`Importance.max`,
/// `Priority.high`) and the silent `Importance.low` foreground monitor channel.
class AlarmNotificationService {
  AlarmNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const String alertChannelId = 'silosense_threshold_alerts';
  static const String alertChannelName = 'SiloSense Threshold Alerts';
  static const String alertChannelDescription =
      'Single-fire high-priority temperature and humidity threshold alerts.';

  static const String foregroundChannelId = 'silosense_foreground_monitor';
  static const String foregroundChannelName = 'SiloSense Live Telemetry';
  static const String foregroundChannelDescription =
      'Silent background monitoring status for SiloSense telemetry.';

  static const int defaultNotificationId = 911;
  static const int foregroundNotificationId = 900;

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  bool get _isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Initializes the notification plugin and registers both the heads-up alert
  /// channel (`Importance.max`) and the silent monitor channel (`Importance.low`).
  Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    const settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
    );

    try {
      await _plugin.initialize(settings: settings);

      if (_isAndroid) {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              alertChannelId,
              alertChannelName,
              description: alertChannelDescription,
              importance: Importance.max,
              playSound: true,
              enableVibration: true,
            ),
          );
          await androidPlugin.createNotificationChannel(
            const AndroidNotificationChannel(
              foregroundChannelId,
              foregroundChannelName,
              description: foregroundChannelDescription,
              importance: Importance.low,
              playSound: false,
              enableVibration: false,
            ),
          );
        }
      }
      _initialized = true;
    } catch (error) {
      debugPrint('AlarmNotificationService init warning: $error');
    }
  }

  /// Requests Android 13+ runtime notification permissions cleanly on startup.
  Future<void> requestRuntimePermissions() async {
    if (!_isAndroid) return;
    try {
      await initialize();
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.requestNotificationsPermission();
    } catch (error) {
      debugPrint('AlarmNotificationService permission warning: $error');
    }
  }

  /// Displays a single high-priority heads-up system notification (with default
  /// system notification sound, no looping audio) visible on lock screen & outside app.
  Future<void> showThresholdAlertNotification({
    required String title,
    required String body,
    int notificationId = defaultNotificationId,
  }) async {
    try {
      await initialize();
      const androidDetails = AndroidNotificationDetails(
        alertChannelId,
        alertChannelName,
        channelDescription: alertChannelDescription,
        importance: Importance.max,
        priority: Priority.high,
        visibility: NotificationVisibility.public,
        playSound: true,
        enableVibration: true,
        autoCancel: true,
      );

      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );

      await _plugin.show(
        id: notificationId,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: darwinDetails,
        ),
      );
    } catch (error) {
      debugPrint('AlarmNotificationService show warning: $error');
    }
  }

  /// Cancels any active threshold notification.
  Future<void> cancelThresholdAlertNotification({
    int notificationId = defaultNotificationId,
  }) async {
    try {
      await _plugin.cancel(id: notificationId);
    } catch (error) {
      debugPrint('AlarmNotificationService cancel warning: $error');
    }
  }
}
