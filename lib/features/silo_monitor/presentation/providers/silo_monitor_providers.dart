import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/silo_firebase_config.dart';
import '../../../../core/services/alarm_notification_service.dart';
import '../../../../core/services/alarm_preferences_service.dart';
import '../../../../core/services/background_monitor_service.dart';
import '../../../../core/services/voice_summary_service.dart';
import '../../data/datasources/firebase_silo_remote_datasource.dart';
import '../../data/datasources/simulated_silo_datasource.dart';
import '../../data/models/silo_telemetry_model.dart';
import '../../data/repositories/silo_repository_impl.dart';
import '../../domain/entities/silo_telemetry.dart';
import '../../domain/entities/spoilage_assessment.dart';
import '../../domain/entities/telemetry_point.dart';
import '../../domain/repositories/silo_repository.dart';
import '../../domain/usecases/evaluate_spoilage_risk.dart';

/// Immutable state container for the SiloSense 2-page dashboard and threshold alerts.
class SiloDashboardState {
  const SiloDashboardState({
    required this.silos,
    required this.selectedSiloIndex,
    required this.currentPageIndex,
    required this.isLiveEsp32Connected,
    required this.historyBySilo,
    required this.isSpeaking,
    required this.alarmTargetSiloId,
    required this.alarmConfigsByTarget,
    required this.isAlertSent,
    this.alertBreachSummary,
  });

  final List<SiloTelemetry> silos;
  final int selectedSiloIndex;
  final int currentPageIndex;
  final bool isLiveEsp32Connected;
  final Map<String, List<TelemetryPoint>> historyBySilo;
  final bool isSpeaking;
  final String alarmTargetSiloId;
  final Map<String, SiloAlarmConfig> alarmConfigsByTarget;
  final bool isAlertSent;
  final String? alertBreachSummary;

  SiloAlarmConfig get activeAlarmConfig =>
      alarmConfigsByTarget[alarmTargetSiloId] ?? SiloAlarmConfig.defaults();

  bool get isAlarmArmed => activeAlarmConfig.isArmed;
  double get maxTemperatureLimit => activeAlarmConfig.maxTemperatureLimit;
  double get maxHumidityLimit => activeAlarmConfig.maxHumidityLimit;

  SiloTelemetry get activeSilo =>
      silos[selectedSiloIndex.clamp(0, silos.length - 1)];

  List<TelemetryPoint> get activeHistory =>
      historyBySilo[activeSilo.siloId] ?? const [];

  SiloDashboardState copyWith({
    List<SiloTelemetry>? silos,
    int? selectedSiloIndex,
    int? currentPageIndex,
    bool? isLiveEsp32Connected,
    Map<String, List<TelemetryPoint>>? historyBySilo,
    bool? isSpeaking,
    String? alarmTargetSiloId,
    Map<String, SiloAlarmConfig>? alarmConfigsByTarget,
    bool? isAlertSent,
    String? alertBreachSummary,
    bool clearBreachSummary = false,
  }) {
    return SiloDashboardState(
      silos: silos ?? this.silos,
      selectedSiloIndex: selectedSiloIndex ?? this.selectedSiloIndex,
      currentPageIndex: currentPageIndex ?? this.currentPageIndex,
      isLiveEsp32Connected: isLiveEsp32Connected ?? this.isLiveEsp32Connected,
      historyBySilo: historyBySilo ?? this.historyBySilo,
      isSpeaking: isSpeaking ?? this.isSpeaking,
      alarmTargetSiloId: alarmTargetSiloId ?? this.alarmTargetSiloId,
      alarmConfigsByTarget: alarmConfigsByTarget ?? this.alarmConfigsByTarget,
      isAlertSent: isAlertSent ?? this.isAlertSent,
      alertBreachSummary: clearBreachSummary
          ? null
          : (alertBreachSummary ?? this.alertBreachSummary),
    );
  }
}

final evaluateSpoilageRiskProvider = Provider<EvaluateSpoilageRisk>((ref) {
  return const EvaluateSpoilageRisk();
});

final voiceSummaryServiceProvider = Provider<VoiceSummaryService>((ref) {
  final service = VoiceSummaryService();
  ref.onDispose(service.stop);
  return service;
});

final alarmNotificationServiceProvider =
    Provider<AlarmNotificationService>((ref) {
  return AlarmNotificationService();
});

