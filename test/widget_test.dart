import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:silo_sense/core/constants/silo_constants.dart';
import 'package:silo_sense/core/services/alarm_notification_service.dart';
import 'package:silo_sense/core/services/alarm_preferences_service.dart';
import 'package:silo_sense/core/services/background_monitor_service.dart';
import 'package:silo_sense/core/services/voice_summary_service.dart';
import 'package:silo_sense/features/silo_monitor/data/datasources/simulated_silo_datasource.dart';
import 'package:silo_sense/features/silo_monitor/domain/entities/silo_telemetry.dart';
import 'package:silo_sense/features/silo_monitor/domain/entities/spoilage_assessment.dart';
import 'package:silo_sense/features/silo_monitor/domain/repositories/silo_repository.dart';
import 'package:silo_sense/features/silo_monitor/domain/usecases/evaluate_spoilage_risk.dart';
import 'package:silo_sense/features/silo_monitor/presentation/providers/silo_monitor_providers.dart';
import 'package:silo_sense/features/silo_monitor/presentation/widgets/hero_3d_silo_card.dart';
import 'package:silo_sense/main.dart';

class _FakeSiloRepository implements SiloRepository {
  _FakeSiloRepository(this.primaryController);

  final StreamController<SiloTelemetry> primaryController;
  double? lastWrittenThreshold;

  @override
  Stream<SiloTelemetry> watchPrimarySilo() => primaryController.stream;

  @override
  Stream<List<SiloTelemetry>> watchSimulatedSilos() {
    return Stream<List<SiloTelemetry>>.value(
      SimulatedSiloDataSource.initialSilos(),
    );
  }

  @override
  Future<void> updateMaxHumidityThreshold(double threshold) async {
    lastWrittenThreshold = threshold;
  }
}

class _FakeVoiceSummaryService extends VoiceSummaryService {
  String? lastSpokenText;

  @override
  Future<void> speakSummary(
    String message, {
    VoidCallback? onComplete,
  }) async {
    lastSpokenText = message;
    onComplete?.call();
  }

  @override
  Future<void> stop() async {}
}

class _FakeAlarmNotificationService extends AlarmNotificationService {
  int shownCount = 0;
  int cancelledCount = 0;
  String? lastTitle;
  String? lastBody;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> requestRuntimePermissions() async {}

  @override
  Future<void> showThresholdAlertNotification({
    required String title,
    required String body,
    int notificationId = AlarmNotificationService.defaultNotificationId,
  }) async {
    shownCount++;
    lastTitle = title;
    lastBody = body;
  }

  @override
  Future<void> cancelThresholdAlertNotification({
    int notificationId = AlarmNotificationService.defaultNotificationId,
  }) async {
    cancelledCount++;
  }
}

class _FakeBackgroundMonitorService extends BackgroundMonitorService {
  bool enabled = false;

  @override
  Future<void> initialize({required bool startImmediately}) async {
    enabled = startImmediately;
  }

  @override
  Future<void> setMonitoringEnabled(bool enabled) async {
    this.enabled = enabled;
  }

  @override
  void syncThresholds() {}
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Ultrasonic kMinValidDistanceCm-kMaxValidDistanceCm range & SpoilageRisk domain tests', () {
    const evaluateRisk = EvaluateSpoilageRisk();

