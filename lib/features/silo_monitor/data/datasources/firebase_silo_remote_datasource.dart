import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import '../../../../core/config/silo_firebase_config.dart';
import '../../domain/entities/silo_telemetry.dart';
import '../models/silo_telemetry_model.dart';

/// Remote datasource streaming `/silo_01` telemetry from Firebase Realtime Database
/// and writing `/silo_01/max_humidity_threshold` updates in real time.
class FirebaseSiloRemoteDataSource {
  FirebaseSiloRemoteDataSource({
    this.enableNetworkFallback = true,
  });

  final bool enableNetworkFallback;
  SiloTelemetry? _lastPrimarySilo;

  DatabaseReference? _resolveDatabaseReference() {
    if (Firebase.apps.isEmpty) return null;
    try {
      final database = FirebaseDatabase.instanceFor(
        app: Firebase.app(),
        databaseURL: SiloFirebaseConfig.databaseUrl,
      );
      return database.ref('silo_01');
    } catch (error) {
      debugPrint('FirebaseDatabase reference fallback notice: $error');
      return null;
    }
  }

  Future<DatabaseReference?> _resolveDatabaseReferenceAsync() async {
    if (Firebase.apps.isEmpty) {
      try {
        await Firebase.initializeApp();
      } catch (error) {
        debugPrint('Firebase init fallback notice: $error');
      }
    }
    return _resolveDatabaseReference();
  }

  /// Watches `/silo_01` in Firebase RTDB.
  ///
  /// Uses the native `firebase_database` WebSocket stream when `Firebase.apps`
  /// is initialized, or falls back to fast 350ms Firebase RTDB REST polling
  /// (`silo_01.json`) if platform Firebase credentials are not yet configured.
  Stream<SiloTelemetry> watchPrimarySilo() async* {
    final dbRef = await _resolveDatabaseReferenceAsync();
    if (dbRef != null) {
      yield* dbRef.onValue
          .where((event) => event.snapshot.value is Map)
          .map((event) {
        final rawMap = event.snapshot.value as Map<dynamic, dynamic>;
        final next = SiloTelemetryModel.fromFirebaseMap(
          rawMap,
          previous: _lastPrimarySilo,
          timestamp: DateTime.now(),
        );
        _lastPrimarySilo = next;
        return next;
      });
      return;
    }

    if (!enableNetworkFallback || kIsWeb) {
      return;
    }

    yield* _watchViaRestEndpoint();
  }

  Stream<SiloTelemetry> _watchViaRestEndpoint() {
    late final StreamController<SiloTelemetry> controller;
    Timer? pollTimer;
    String? lastPayloadSignature;

    Future<void> pollOnce() async {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 3);
      try {
        final uri = Uri.parse('${SiloFirebaseConfig.databaseUrl}/silo_01.json');
        final request = await client.getUrl(uri);
        final response = await request.close();
        if (response.statusCode == 200) {
          final body = await response.transform(utf8.decoder).join();
          final decoded = jsonDecode(body);
          if (decoded is Map<dynamic, dynamic>) {
            final signature =
                '${decoded['temperature']}|${decoded['humidity']}|${decoded['distance_cm']}|${decoded['max_humidity_threshold']}|${decoded['item_name']}';
            if (signature != lastPayloadSignature && !controller.isClosed) {
              lastPayloadSignature = signature;
              final next = SiloTelemetryModel.fromFirebaseMap(
                decoded,
                previous: _lastPrimarySilo,
                timestamp: DateTime.now(),
              );
              _lastPrimarySilo = next;
              controller.add(next);
            }
          }
        }
      } catch (_) {
        // Silent retry on next poll interval; 5-second watchdog handles OFFLINE state.
      } finally {
        client.close(force: true);
      }
    }

    controller = StreamController<SiloTelemetry>.broadcast(
      onListen: () {
        pollOnce();
        pollTimer = Timer.periodic(
          const Duration(milliseconds: 350),
          (_) => pollOnce(),
        );
      },
      onCancel: () {
        pollTimer?.cancel();
      },
    );

    return controller.stream;
  }

  /// Writes `/silo_01/max_humidity_threshold` to Firebase Realtime Database.
  Future<void> updateMaxHumidityThreshold(double threshold) async {
    final rounded = (threshold * 10).roundToDouble() / 10.0;
    final clamped = rounded.clamp(40.0, 95.0);

    final dbRef = _resolveDatabaseReference();
    if (dbRef != null) {
      await dbRef.update({'max_humidity_threshold': clamped});
      return;
    }

    if (!enableNetworkFallback || kIsWeb) return;

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 3);
    try {
      final uri = Uri.parse('${SiloFirebaseConfig.databaseUrl}/silo_01.json');
      final request = await client.patchUrl(uri);
      request.headers.contentType = ContentType.json;
      request.write(jsonEncode({'max_humidity_threshold': clamped}));
      final response = await request.close();
      await response.drain<void>();
    } catch (error) {
      debugPrint('Threshold REST sync warning: $error');
    } finally {
      client.close(force: true);
    }
  }
}
