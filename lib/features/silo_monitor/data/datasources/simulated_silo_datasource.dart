import 'dart:async';
import 'dart:math' as math;

import '../../domain/entities/silo_telemetry.dart';

/// Generates realistic, physics-smoothed simulated telemetry for Silo #02 (White Rice)
/// and Silo #03 (Ceylon Tea) within the `3.0 cm` (Full) to `25.0 cm` (Empty) range.
class SimulatedSiloDataSource {
  SimulatedSiloDataSource();

  static List<SiloTelemetry> initialSilos() {
    final now = DateTime.now();
    return [
      SiloTelemetry(
        siloId: 'silo_02',
        siloNumberLabel: 'Silo #02',
        firebasePath: '/silo_02 (sim)',
        itemName: 'White Rice',
        temperature: 24.8,
        humidity: 58.0,
        distanceCm: 6.5, // ~84% stock within 3.0 - 25.0 cm range
        maxHumidityThreshold: 72.0,
        isSimulated: true,
        temperatureDelta: -0.1,
        humidityDelta: -0.4,
        lastUpdatedAt: now,
      ),
      SiloTelemetry(
        siloId: 'silo_03',
        siloNumberLabel: 'Silo #03',
        firebasePath: '/silo_03 (sim)',
        itemName: 'Ceylon Tea',
        temperature: 25.3,
        humidity: 60.4,
        distanceCm: 15.1, // ~45% stock within 3.0 - 25.0 cm range
        maxHumidityThreshold: 68.0,
        isSimulated: true,
        temperatureDelta: 0.2,
        humidityDelta: 0.3,
        lastUpdatedAt: now,
      ),
    ];
  }

  Stream<List<SiloTelemetry>> watchSimulatedSilos() {
    late final StreamController<List<SiloTelemetry>> controller;
    Timer? timer;
    var tick = 0;
    var current = initialSilos();

    void emitNext() {
      if (controller.isClosed) return;
      tick++;
      final now = DateTime.now();

      final ricePrev = current[0];
      final riceTemp =
          double.parse((24.8 + math.sin(tick * 0.45) * 0.4).toStringAsFixed(1));
      final riceHum =
          double.parse((58.0 + math.cos(tick * 0.38) * 1.1).toStringAsFixed(1));
      final riceDist =
          double.parse((6.5 + math.sin(tick * 0.20) * 0.2).toStringAsFixed(1))
              .clamp(SiloTelemetry.minDistanceCm, SiloTelemetry.maxDistanceCm);

      final teaPrev = current[1];
      final teaTemp =
          double.parse((25.3 + math.cos(tick * 0.42) * 0.5).toStringAsFixed(1));
      final teaHum =
          double.parse((60.4 + math.sin(tick * 0.35) * 1.3).toStringAsFixed(1));
      final teaDist =
          double.parse((15.1 + math.cos(tick * 0.18) * 0.2).toStringAsFixed(1))
              .clamp(SiloTelemetry.minDistanceCm, SiloTelemetry.maxDistanceCm);

      current = [
        ricePrev.copyWith(
          temperature: riceTemp,
          humidity: riceHum,
          distanceCm: riceDist,
          temperatureDelta: riceTemp - ricePrev.temperature,
          humidityDelta: riceHum - ricePrev.humidity,
          lastUpdatedAt: now,
        ),
        teaPrev.copyWith(
          temperature: teaTemp,
          humidity: teaHum,
          distanceCm: teaDist,
          temperatureDelta: teaTemp - teaPrev.temperature,
          humidityDelta: teaHum - teaPrev.humidity,
          lastUpdatedAt: now,
        ),
      ];
      controller.add(current);
    }

    controller = StreamController<List<SiloTelemetry>>.broadcast(
      onListen: () {
        controller.add(current);
        timer = Timer.periodic(
          const Duration(milliseconds: 1800),
          (_) => emitNext(),
        );
      },
      onCancel: () {
        timer?.cancel();
      },
    );

    return controller.stream;
  }
}
