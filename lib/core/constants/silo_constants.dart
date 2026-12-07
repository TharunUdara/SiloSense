// Single source of truth for valid ultrasonic distance bounds across the
// Flutter app (SiloTelemetry, SiloTelemetryModel, calculateSiloFillPercentage).
//
// IMPORTANT: These two values MUST match MIN_VALID_DISTANCE_CM and
// MAX_VALID_DISTANCE_CM in SmartGrainSilo.ino.

/// Sensor distance when silo is 100% full (cm).
const double kMinValidDistanceCm = 4.0;

/// Sensor distance when silo is 0% empty (cm).
const double kMaxValidDistanceCm = 14.0;

double _lastValidPositiveDistanceCm =
    (kMinValidDistanceCm + kMaxValidDistanceCm) / 2.0;

/// Maps ultrasonic [distanceCm] linearly from `0.0%` ([kMaxValidDistanceCm])
/// to `100.0%` ([kMinValidDistanceCm]), clamped strictly to `0.0..100.0`.
///
/// Only invalid zero/negative hardware timeouts (`distanceCm <= 0`) are
/// ignored by falling back to the last valid positive reading.
double calculateSiloFillPercentage(double distanceCm) {
  final effectiveDistance = distanceCm <= 0
      ? _lastValidPositiveDistanceCm
      : (_lastValidPositiveDistanceCm = distanceCm);

  if (effectiveDistance >= kMaxValidDistanceCm) return 0.0;
  if (effectiveDistance <= kMinValidDistanceCm) return 100.0;

  final percentage = ((kMaxValidDistanceCm - effectiveDistance) /
          (kMaxValidDistanceCm - kMinValidDistanceCm)) *
      100.0;
  return percentage.clamp(0.0, 100.0);
}
