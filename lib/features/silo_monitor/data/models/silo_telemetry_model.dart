import '../../../../core/config/silo_firebase_config.dart';
import '../../domain/entities/silo_telemetry.dart';

/// Data transfer model mapping Firebase Realtime Database `/silo_01` payloads
/// to the domain [SiloTelemetry] entity.
class SiloTelemetryModel extends SiloTelemetry {
  const SiloTelemetryModel({
    required super.siloId,
    required super.siloNumberLabel,
    required super.firebasePath,
    required super.itemName,
    required super.temperature,
    required super.humidity,
    required super.distanceCm,
    required super.maxHumidityThreshold,
    required super.isSimulated,
    super.maxCapacityKg,
    super.temperatureDelta,
    super.humidityDelta,
    super.lastUpdatedAt,
  });

  /// Parses raw dynamic Map data from Firebase RTDB `/silo_01`.
  factory SiloTelemetryModel.fromFirebaseMap(
    Map<dynamic, dynamic> map, {
    SiloTelemetry? previous,
    DateTime? timestamp,
  }) {
    final temp = _parseDouble(map['temperature'], fallback: 26.4);
    final humidity = _parseDouble(map['humidity'], fallback: 62.5);
    final rawDistance = _parseDouble(
      map['distance_cm'],
      fallback: previous?.distanceCm ?? 10.0,
    );
    final distance =
        rawDistance > 0 ? rawDistance : (previous?.distanceCm ?? 10.0);
    final threshold = _parseDouble(
      map['max_humidity_threshold'],
      fallback: previous?.maxHumidityThreshold ?? 75.0,
    ).clamp(40.0, 95.0);

    final rawName = map['item_name']?.toString().trim();
    final itemName = (rawName != null && rawName.isNotEmpty)
        ? rawName
        : (previous?.itemName ?? 'Wheat Flour');

    final tempDelta = previous != null ? temp - previous.temperature : 0.0;
    final humDelta = previous != null ? humidity - previous.humidity : 0.0;

    return SiloTelemetryModel(
      siloId: 'silo_01',
      siloNumberLabel: 'Silo #01',
      firebasePath: SiloFirebaseConfig.primarySiloPath,
      itemName: itemName,
      temperature: temp,
      humidity: humidity,
      distanceCm: distance,
      maxHumidityThreshold: threshold,
      isSimulated: false,
      temperatureDelta: tempDelta,
      humidityDelta: humDelta,
      lastUpdatedAt: timestamp ?? DateTime.now(),
    );
  }

  /// Default initial placeholder (`10.0 cm` -> `68%` stock) before the first
  /// live Firebase snapshot arrives.
  factory SiloTelemetryModel.initialPrimary() {
    return const SiloTelemetryModel(
      siloId: 'silo_01',
      siloNumberLabel: 'Silo #01',
      firebasePath: SiloFirebaseConfig.primarySiloPath,
      itemName: 'Wheat Flour',
      temperature: 26.4,
      humidity: 62.5,
      distanceCm: 10.0,
      maxHumidityThreshold: 75.0,
      isSimulated: false,
    );
  }

  static double _parseDouble(Object? raw, {required double fallback}) {
    if (raw is num) return raw.toDouble();
    if (raw is String) return double.tryParse(raw) ?? fallback;
    return fallback;
  }
}
