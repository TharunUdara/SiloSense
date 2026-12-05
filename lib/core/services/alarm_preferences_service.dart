import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Immutable threshold & armed configuration for a single alarm target
/// (`'silo_01'`, `'silo_02'`, `'silo_03'`, or `'all'`).
class SiloAlarmConfig {
  const SiloAlarmConfig({
    required this.isArmed,
    required this.maxTemperatureLimit,
    required this.maxHumidityLimit,
  });

  factory SiloAlarmConfig.defaults() {
    return const SiloAlarmConfig(
      isArmed: true,
      maxTemperatureLimit: AlarmPreferencesService.defaultTempLimit,
      maxHumidityLimit: AlarmPreferencesService.defaultHumidityLimit,
    );
  }

  final bool isArmed;
  final double maxTemperatureLimit;
  final double maxHumidityLimit;

  SiloAlarmConfig copyWith({
    bool? isArmed,
    double? maxTemperatureLimit,
    double? maxHumidityLimit,
  }) {
    return SiloAlarmConfig(
      isArmed: isArmed ?? this.isArmed,
      maxTemperatureLimit: maxTemperatureLimit ?? this.maxTemperatureLimit,
      maxHumidityLimit: maxHumidityLimit ?? this.maxHumidityLimit,
    );
  }

  Map<String, dynamic> toMap() => {
        'isArmed': isArmed,
        'maxTemperatureLimit': maxTemperatureLimit,
        'maxHumidityLimit': maxHumidityLimit,
      };

  factory SiloAlarmConfig.fromMap(Map<dynamic, dynamic> map) {
    final rawTemp =
        (map['maxTemperatureLimit'] as num?)?.toDouble() ??
            AlarmPreferencesService.defaultTempLimit;
    final rawHumidity =
        (map['maxHumidityLimit'] as num?)?.toDouble() ??
            AlarmPreferencesService.defaultHumidityLimit;
    return SiloAlarmConfig(
      isArmed: (map['isArmed'] as bool?) ?? true,
      maxTemperatureLimit: AlarmPreferencesService.clampTemp(rawTemp),
      maxHumidityLimit: AlarmPreferencesService.clampHumidity(rawHumidity),
    );
  }
}

/// Snapshot of all persisted alert settings loaded from [SharedPreferences].
class AlarmPreferencesSnapshot {
  const AlarmPreferencesSnapshot({
    required this.selectedTargetId,
    required this.configsByTarget,
    required this.hasNotifiedBySilo,
  });

  factory AlarmPreferencesSnapshot.defaults() {
    return AlarmPreferencesSnapshot(
      selectedTargetId: AlarmPreferencesService.defaultTargetId,
      configsByTarget: {
        for (final id in AlarmPreferencesService.targetIds)
          id: SiloAlarmConfig.defaults(),
      },
      hasNotifiedBySilo: {
        for (final id in AlarmPreferencesService.siloIds) id: false,
      },
    );
  }

  final String selectedTargetId;
  final Map<String, SiloAlarmConfig> configsByTarget;
  final Map<String, bool> hasNotifiedBySilo;
}

/// Persists Threshold Alerts settings (enabled state, selected target silo,
/// per-silo temperature/humidity limits, and `has_notified_<siloId>` flags)
/// via [SharedPreferences].
class AlarmPreferencesService {
  const AlarmPreferencesService();

  static const double minTempLimit = 15.0;
  static const double maxTempLimit = 60.0;
  static const double defaultTempLimit = 35.0;

  static const double minHumidityLimit = 30.0;
  static const double maxHumidityLimit = 99.0;
  static const double defaultHumidityLimit = 75.0;

  static const String defaultTargetId = 'silo_01';
  static const List<String> siloIds = [
    'silo_01',
    'silo_02',
    'silo_03',
  ];
  static const List<String> targetIds = [
    'silo_01',
    'silo_02',
    'silo_03',
    'all',
  ];

