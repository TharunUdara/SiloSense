/// Immutable time-series reading used for the last-20 real-time trend chart.
class TelemetryPoint {
  const TelemetryPoint({
    required this.timestamp,
    required this.temperature,
    required this.humidity,
    required this.distanceCm,
  });

  final DateTime timestamp;
  final double temperature;
  final double humidity;
  final double distanceCm;
}