    test('maps min -> 100% (500 kg), midpoint -> 50% (250 kg), max -> 0% and ignores invalid readings', () {
      const fullSilo = SiloTelemetry(
        siloId: 'silo_01',
        siloNumberLabel: 'Silo #01',
        firebasePath: '/silo_01',
        itemName: 'Wheat Flour',
        temperature: 26.0,
        humidity: 60.0,
        distanceCm: kMinValidDistanceCm,
        maxHumidityThreshold: 75.0,
        isSimulated: false,
      );
      expect(fullSilo.stockPercentage, 100.0);
      expect(fullSilo.estimatedWeightKg, 500.0);
      expect(fullSilo.isCriticalLowStock, isFalse);

      const midDist = (kMinValidDistanceCm + kMaxValidDistanceCm) / 2.0;
      const halfSilo = SiloTelemetry(
        siloId: 'silo_01',
        siloNumberLabel: 'Silo #01',
        firebasePath: '/silo_01',
        itemName: 'Wheat Flour',
        temperature: 26.0,
        humidity: 60.0,
        distanceCm: midDist,
        maxHumidityThreshold: 75.0,
        isSimulated: false,
      );
      expect(halfSilo.stockPercentage, closeTo(50.0, 0.01));
      expect(halfSilo.estimatedWeightKg, closeTo(250.0, 0.05));

      const lowDist =
          kMaxValidDistanceCm - ((kMaxValidDistanceCm - kMinValidDistanceCm) * 0.10);
      const lowSilo = SiloTelemetry(
        siloId: 'silo_01',
        siloNumberLabel: 'Silo #01',
        firebasePath: '/silo_01',
        itemName: 'Wheat Flour',
        temperature: 26.0,
        humidity: 60.0,
        distanceCm: lowDist,
        maxHumidityThreshold: 75.0,
        isSimulated: false,
      );
      expect(lowSilo.stockPercentage, closeTo(10.0, 0.01));
      expect(lowSilo.isCriticalLowStock, isTrue);

      const emptySilo = SiloTelemetry(
        siloId: 'silo_01',
        siloNumberLabel: 'Silo #01',
        firebasePath: '/silo_01',
        itemName: 'Wheat Flour',
        temperature: 26.0,
        humidity: 60.0,
        distanceCm: kMaxValidDistanceCm,
        maxHumidityThreshold: 75.0,
        isSimulated: false,
      );
      expect(emptySilo.stockPercentage, 0.0);
      expect(emptySilo.estimatedWeightKg, 0.0);

      // Establish a valid reading (midpoint -> 50%), then verify <= 0 timeouts fall back
      // while <= kMinValidDistanceCm maps to 100% and >= kMaxValidDistanceCm maps to 0%.
      expect(calculateSiloFillPercentage(midDist), closeTo(50.0, 0.01));
      expect(calculateSiloFillPercentage(0.0), closeTo(50.0, 0.01));
      expect(calculateSiloFillPercentage(-5.0), closeTo(50.0, 0.01));
      expect(
        calculateSiloFillPercentage(kMinValidDistanceCm - 0.5),
        closeTo(100.0, 0.01),
      );
      expect(
        calculateSiloFillPercentage(kMaxValidDistanceCm + 50.0),
        closeTo(0.0, 0.01),
      );
    });

    test('simulated silos use realistic distances within 2.0 cm - 100.0 cm', () {
      final simulated = SimulatedSiloDataSource.initialSilos();
      for (final silo in simulated) {
        expect(silo.distanceCm, greaterThanOrEqualTo(3.0));
        expect(silo.distanceCm, lessThanOrEqualTo(25.0));
      }
    });

    test('SiloBodyClipper curves upward at top seam and downward at bottom seam', () {
      const clipper = SiloBodyClipper();
      const size = Size(140, 220);
      final path = clipper.getClip(size);

      // Top center bows upward to topCurveExtent * 0.5, while corners start at topCurveExtent
      final topMidTestY = SiloBodyClipper.topCurveExtent * 0.75;
      expect(path.contains(Offset(70, topMidTestY)), isTrue);
      expect(path.contains(Offset(2, topMidTestY)), isFalse);

      // Bottom center bows downward to height - bottomCurveExtent * 0.5, while corners end at height - bottomCurveExtent
      final bottomMidTestY = size.height - (SiloBodyClipper.bottomCurveExtent * 0.75);
      expect(path.contains(Offset(70, bottomMidTestY)), isTrue);
      expect(path.contains(Offset(2, bottomMidTestY)), isFalse);
    });