  static const String _selectedTargetKey = 'alarm_selected_target_silo_id';

  static String _armedKey(String targetId) => 'alarm_armed_$targetId';
  static String _tempKey(String targetId) => 'alarm_max_temp_$targetId';
  static String _humidityKey(String targetId) => 'alarm_max_humidity_$targetId';
  static String hasNotifiedKey(String siloId) => 'has_notified_$siloId';

  static double clampTemp(double value) {
    final clamped = value.clamp(minTempLimit, maxTempLimit);
    return (clamped * 2.0).roundToDouble() / 2.0;
  }

  static double clampHumidity(double value) {
    return value.clamp(minHumidityLimit, maxHumidityLimit).roundToDouble();
  }

  static String targetDisplayName(String targetId) {
    switch (targetId) {
      case 'silo_01':
        return 'Silo 01';
      case 'silo_02':
        return 'Silo 02';
      case 'silo_03':
        return 'Silo 03';
      case 'all':
        return 'All Silos';
      default:
        return 'Silo 01';
    }
  }

  /// Loads all saved alert preferences. Set [reload] to `true` before checking
  /// across isolates so changes from either isolate are immediately visible.
  Future<AlarmPreferencesSnapshot> loadAll({bool reload = false}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (reload) {
        await prefs.reload();
      }

      final rawTarget = prefs.getString(_selectedTargetKey);
      final selectedTarget =
          (rawTarget != null && targetIds.contains(rawTarget))
              ? rawTarget
              : defaultTargetId;

      final configs = <String, SiloAlarmConfig>{};
      for (final id in targetIds) {
        final isArmed = prefs.getBool(_armedKey(id)) ?? true;
        final temp = clampTemp(prefs.getDouble(_tempKey(id)) ?? defaultTempLimit);
        final humidity = clampHumidity(
          prefs.getDouble(_humidityKey(id)) ?? defaultHumidityLimit,
        );
        configs[id] = SiloAlarmConfig(
          isArmed: isArmed,
          maxTemperatureLimit: temp,
          maxHumidityLimit: humidity,
        );
      }

      final hasNotifiedBySilo = <String, bool>{
        for (final id in siloIds)
          id: prefs.getBool(hasNotifiedKey(id)) ?? false,
      };

      return AlarmPreferencesSnapshot(
        selectedTargetId: selectedTarget,
        configsByTarget: configs,
        hasNotifiedBySilo: hasNotifiedBySilo,
      );
    } catch (error) {
      debugPrint('AlarmPreferencesService load warning: $error');
      return AlarmPreferencesSnapshot.defaults();
    }
  }

  Future<void> saveSelectedTargetId(String targetId) async {
    if (!targetIds.contains(targetId)) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_selectedTargetKey, targetId);
    } catch (error) {
      debugPrint('AlarmPreferencesService save target warning: $error');
    }
  }

  Future<void> saveConfig(String targetId, SiloAlarmConfig config) async {
    if (!targetIds.contains(targetId)) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait([
        prefs.setBool(_armedKey(targetId), config.isArmed),
        prefs.setDouble(
          _tempKey(targetId),
          clampTemp(config.maxTemperatureLimit),
        ),
        prefs.setDouble(
          _humidityKey(targetId),
          clampHumidity(config.maxHumidityLimit),
        ),
      ]);
    } catch (error) {
      debugPrint('AlarmPreferencesService save config warning: $error');
    }
  }

  Future<void> setHasNotified(String siloId, bool value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(hasNotifiedKey(siloId), value);
    } catch (error) {
      debugPrint('AlarmPreferencesService setHasNotified warning: $error');
    }
  }

  Future<void> resetAllHasNotified() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await Future.wait(
        siloIds.map((id) => prefs.setBool(hasNotifiedKey(id), false)),
      );
    } catch (error) {
      debugPrint('AlarmPreferencesService resetAllHasNotified warning: $error');
    }
  }
}
