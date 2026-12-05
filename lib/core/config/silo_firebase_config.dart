import '../constants/silo_constants.dart';

/// Central Firebase Realtime Database and physical sensor constants for SiloSense.
///
/// If you run `flutterfire configure`, `Firebase.initializeApp()` will pick up
/// platform credentials automatically (`google-services.json` / `GoogleService-Info.plist`).
/// `databaseUrl` ensures `FirebaseDatabase` and REST fallback target the exact
/// RTDB instance used by the ESP32 firmware.
class SiloFirebaseConfig {
  const SiloFirebaseConfig._();

  /// Firebase Realtime Database root URL matching the ESP32 firmware setup.
  static const String databaseUrl = String.fromEnvironment(
    'FIREBASE_DATABASE_URL',
    defaultValue: 'https://smart-grain-silo-system-default-rtdb.firebaseio.com',
  );

  /// Live ESP32 telemetry node path in Firebase Realtime Database.
  static const String primarySiloPath = '/silo_01';

  /// Ultrasonic sensor distance when the silo is 100% Full (`2.0 cm`).
  static const double minDistanceCm = kMinValidDistanceCm;

  /// Ultrasonic sensor distance when the silo is 0% Empty (`100.0 cm`).
  static const double maxDistanceCm = kMaxValidDistanceCm;

  /// Maximum grain mass capacity in kilograms for weight estimation.
  static const double maxSiloCapacityKg = 500.0;

  /// Watchdog duration after which no Firebase update marks the ESP32 offline.
  static const Duration liveConnectionTimeout = Duration(seconds: 5);
}
