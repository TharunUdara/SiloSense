import '../../domain/entities/silo_telemetry.dart';
import '../../domain/repositories/silo_repository.dart';
import '../datasources/firebase_silo_remote_datasource.dart';
import '../datasources/simulated_silo_datasource.dart';

/// Concrete implementation of [SiloRepository] combining Firebase RTDB `/silo_01`
/// live streaming with realistic simulated telemetry for Silo #02 and Silo #03.
class SiloRepositoryImpl implements SiloRepository {
  const SiloRepositoryImpl({
    required this.remoteDataSource,
    required this.simulatedDataSource,
  });

  final FirebaseSiloRemoteDataSource remoteDataSource;
  final SimulatedSiloDataSource simulatedDataSource;

  @override
  Stream<SiloTelemetry> watchPrimarySilo() {
    return remoteDataSource.watchPrimarySilo();
  }

  @override
  Stream<List<SiloTelemetry>> watchSimulatedSilos() {
    return simulatedDataSource.watchSimulatedSilos();
  }

  @override
  Future<void> updateMaxHumidityThreshold(double threshold) {
    return remoteDataSource.updateMaxHumidityThreshold(threshold);
  }
}