final backgroundMonitorServiceProvider =
    Provider<BackgroundMonitorService>((ref) {
  return BackgroundMonitorService();
});

final alarmPreferencesServiceProvider =
    Provider<AlarmPreferencesService>((ref) {
  return const AlarmPreferencesService();
});

final firebaseSiloDataSourceProvider =
    Provider<FirebaseSiloRemoteDataSource>((ref) {
  return FirebaseSiloRemoteDataSource();
});

final simulatedSiloDataSourceProvider = Provider<SimulatedSiloDataSource>((ref) {
  return SimulatedSiloDataSource();
});

final siloRepositoryProvider = Provider<SiloRepository>((ref) {
  return SiloRepositoryImpl(
    remoteDataSource: ref.watch(firebaseSiloDataSourceProvider),
    simulatedDataSource: ref.watch(simulatedSiloDataSourceProvider),
  );
});

/// Central Riverpod [Notifier] managing real-time Firebase RTDB streams,
/// the 5-second ESP32 connection watchdog, rolling 20-point trend buffers,
/// single-fire threshold push notifications, and `flutter_tts` voice summaries.
class SiloDashboardNotifier extends Notifier<SiloDashboardState> {
  static const double _tempHysteresisC = 1.0;
  static const double _humidityHysteresisPct = 2.0;

  StreamSubscription<SiloTelemetry>? _primarySub;
  StreamSubscription<List<SiloTelemetry>>? _simulatedSub;
  Timer? _watchdogTimer;
  Timer? _thresholdDebounce;
  final Map<String, bool> _hasNotifiedBySilo = {};
  bool _preferencesApplied = false;

  @override
  SiloDashboardState build() {
    final primary = SiloTelemetryModel.initialPrimary();
    final simulated = SimulatedSiloDataSource.initialSilos();
    final allSilos = [primary, ...simulated];

    final seededHistory = <String, List<TelemetryPoint>>{
      for (final silo in allSilos) silo.siloId: _seedInitialHistory(silo),
    };

    final defaults = AlarmPreferencesSnapshot.defaults();

    ref.onDispose(() {
      _primarySub?.cancel();
      _simulatedSub?.cancel();
      _watchdogTimer?.cancel();
      _thresholdDebounce?.cancel();
    });

    Future.microtask(_bindTelemetryStreams);
    Future.microtask(_loadSavedPreferences);

    return SiloDashboardState(
      silos: allSilos,
      selectedSiloIndex: 0,
      currentPageIndex: 0,
      isLiveEsp32Connected: false,
      historyBySilo: seededHistory,
      isSpeaking: false,
      alarmTargetSiloId: defaults.selectedTargetId,
      alarmConfigsByTarget: defaults.configsByTarget,
      isAlertSent: false,
      alertBreachSummary: null,
    );
  }

  Future<void> _loadSavedPreferences() async {
    if (_preferencesApplied) return;
    final snapshot = await ref.read(alarmPreferencesServiceProvider).loadAll();
    if (_preferencesApplied) return;
    applyLoadedPreferences(snapshot);
  }

  /// Applies saved threshold alert preferences loaded from [SharedPreferences].
  void applyLoadedPreferences(AlarmPreferencesSnapshot snapshot) {
    _preferencesApplied = true;
    _hasNotifiedBySilo
      ..clear()
      ..addAll(snapshot.hasNotifiedBySilo);
    final updatedSilos = state.silos.map((silo) {
      final cfg = snapshot.configsByTarget[silo.siloId];
      if (cfg == null) return silo;
      return silo.copyWith(maxHumidityThreshold: cfg.maxHumidityLimit);
    }).toList(growable: false);

    state = state.copyWith(
      silos: updatedSilos,
      alarmTargetSiloId: snapshot.selectedTargetId,
      alarmConfigsByTarget: Map<String, SiloAlarmConfig>.from(
        snapshot.configsByTarget,
      ),
    );
    ref.read(backgroundMonitorServiceProvider).syncThresholds();
    _evaluateAlarmState();
  }

