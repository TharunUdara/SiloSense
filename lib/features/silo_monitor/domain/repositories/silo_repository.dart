import '../entities/silo_telemetry.dart';

/// Abstract repository contract for streaming silo telemetry and updating thresholds.
abstract class SiloRepository {
  /// Streams real-time telemetry updates for Silo #01 (`/silo_01`) from Firebase RTDB.
  Stream<SiloTelemetry> watchPrimarySilo();

  /// Streams realistic simulated telemetry for Silo #02 (White Rice) and Silo #03 (Ceylon Tea).
  Stream<List<SiloTelemetry>> watchSimulatedSilos();

  /// Updates `/silo_01/max_humidity_threshold` in Firebase Realtime Database.
  Future<void> updateMaxHumidityThreshold(double threshold);
}
