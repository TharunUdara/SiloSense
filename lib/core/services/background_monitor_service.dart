import 'dart:async';
import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

import '../../features/silo_monitor/data/datasources/firebase_silo_remote_datasource.dart';
import '../../features/silo_monitor/data/datasources/simulated_silo_datasource.dart';
import '../../features/silo_monitor/domain/entities/silo_telemetry.dart';
import 'alarm_notification_service.dart';
import 'alarm_preferences_service.dart';

/// Background isolate entry point for continuous Firebase RTDB & silo
/// threshold monitoring when the app is minimized or in the background.
///
/// Uses ONLY cross-platform [ServiceInstance] APIs (never `FlutterBackgroundServiceAndroid`).
@pragma('vm:entry-point')
Future<void> siloBackgroundOnStart(ServiceInstance service) async {
  DartPluginRegistrant.ensureInitialized();

  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp();
    }
  } catch (error) {
    debugPrint('Background Firebase init notice: $error');
  }

  final notificationService = AlarmNotificationService();
  await notificationService.initialize();

  final dataSource = FirebaseSiloRemoteDataSource();
  final simulatedDataSource = SimulatedSiloDataSource();
  const prefsService = AlarmPreferencesService();

  const double tempHysteresisC = 1.0;
  const double humidityHysteresisPct = 2.0;

  final latestBySilo = <String, SiloTelemetry>{};
  bool isEvaluating = false;

  Future<void> evaluateBackgroundTelemetry() async {
    if (isEvaluating) return;
    isEvaluating = true;
    try {
      // Reload SharedPreferences so foreground/background share has_notified_<siloId>.
      final snapshot = await prefsService.loadAll(reload: true);
      final targetId = snapshot.selectedTargetId;
      final config =
          snapshot.configsByTarget[targetId] ?? SiloAlarmConfig.defaults();

      if (!config.isArmed) return;

      final candidates = <SiloTelemetry>[
        if (targetId == 'all')
          ...latestBySilo.values
        else if (latestBySilo[targetId] != null)
          latestBySilo[targetId]!,
      ];

      for (final silo in candidates) {
        final hasNotified = snapshot.hasNotifiedBySilo[silo.siloId] ?? false;
        final tempOver = silo.temperature > config.maxTemperatureLimit;
        final humOver = silo.humidity > config.maxHumidityLimit;

        if (tempOver || humOver) {
          if (!hasNotified) {
            await prefsService.setHasNotified(silo.siloId, true);
            final siloName =
                AlarmPreferencesService.targetDisplayName(silo.siloId);
            final String body;
            if (tempOver && humOver) {
              body =
                  'Temp reached ${silo.temperature.toStringAsFixed(1)}°C '
                  '(Limit: ${config.maxTemperatureLimit.toStringAsFixed(1)}°C) & '
                  'Humidity reached ${silo.humidity.toStringAsFixed(1)}% '
                  '(Limit: ${config.maxHumidityLimit.toStringAsFixed(1)}%)';
            } else if (tempOver) {
              body =
                  'Temperature reached ${silo.temperature.toStringAsFixed(1)}°C '
                  '(Limit: ${config.maxTemperatureLimit.toStringAsFixed(1)}°C)';
            } else {
              body =
                  'Humidity reached ${silo.humidity.toStringAsFixed(1)}% '
                  '(Limit: ${config.maxHumidityLimit.toStringAsFixed(1)}%)';
            }

            await notificationService.showThresholdAlertNotification(
              title: '$siloName Threshold Alert',
              body: body,
            );
          }
        } else if (hasNotified) {
          final safeTemp =
              silo.temperature <= (config.maxTemperatureLimit - tempHysteresisC);
          final safeHum =
              silo.humidity <= (config.maxHumidityLimit - humidityHysteresisPct);
          if (safeTemp && safeHum) {
            await prefsService.setHasNotified(silo.siloId, false);
          }
        }
      }
    } finally {
      isEvaluating = false;
    }
  }

  final primarySub = dataSource.watchPrimarySilo().listen((telemetry) {
    latestBySilo[telemetry.siloId] = telemetry;
    unawaited(evaluateBackgroundTelemetry());
  });

  final simulatedSub = simulatedDataSource.watchSimulatedSilos().listen((list) {
    for (final silo in list) {
      latestBySilo[silo.siloId] = silo;
    }
    unawaited(evaluateBackgroundTelemetry());
  });

  service.on('updateThresholds').listen((_) {
    unawaited(evaluateBackgroundTelemetry());
  });

  service.on('stopService').listen((_) async {
    await primarySub.cancel();
    await simulatedSub.cancel();
    await service.stopSelf();
  });
}

@pragma('vm:entry-point')
Future<bool> siloBackgroundOnIosBackground(ServiceInstance service) async {
  return true;
}

/// Coordinates the lightweight foreground monitoring service from the UI isolate.
class BackgroundMonitorService {
  BackgroundMonitorService();

  bool _configured = false;

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  Future<void> initialize({required bool startImmediately}) async {
    if (!_isMobilePlatform || _configured) return;

    try {
      final service = FlutterBackgroundService();
      await service.configure(
        androidConfiguration: AndroidConfiguration(
          onStart: siloBackgroundOnStart,
          autoStart: startImmediately,
          autoStartOnBoot: false,
          isForegroundMode: true,
          notificationChannelId: AlarmNotificationService.foregroundChannelId,
          initialNotificationTitle: 'SiloSense Live Telemetry Active',
          initialNotificationContent:
              'Monitoring silo temperature & humidity thresholds',
          foregroundServiceNotificationId:
              AlarmNotificationService.foregroundNotificationId,
          foregroundServiceTypes: [AndroidForegroundType.dataSync],
        ),
        iosConfiguration: IosConfiguration(
          autoStart: startImmediately,
          onForeground: siloBackgroundOnStart,
          onBackground: siloBackgroundOnIosBackground,
        ),
      );
      _configured = true;
    } catch (error) {
      debugPrint('BackgroundMonitorService configure warning: $error');
    }
  }

  Future<void> setMonitoringEnabled(bool enabled) async {
    if (!_isMobilePlatform) return;
    try {
      final service = FlutterBackgroundService();
      if (!_configured) {
        await initialize(startImmediately: enabled);
      }
      final running = await service.isRunning();
      if (enabled && !running) {
        await service.startService();
      } else if (!enabled && running) {
        service.invoke('stopService');
      }
    } catch (error) {
      debugPrint('BackgroundMonitorService toggle warning: $error');
    }
  }

  void syncThresholds() {
    if (!_isMobilePlatform || !_configured) return;
    try {
      FlutterBackgroundService().invoke('updateThresholds');
    } catch (error) {
      debugPrint('BackgroundMonitorService sync warning: $error');
    }
  }
}