  void _bindTelemetryStreams() {
    final repository = ref.read(siloRepositoryProvider);

    _primarySub?.cancel();
    _primarySub = repository.watchPrimarySilo().listen(
      (livePrimary) {
        _resetWatchdogTimer();
        final updatedSilos = [...state.silos];
        updatedSilos[0] = livePrimary;

        final updatedHistory = Map<String, List<TelemetryPoint>>.from(
          state.historyBySilo,
        );
        updatedHistory[livePrimary.siloId] = _appendPoint(
          updatedHistory[livePrimary.siloId] ?? const [],
          livePrimary,
        );

        state = state.copyWith(
          silos: updatedSilos,
          isLiveEsp32Connected: true,
          historyBySilo: updatedHistory,
        );
        _evaluateAlarmState();
      },
      onError: (_) {
        state = state.copyWith(isLiveEsp32Connected: false);
      },
    );

    _simulatedSub?.cancel();
    _simulatedSub = repository.watchSimulatedSilos().listen((simList) {
      if (simList.length < 2 || state.silos.length < 3) return;
      final updatedSilos = [state.silos[0], simList[0], simList[1]];
      final updatedHistory = Map<String, List<TelemetryPoint>>.from(
        state.historyBySilo,
      );
      for (final sim in simList) {
        updatedHistory[sim.siloId] = _appendPoint(
          updatedHistory[sim.siloId] ?? const [],
          sim,
        );
      }
      state = state.copyWith(
        silos: updatedSilos,
        historyBySilo: updatedHistory,
      );
      _evaluateAlarmState();
    });
  }

