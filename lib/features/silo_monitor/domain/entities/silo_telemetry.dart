import '../../../../core/config/silo_firebase_config.dart';
import '../../../../core/constants/silo_constants.dart';

/// Core domain entity representing live or simulated telemetry for a grain silo.
class SiloTelemetry {
  const SiloTelemetry({
    required this.siloId,
    required this.siloNumberLabel,
    required this.firebasePath,
    required this.itemName,
    required this.temperature,
    required this.humidity,
    required this.distanceCm,
    required this.maxHumidityThreshold,
    required this.isSimulated,
    this.maxCapacityKg = SiloFirebaseConfig.maxSiloCapacityKg,
    this.temperatureDelta = 0.0,
    this.humidityDelta = 0.0,
    this.lastUpdatedAt,
  });

  /// Effective ultrasonic minimum distance (`2.0 cm` = 100% Full).
  static const double minDistanceCm = kMinValidDistanceCm;

  /// Effective ultrasonic maximum distance (`100.0 cm` = 0% Empty).
  static const double maxDistanceCm = kMaxValidDistanceCm;

  final String siloId;
  final String siloNumberLabel;
  final String firebasePath;
  final String itemName;
  final double temperature;
  final double humidity;
  final double distanceCm;
  final double maxHumidityThreshold;
  final bool isSimulated;
  final double maxCapacityKg;
  final double temperatureDelta;
  final double humidityDelta;
  final DateTime? lastUpdatedAt;

  /// Stock percentage mapped across the `2.0 cm` (Full) to `100.0 cm` (Empty)
  /// ultrasonic sensor operating range, ignoring out-of-range readings.
  double get stockPercentage => calculateSiloFillPercentage(distanceCm);

  /// Estimated grain mass in kilograms scaled proportionally from `stockPercentage`.
  double get estimatedWeightKg => (stockPercentage / 100.0) * maxCapacityKg;

  /// Indicates critical low stock (`< 20%`), switching grain fill to Crimson Red.
  bool get isCriticalLowStock => stockPercentage < 20.0;

  SiloTelemetry copyWith({
    String? siloId,
    String? siloNumberLabel,
    String? firebasePath,
    String? itemName,
    double? temperature,
    double? humidity,
    double? distanceCm,
    double? maxHumidityThreshold,
    bool? isSimulated,
    double? maxCapacityKg,
    double? temperatureDelta,
    double? humidityDelta,
    DateTime? lastUpdatedAt,
  }) {
    return SiloTelemetry(
      siloId: siloId ?? this.siloId,
      siloNumberLabel: siloNumberLabel ?? this.siloNumberLabel,
      firebasePath: firebasePath ?? this.firebasePath,
      itemName: itemName ?? this.itemName,
      temperature: temperature ?? this.temperature,
      humidity: humidity ?? this.humidity,
      distanceCm: distanceCm ?? this.distanceCm,
      maxHumidityThreshold: maxHumidityThreshold ?? this.maxHumidityThreshold,
      isSimulated: isSimulated ?? this.isSimulated,
      maxCapacityKg: maxCapacityKg ?? this.maxCapacityKg,
      temperatureDelta: temperatureDelta ?? this.temperatureDelta,
      humidityDelta: humidityDelta ?? this.humidityDelta,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
    );
  }
}