    test('classifies LOW (<80), MEDIUM (80-89), and HIGH (90-100) spoilage risk accurately', () {
      const base = SiloTelemetry(
        siloId: 'silo_01',
        siloNumberLabel: 'Silo #01',
        firebasePath: '/silo_01',
        itemName: 'Wheat Flour',
        temperature: 25.0,
        humidity: 58.0,
        distanceCm: 10.0,
        maxHumidityThreshold: 75.0,
        isSimulated: false,
      );

      // Low risk: riskScore < 80 (58 + 5 = 63)
      final low = evaluateRisk(base);
      expect(low.riskScore, lessThan(80));
      expect(low.level, SpoilageRiskLevel.low);
      expect(low.badgeLabel, 'LOW RISK');

      // Medium risk: 80 <= riskScore < 90 (76 + 8 = 84)
      final medium = evaluateRisk(base.copyWith(temperature: 28.0, humidity: 76.0));
      expect(medium.riskScore, greaterThanOrEqualTo(80));
      expect(medium.riskScore, lessThan(90));
      expect(medium.level, SpoilageRiskLevel.medium);
      expect(medium.badgeLabel, 'MEDIUM RISK');

      // High risk: 90 <= riskScore <= 100 (82 + 12 = 94)
      final high = evaluateRisk(base.copyWith(temperature: 32.0, humidity: 82.0));
      expect(high.riskScore, greaterThanOrEqualTo(90));
      expect(high.riskScore, lessThanOrEqualTo(100));
      expect(high.level, SpoilageRiskLevel.high);
      expect(high.badgeLabel, 'HIGH RISK');
    });
  });

  testWidgets(
    'renders SiloBodyClipper on Page 1, tracks 5s watchdog, syncs threshold & speaks TTS',
    (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final primaryController = StreamController<SiloTelemetry>.broadcast();
      addTearDown(primaryController.close);

      final fakeRepo = _FakeSiloRepository(primaryController);
      final fakeVoice = _FakeVoiceSummaryService();
      final fakeNotification = _FakeAlarmNotificationService();
      final fakeBackground = _FakeBackgroundMonitorService();

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            siloRepositoryProvider.overrideWithValue(fakeRepo),
            voiceSummaryServiceProvider.overrideWithValue(fakeVoice),
            alarmNotificationServiceProvider.overrideWithValue(fakeNotification),
            backgroundMonitorServiceProvider.overrideWithValue(fakeBackground),
          ],
          child: const SiloSenseApp(
            enable3dModelViewer: false,
            showSplash: false,
          ),
        ),
      );
      await tester.pump();

      // Verify SiloBodyClipper strictly clips the grain fill overlay
      expect(
        find.byWidgetPredicate(
          (widget) => widget is ClipPath && widget.clipper is SiloBodyClipper,
        ),
        findsOneWidget,
      );

      // Verify narrow centered 3D rotation touch hit-box exists
      final hitBoxFinder = find.byKey(
        const ValueKey<String>('silo-3d-touch-hitbox'),
      );
      expect(hitBoxFinder, findsOneWidget);
      final hitBoxSize = tester.getSize(hitBoxFinder);
      expect(hitBoxSize.width, lessThan(260));
      expect(hitBoxSize.height, greaterThanOrEqualTo(270));

      const initialPct = 42; // 10.0 cm within [3.0, 15.0] -> 41.67% -> 42%
      expect(find.text('SiloSense'), findsOneWidget);
      expect(find.text('OFFLINE'), findsOneWidget);
      expect(find.text('Wheat Flour'), findsOneWidget);
      expect(find.text('$initialPct%'), findsOneWidget);

      // Push live ESP32 telemetry (midpoint 9.0 cm -> 50% stock within 3.0-15.0 cm range)
      const midDist = (kMinValidDistanceCm + kMaxValidDistanceCm) / 2.0;
      primaryController.add(
        const SiloTelemetry(
          siloId: 'silo_01',
          siloNumberLabel: 'Silo #01',
          firebasePath: '/silo_01',
          itemName: 'Wheat Flour',
          temperature: 28.2,
          humidity: 64.0,
          distanceCm: midDist,
          maxHumidityThreshold: 75.0,
          isSimulated: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));
      // Should NOT snap immediately to 50%
      expect(find.text('50%'), findsNothing);
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(find.text('LIVE • ESP32'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
      expect(find.text('250 / 500 kg'), findsOneWidget);

      // After >5 seconds with no Firebase update -> reverts to OFFLINE
      await tester.pump(const Duration(seconds: 6));
      expect(find.text('OFFLINE'), findsOneWidget);

      // Dragging directly on the centered silo hit-box rotates 3D silo and stays on Page 1
      await tester.drag(hitBoxFinder, const Offset(-120, 0));
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.text('SPOILAGE & MOLD RISK'), findsNothing);

      // Swiping horizontally from the outer margin outside the silo switches to Page 2
      await tester.flingFrom(
        const Offset(350, 420),
        const Offset(-320, 0),
        1200,
      );
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }

      expect(find.text('SPOILAGE & MOLD RISK'), findsOneWidget);
      expect(find.text('Real-Time Telemetry'), findsOneWidget);
      expect(find.text('Threshold Alerts'), findsOneWidget);
      expect(find.text('Monitoring Active'), findsOneWidget);
      expect(find.text('35.0 °C'), findsOneWidget);
      expect(find.text('75 %'), findsOneWidget);
      expect(find.text('Voice Status Summary'), findsOneWidget);

      // Tap '+' stepper on Max Humidity Limit -> updates `/silo_01/max_humidity_threshold`
      final humidityStepper = find.byKey(
        const ValueKey<String>('humidity-limit-stepper'),
      );
      await tester.tap(
        find.descendant(of: humidityStepper, matching: find.byIcon(Icons.add_rounded)),
      );
      await tester.pump(const Duration(milliseconds: 250));
      expect(fakeRepo.lastWrittenThreshold, 76.0);
      expect(find.text('76 %'), findsOneWidget);

      // Push live telemetry exceeding Max Temp Limit (36.2°C > 35.0°C) -> fires single notification
      primaryController.add(
        const SiloTelemetry(
          siloId: 'silo_01',
          siloNumberLabel: 'Silo #01',
          firebasePath: '/silo_01',
          itemName: 'Wheat Flour',
          temperature: 36.2,
          humidity: 64.0,
          distanceCm: 8.5,
          maxHumidityThreshold: 76.0,
          isSimulated: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(fakeNotification.shownCount, 1);
      expect(fakeNotification.lastTitle, 'Silo 01 Threshold Alert');
      expect(
        fakeNotification.lastBody,
        'Temperature reached 36.2°C (Limit: 35.0°C)',
      );
      expect(find.text('Alert Sent (Threshold Exceeded)'), findsOneWidget);

      // Subsequent telemetry tick while above limit MUST NOT re-fire notification
      primaryController.add(
        const SiloTelemetry(
          siloId: 'silo_01',
          siloNumberLabel: 'Silo #01',
          firebasePath: '/silo_01',
          itemName: 'Wheat Flour',
          temperature: 36.8,
          humidity: 64.5,
          distanceCm: 8.5,
          maxHumidityThreshold: 76.0,
          isSimulated: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(fakeNotification.shownCount, 1);

      // Return telemetry to within 1.0°C hysteresis buffer (34.5°C > 34.0°C) -> stays latched
      primaryController.add(
        const SiloTelemetry(
          siloId: 'silo_01',
          siloNumberLabel: 'Silo #01',
          firebasePath: '/silo_01',
          itemName: 'Wheat Flour',
          temperature: 34.5,
          humidity: 62.0,
          distanceCm: 8.5,
          maxHumidityThreshold: 76.0,
          isSimulated: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Alert Sent (Threshold Exceeded)'), findsOneWidget);

      // Return telemetry safely below 1.0°C / 2.0% hysteresis buffer -> resets to Monitoring Active
      primaryController.add(
        const SiloTelemetry(
          siloId: 'silo_01',
          siloNumberLabel: 'Silo #01',
          firebasePath: '/silo_01',
          itemName: 'Wheat Flour',
          temperature: 28.0,
          humidity: 62.0,
          distanceCm: 8.5,
          maxHumidityThreshold: 76.0,
          isSimulated: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Monitoring Active'), findsOneWidget);

      // Toggle alerts OFF -> shows Alerts Off
      await tester.tap(find.byKey(const ValueKey<String>('threshold-alarm-switch')));
      await tester.pump();
      expect(find.text('Alerts Off'), findsOneWidget);

      // Tap Voice Status Summary CTA button
      await tester.tap(find.text('Voice Status Summary'));
      await tester.pump();
      expect(fakeVoice.lastSpokenText, contains('Wheat Flour'));
    },
  );

  testWidgets('SplashScreen uses #111822 background and skips to dashboard on tap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final primaryController = StreamController<SiloTelemetry>.broadcast();
    addTearDown(primaryController.close);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          siloRepositoryProvider.overrideWithValue(
            _FakeSiloRepository(primaryController),
          ),
          voiceSummaryServiceProvider.overrideWithValue(_FakeVoiceSummaryService()),
          alarmNotificationServiceProvider.overrideWithValue(
            _FakeAlarmNotificationService(),
          ),
          backgroundMonitorServiceProvider.overrideWithValue(
            _FakeBackgroundMonitorService(),
          ),
        ],
        child: const SiloSenseApp(enable3dModelViewer: false),
      ),
    );

    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).first);
    expect(scaffold.backgroundColor, const Color(0xFF111822));

    // Tap anywhere to skip immediately to dashboard
    await tester.tap(find.byType(GestureDetector).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('SiloSense'), findsOneWidget);
  });

  test('AlarmPreferencesService persists per-silo configs and 30%-99% humidity range', () async {
    const service = AlarmPreferencesService();

    await service.saveSelectedTargetId('silo_02');
    await service.saveConfig(
      'silo_02',
      const SiloAlarmConfig(
        isArmed: false,
        maxTemperatureLimit: 42.5,
        maxHumidityLimit: 99.0,
      ),
    );
    await service.saveConfig(
      'silo_03',
      const SiloAlarmConfig(
        isArmed: true,
        maxTemperatureLimit: 28.0,
        maxHumidityLimit: 30.0,
      ),
    );

    await service.setHasNotified('silo_01', true);
    final loaded = await service.loadAll(reload: true);
    expect(loaded.selectedTargetId, 'silo_02');
    expect(loaded.configsByTarget['silo_02']!.isArmed, isFalse);
    expect(loaded.configsByTarget['silo_02']!.maxTemperatureLimit, 42.5);
    expect(loaded.configsByTarget['silo_02']!.maxHumidityLimit, 99.0);
    expect(loaded.configsByTarget['silo_03']!.maxHumidityLimit, 30.0);
    expect(loaded.hasNotifiedBySilo['silo_01'], isTrue);
    expect(loaded.hasNotifiedBySilo['silo_02'], isFalse);

    await service.resetAllHasNotified();
    final afterReset = await service.loadAll(reload: true);
    expect(afterReset.hasNotifiedBySilo['silo_01'], isFalse);
  });

  testWidgets(
    'Page 2 Target Silo Selector switches per-silo limits and allows humidity up to 99%',
    (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final primaryController = StreamController<SiloTelemetry>.broadcast();
      addTearDown(primaryController.close);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            siloRepositoryProvider.overrideWithValue(
              _FakeSiloRepository(primaryController),
            ),
            voiceSummaryServiceProvider.overrideWithValue(
              _FakeVoiceSummaryService(),
            ),
            alarmNotificationServiceProvider.overrideWithValue(
              _FakeAlarmNotificationService(),
            ),
            backgroundMonitorServiceProvider.overrideWithValue(
              _FakeBackgroundMonitorService(),
            ),
          ],
          child: const SiloSenseApp(
            enable3dModelViewer: false,
            showSplash: false,
          ),
        ),
      );
      await tester.pump();

      // Swipe to Page 2
      await tester.flingFrom(
        const Offset(350, 420),
        const Offset(-320, 0),
        1200,
      );
      for (var i = 0; i < 15; i++) {
        await tester.pump(const Duration(milliseconds: 40));
      }

      expect(find.text('Silo 01'), findsOneWidget);
      expect(find.text('Silo 02'), findsOneWidget);
      expect(find.text('Silo 03'), findsOneWidget);
      expect(find.text('All Silos'), findsOneWidget);

      // Select Silo 02 and set humidity to 99% via manual input
      await tester.tap(find.byKey(const ValueKey<String>('alarm-target-silo_02')));
      await tester.pump();
      await tester.tap(find.text('75 %'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '99');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('99 %'), findsOneWidget);

      // Switch to Silo 01 (should still show default 75 %)
      await tester.tap(find.byKey(const ValueKey<String>('alarm-target-silo_01')));
      await tester.pump();
      expect(find.text('75 %'), findsOneWidget);

      // Switch back to Silo 02 (should restore 99 %)
      await tester.tap(find.byKey(const ValueKey<String>('alarm-target-silo_02')));
      await tester.pump();
      expect(find.text('99 %'), findsOneWidget);
    },
  );
}