  void _resetWatchdogTimer() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer(SiloFirebaseConfig.liveConnectionTimeout, () {
      state = state.copyWith(isLiveEsp32Connected: false);
    });
  }

  List<TelemetryPoint> _seedInitialHistory(SiloTelemetry baseline) {
    final now = DateTime.now();
    const offsetsTemp = [
      -0.6, -0.5, -0.5, -0.4, -0.3, -0.3, -0.2, -0.1, -0.1, 0.0,
      0.1, 0.1, 0.0, -0.1, 0.0, 0.1, 0.2, 0.1, 0.0, 0.0,
    ];
    const offsetsHum = [
      1.4, 1.2, 1.0, 0.8, 0.9, 0.6, 0.4, 0.3, 0.5, 0.2,
      0.0, -0.2, -0.3, -0.1, 0.1, 0.2, 0.0, -0.2, -0.1, 0.0,
    ];

    return List<TelemetryPoint>.generate(20, (index) {
      return TelemetryPoint(
        timestamp: now.subtract(Duration(seconds: (19 - index) * 2)),
        temperature: baseline.temperature + offsetsTemp[index],
        humidity: baseline.humidity + offsetsHum[index],
        distanceCm: baseline.distanceCm,
      );
    });
  }

  List<TelemetryPoint> _appendPoint(
    List<TelemetryPoint> existing,
    SiloTelemetry silo,
  ) {
    final nextPoint = TelemetryPoint(
      timestamp: silo.lastUpdatedAt ?? DateTime.now(),
      temperature: silo.temperature,
      humidity: silo.humidity,
      distanceCm: silo.distanceCm,
    );
    final merged = [...existing, nextPoint];
    if (merged.length > 20) {
      return merged.sublist(merged.length - 20);
    }
    return merged;
  }

  void selectSilo(int index) {
    if (index < 0 || index >= state.silos.length) return;
    state = state.copyWith(selectedSiloIndex: index);
    _evaluateAlarmState();
  }

  void setPageIndex(int index) {
    state = state.copyWith(currentPageIndex: index.clamp(0, 1));
  }

  void _resetNotifiedFlags() {
    for (final id in AlarmPreferencesService.siloIds) {
      _hasNotifiedBySilo[id] = false;
    }
    unawaited(ref.read(alarmPreferencesServiceProvider).resetAllHasNotified());
  }

  /// Selects which silo tank (`'silo_01'`, `'silo_02'`, `'silo_03'`, or `'all'`)
  /// the Threshold Alerts card monitors and edits.
  void selectAlarmTargetSilo(String targetId) {
    if (!AlarmPreferencesService.targetIds.contains(targetId)) return;
    _preferencesApplied = true;
    _resetNotifiedFlags();

    state = state.copyWith(
      alarmTargetSiloId: targetId,
      isAlertSent: false,
      clearBreachSummary: true,
    );
    unawaited(
      ref.read(alarmPreferencesServiceProvider).saveSelectedTargetId(targetId),
    );
    final bgService = ref.read(backgroundMonitorServiceProvider);
    unawaited(bgService.setMonitoringEnabled(state.isAlarmArmed));
    bgService.syncThresholds();
    _evaluateAlarmState();
  }

  /// Toggles Threshold Alerts ON or OFF for the selected target silo
  /// and persists the state immediately.
  void toggleAlarmArmed(bool enabled) {
    _preferencesApplied = true;
    _resetNotifiedFlags();

    final targetId = state.alarmTargetSiloId;
    final updatedConfig = state.activeAlarmConfig.copyWith(isArmed: enabled);
    final updatedConfigs = Map<String, SiloAlarmConfig>.from(
      state.alarmConfigsByTarget,
    )..[targetId] = updatedConfig;

    state = state.copyWith(
      alarmConfigsByTarget: updatedConfigs,
      isAlertSent: false,
      clearBreachSummary: true,
    );

    unawaited(
      ref
          .read(alarmPreferencesServiceProvider)
          .saveConfig(targetId, updatedConfig),
    );
    final bgService = ref.read(backgroundMonitorServiceProvider);
    unawaited(bgService.setMonitoringEnabled(enabled));
    bgService.syncThresholds();
    _evaluateAlarmState();
  }

  /// Updates the Max Temperature Limit (`°C`) for the selected target silo
  /// and persists it immediately.
  void updateMaxTemperatureLimit(double value) {
    _preferencesApplied = true;
    _resetNotifiedFlags();
    final rounded = AlarmPreferencesService.clampTemp(value);
    final targetId = state.alarmTargetSiloId;
    final updatedConfig = state.activeAlarmConfig.copyWith(
      maxTemperatureLimit: rounded,
    );
    final updatedConfigs = Map<String, SiloAlarmConfig>.from(
      state.alarmConfigsByTarget,
    )..[targetId] = updatedConfig;

    state = state.copyWith(alarmConfigsByTarget: updatedConfigs);
    unawaited(
      ref
          .read(alarmPreferencesServiceProvider)
          .saveConfig(targetId, updatedConfig),
    );
    ref.read(backgroundMonitorServiceProvider).syncThresholds();
    _evaluateAlarmState();
  }

  /// Updates the Max Humidity Limit (`%`) for the selected target silo,
  /// persists it immediately, syncs `/silo_01/max_humidity_threshold` when
  /// applicable, and re-evaluates threshold alerts.
  void updateMaxHumidityLimit(double value, {bool immediateSync = false}) {
    _preferencesApplied = true;
    _resetNotifiedFlags();
    final rounded = AlarmPreferencesService.clampHumidity(value);
    final targetId = state.alarmTargetSiloId;
    final updatedConfig = state.activeAlarmConfig.copyWith(
      maxHumidityLimit: rounded,
    );
    final updatedConfigs = Map<String, SiloAlarmConfig>.from(
      state.alarmConfigsByTarget,
    )..[targetId] = updatedConfig;

    final updatedSilos = state.silos.map((silo) {
      if (targetId == 'all' || silo.siloId == targetId) {
        return silo.copyWith(maxHumidityThreshold: rounded);
      }
      return silo;
    }).toList(growable: false);

    state = state.copyWith(
      silos: updatedSilos,
      alarmConfigsByTarget: updatedConfigs,
    );

    unawaited(
      ref
          .read(alarmPreferencesServiceProvider)
          .saveConfig(targetId, updatedConfig),
    );
    ref.read(backgroundMonitorServiceProvider).syncThresholds();

    if (targetId == 'silo_01' || targetId == 'all') {
      _thresholdDebounce?.cancel();
      if (immediateSync) {
        ref.read(siloRepositoryProvider).updateMaxHumidityThreshold(rounded);
      } else {
        _thresholdDebounce = Timer(const Duration(milliseconds: 120), () {
          ref.read(siloRepositoryProvider).updateMaxHumidityThreshold(rounded);
        });
      }
    }
    _evaluateAlarmState();
  }

  void _evaluateAlarmState() {
    final notificationService = ref.read(alarmNotificationServiceProvider);
    final prefsService = ref.read(alarmPreferencesServiceProvider);
    final targetId = state.alarmTargetSiloId;
    final config = state.activeAlarmConfig;

    if (!config.isArmed) {
      _resetNotifiedFlags();
      state = state.copyWith(
        isAlertSent: false,
        clearBreachSummary: true,
      );
      return;
    }

    final candidates = targetId == 'all'
        ? state.silos
        : state.silos.where((s) => s.siloId == targetId).toList();

    String? latestBreachBody;
    for (final candidate in candidates) {
      final hasNotified = _hasNotifiedBySilo[candidate.siloId] ?? false;
      final tempOver = candidate.temperature > config.maxTemperatureLimit;
      final humOver = candidate.humidity > config.maxHumidityLimit;

      if (tempOver || humOver) {
        final siloName =
            AlarmPreferencesService.targetDisplayName(candidate.siloId);
        final String body;
        if (tempOver && humOver) {
          body =
              'Temp reached ${candidate.temperature.toStringAsFixed(1)}°C '
              '(Limit: ${config.maxTemperatureLimit.toStringAsFixed(1)}°C) & '
              'Humidity reached ${candidate.humidity.toStringAsFixed(1)}% '
              '(Limit: ${config.maxHumidityLimit.toStringAsFixed(1)}%)';
        } else if (tempOver) {
          body =
              'Temperature reached ${candidate.temperature.toStringAsFixed(1)}°C '
              '(Limit: ${config.maxTemperatureLimit.toStringAsFixed(1)}°C)';
        } else {
          body =
              'Humidity reached ${candidate.humidity.toStringAsFixed(1)}% '
              '(Limit: ${config.maxHumidityLimit.toStringAsFixed(1)}%)';
        }
        latestBreachBody ??= body;

        if (!hasNotified) {
          _hasNotifiedBySilo[candidate.siloId] = true;
          unawaited(prefsService.setHasNotified(candidate.siloId, true));
          unawaited(
            notificationService.showThresholdAlertNotification(
              title: '$siloName Threshold Alert',
              body: body,
            ),
          );
        }
      } else if (hasNotified) {
        final safeTemp = candidate.temperature <=
            (config.maxTemperatureLimit - _tempHysteresisC);
        final safeHum = candidate.humidity <=
            (config.maxHumidityLimit - _humidityHysteresisPct);
        if (safeTemp && safeHum) {
          _hasNotifiedBySilo[candidate.siloId] = false;
          unawaited(prefsService.setHasNotified(candidate.siloId, false));
        }
      }
    }

    final anyAlertSent = candidates.any(
      (candidate) => _hasNotifiedBySilo[candidate.siloId] ?? false,
    );

    state = state.copyWith(
      isAlertSent: anyAlertSent,
      alertBreachSummary: anyAlertSent ? (latestBreachBody ?? state.alertBreachSummary) : null,
      clearBreachSummary: !anyAlertSent,
    );
  }

  /// Speaks or stops the `flutter_tts` English voice report for the active silo.
  Future<void> toggleVoiceSummary() async {
    final voiceService = ref.read(voiceSummaryServiceProvider);
    if (state.isSpeaking) {
      await voiceService.stop();
      state = state.copyWith(isSpeaking: false);
      return;
    }

    final silo = state.activeSilo;
    final risk = ref.read(evaluateSpoilageRiskProvider)(silo);
    final stockRounded = silo.stockPercentage.round();
    final weightRounded = silo.estimatedWeightKg.round();

    final summaryText =
        'SiloSense status report for ${silo.siloNumberLabel}, ${silo.itemName}. '
        'Current grain stock is $stockRounded percent, estimated at $weightRounded kilograms. '
        'Temperature is ${silo.temperature.toStringAsFixed(1)} degrees Celsius, '
        'and relative humidity is ${silo.humidity.toStringAsFixed(1)} percent. '
        'Spoilage and mold assessment: ${risk.voiceStatusLabel}';

    state = state.copyWith(isSpeaking: true);
    await voiceService.speakSummary(
      summaryText,
      onComplete: () {
        state = state.copyWith(isSpeaking: false);
      },
    );
  }
}

final siloDashboardProvider =
    NotifierProvider<SiloDashboardNotifier, SiloDashboardState>(
  SiloDashboardNotifier.new,
);

/// Derived provider exposing the active silo's [SpoilageAssessment].
final activeSpoilageAssessmentProvider = Provider<SpoilageAssessment>((ref) {
  final activeSilo = ref.watch(
    siloDashboardProvider.select((state) => state.activeSilo),
  );
  return ref.watch(evaluateSpoilageRiskProvider)(activeSilo);
});
