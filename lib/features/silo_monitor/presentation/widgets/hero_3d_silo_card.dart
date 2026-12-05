import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/liquid_glass_card.dart';
import '../../domain/entities/silo_telemetry.dart';

/// Hero Liquid Glass card rendering `assets/models/grain_silo.glb` prominently
/// with locked vertical tilt (`85deg`) for pure 360° horizontal rotation,
/// paired with a 3D perspective elliptical [SiloBodyClipper] and volumetric
/// oval-capped grain fill restricted strictly to the corrugated cylinder body.
class Hero3dSiloCard extends StatefulWidget {
  const Hero3dSiloCard({
    super.key,
    required this.silo,
    this.enable3dModelViewer = true,
  });

  final SiloTelemetry silo;
  final bool enable3dModelViewer;

  @override
  State<Hero3dSiloCard> createState() => _Hero3dSiloCardState();
}

class _Hero3dSiloCardState extends State<Hero3dSiloCard>
    with SingleTickerProviderStateMixin {
  static const double _maxRatePerSecond = 0.10;
  static const double _snapThreshold = 0.0005;
  static const double _decelerationBand = 0.05;

  dynamic _webViewController;
  double _orbitYawDeg = 0.0;
  DateTime _lastJsSync = DateTime.fromMillisecondsSinceEpoch(0);

  late final Ticker _flowTicker;
  Duration _lastTickElapsed = Duration.zero;
  late double _targetFillFraction;
  late final ValueNotifier<double> _fillFractionNotifier;

  bool get _canRenderModelViewer {
    if (!widget.enable3dModelViewer) return false;
    if (kIsWeb) return true;
    return defaultTargetPlatform == TargetPlatform.android ||
        defaultTargetPlatform == TargetPlatform.iOS ||
        defaultTargetPlatform == TargetPlatform.macOS;
  }

  @override
  void initState() {
    super.initState();
    final initialFraction =
        (widget.silo.stockPercentage / 100.0).clamp(0.0, 1.0);
    _targetFillFraction = initialFraction;
    _fillFractionNotifier = ValueNotifier<double>(initialFraction);
    _flowTicker = createTicker(_onFlowTick);
  }

  @override
  void didUpdateWidget(covariant Hero3dSiloCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextTarget = (widget.silo.stockPercentage / 100.0).clamp(0.0, 1.0);
    if ((nextTarget - _targetFillFraction).abs() >= _snapThreshold) {
      _targetFillFraction = nextTarget;
      if (!_flowTicker.isActive) {
        _lastTickElapsed = Duration.zero;
        _flowTicker.start();
      }
    }
  }

  void _onFlowTick(Duration elapsed) {
    if (_lastTickElapsed == Duration.zero) {
      _lastTickElapsed = elapsed;
      return;
    }

    final dtSeconds =
        ((elapsed - _lastTickElapsed).inMicroseconds / 1000000.0)
            .clamp(0.0, 0.05);
    _lastTickElapsed = elapsed;
    if (dtSeconds <= 0.0) return;

    final current = _fillFractionNotifier.value;
    final diff = _targetFillFraction - current;

    if (diff.abs() < _snapThreshold) {
      _fillFractionNotifier.value = _targetFillFraction;
      _flowTicker.stop();
      _lastTickElapsed = Duration.zero;
      return;
    }

    final maxStep = _maxRatePerSecond * dtSeconds;
    final easeScale = (diff.abs() / _decelerationBand).clamp(0.15, 1.0);
    final step = (maxStep * easeScale).clamp(0.0, diff.abs());
    _fillFractionNotifier.value =
        (current + (diff.sign * step)).clamp(0.0, 1.0);
  }

  @override
  void dispose() {
    _flowTicker.dispose();
    _fillFractionNotifier.dispose();
    super.dispose();
  }

  void _syncModelViewerOrbit({required bool autoRotate, bool force = false}) {
    final controller = _webViewController;
    if (controller == null) return;
    final now = DateTime.now();
    if (!force && now.difference(_lastJsSync).inMilliseconds < 16) return;
    _lastJsSync = now;

    final yaw = _orbitYawDeg.toStringAsFixed(1);
    final js = '''
      (function() {
        var mv = document.querySelector('model-viewer');
        if (!mv) return;
        mv.autoRotate = ${autoRotate ? 'true' : 'false'};
        mv.cameraOrbit = '${yaw}deg 85deg 105%';
      })();
    ''';
    try {
      controller.runJavaScript(js);
    } catch (_) {
      // Ignore if WebView is disposing or not ready yet.
    }
  }

  @override
  Widget build(BuildContext context) {
    final silo = widget.silo;
    final isLowStock = silo.isCriticalLowStock;
    final fillAccent =
        isLowStock ? AppColors.crimsonCritical : AppColors.grainAmber;
    final statusBadgeText = isLowStock ? 'LOW STOCK' : 'OPTIMAL';
    final statusBadgeColor =
        isLowStock ? AppColors.crimsonCritical : AppColors.emeraldSafe;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LiquidGlassCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        borderRadius: 28,
        borderColor: Colors.white.withValues(alpha: 0.15),
        child: Column(
          children: [
            // Compact header bar
            Row(
              children: [
                Icon(
                  Icons.sensors_rounded,
                  size: 18,
                  color: fillAccent,
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    '${silo.siloNumberLabel} • ${silo.itemName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.18),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.threed_rotation_rounded,
                        size: 12,
                        color: AppColors.grainAmberLight,
                      ),
                      SizedBox(width: 4),
                      Text(
                        '360° 3D',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 9.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.grainAmberLight,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: statusBadgeColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: statusBadgeColor.withValues(alpha: 0.38),
                    ),
                  ),
                  child: Text(
                    statusBadgeText,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.5,
                      color: statusBadgeColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Prominent full-height 3D Silo Viewport + 3D Elliptical Cylinder Fill
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final stageWidth = constraints.maxWidth;
                  final stageHeight = constraints.maxHeight;

                  // Projection mapping aligned to `grain_silo.glb` at
                  // `cameraOrbit: "0deg 85deg 105%"` and `fieldOfView: "28deg"`.
                  final maxSiloHeightByWidth = stageWidth / 0.50;
                  final renderedSiloHeight = math.min(
                    stageHeight * 0.90,
                    maxSiloHeightByWidth,
                  );
                  final siloTopY = (stageHeight - renderedSiloHeight) / 2.0;

                  // Corrugated cylindrical body width & full vertical bounds:
                  // - Tight horizontal fit reduced by 3.0px and shifted +2.0px right
                  //   so left/right edges align flush with the 3D corrugated walls.
                  final cylinderBodyWidth = ((renderedSiloHeight * 0.445) - 1.0)
                      .clamp(77.0, stageWidth * 0.64);
                  final cylinderLeftX =
                      ((stageWidth - cylinderBodyWidth) / 2.0) + 0.5;
                  final cylinderTopY = math.max(
                    0.0,
                    siloTopY + (renderedSiloHeight * 0.138) - 24.5,
                  );
                  final cylinderBottomY = math.min(
                    stageHeight,
                    siloTopY + (renderedSiloHeight * 0.812) + 46,
                  );
                  final cylinderBodyHeight = math.max(
                    72.0,
                    cylinderBottomY - cylinderTopY,
                  );
                  final cylinderCenterY =
                      cylinderTopY + (cylinderBodyHeight / 2.0);
                  final siloHitBoxWidth =
                      math.min(stageWidth, math.max(155.0, cylinderBodyWidth));
                  final siloHitBoxHeight = math.min(
                    stageHeight,
                    math.max(270.0, renderedSiloHeight * 0.92),
                  );

                  return Stack(
                    alignment: Alignment.center,
                    children: [
                      // Full-card 3D GLB Silo wrapped in RepaintBoundary + IgnorePointer so
                      // 60fps grain fill repaints never trigger WebView rasterization.
                      Positioned.fill(
                        child: RepaintBoundary(
                          child: IgnorePointer(
                            ignoring: true,
                            child: _canRenderModelViewer
                                ? ModelViewer(
                                  src: 'assets/models/grain_silo.glb',
                                  alt: '3D Smart Grain Silo Vessel',
                                  cameraOrbit: '0deg 85deg 105%',
                                  minCameraOrbit: 'auto 85deg auto',
                                  maxCameraOrbit: 'auto 85deg auto',
                                  fieldOfView: '28deg',
                                  minFieldOfView: '28deg',
                                  maxFieldOfView: '28deg',
                                  autoRotate: true,
                                  autoRotateDelay: 0,
                                  rotationPerSecond: '22deg',
                                  cameraControls: false,
                                  disableZoom: true,
                                  disablePan: true,
                                  touchAction: TouchAction.panY,
                                  interactionPrompt: InteractionPrompt.none,
                                  backgroundColor: Colors.transparent,
                                  shadowIntensity: 0.80,
                                  exposure: 1.08,
                                  debugLogging: false,
                                  onWebViewCreated: (controller) {
                                    _webViewController = controller;
                                  },
                                )
                                : _FallbackSiloWireframe(
                                    siloTopY: siloTopY,
                                    renderedSiloHeight: renderedSiloHeight,
                                    cylinderBodyWidth: cylinderBodyWidth,
                                    cylinderTopY: cylinderTopY,
                                    cylinderBottomY: cylinderBottomY,
                                  ),
                          ),
                        ),
                      ),

                      // Strictly clipped 3D volumetric grain fill isolated in its own
                      // RepaintBoundary using GPU-accelerated FractionallySizedBox
                      // mapped linearly across the visible cylinder height.
                      Positioned(
                        left: cylinderLeftX,
                        top: cylinderTopY,
                        width: cylinderBodyWidth,
                        height: cylinderBodyHeight,
                        child: RepaintBoundary(
                          child: IgnorePointer(
                            child: ClipPath(
                              clipper: const SiloBodyClipper(),
                              child: ValueListenableBuilder<double>(
                                valueListenable: _fillFractionNotifier,
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerLeft,
                                      end: Alignment.centerRight,
                                      colors: [
                                        fillAccent.withValues(alpha: 0.24),
                                        fillAccent.withValues(alpha: 0.48),
                                        fillAccent.withValues(alpha: 0.38),
                                        fillAccent.withValues(alpha: 0.20),
                                      ],
                                      stops: const [0.0, 0.34, 0.68, 1.0],
                                    ),
                                    border: Border(
                                      top: BorderSide(
                                        color:
                                            fillAccent.withValues(alpha: 0.85),
                                        width: 2.0,
                                      ),
                                    ),
                                  ),
                                  child: const SizedBox.expand(),
                                ),
                                builder: (context, animatedFraction, child) {
                                  return FractionallySizedBox(
                                    heightFactor:
                                        animatedFraction.clamp(0.0, 1.0),
                                    widthFactor: 1.0,
                                    alignment: Alignment.bottomCenter,
                                    child: child,
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Narrow centered hit-box strictly matching the vertical silo
                      // silhouette so 360° horizontal drag rotates ONLY the 3D silo,
                      // while swiping outside the silo smoothly switches PageView pages.
                      Center(
                        child: SizedBox(
                          key: const ValueKey<String>('silo-3d-touch-hitbox'),
                          width: siloHitBoxWidth,
                          height: siloHitBoxHeight,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onHorizontalDragStart: (_) {
                              _syncModelViewerOrbit(
                                autoRotate: false,
                                force: true,
                              );
                            },
                            onHorizontalDragUpdate: (details) {
                              _orbitYawDeg -= details.delta.dx * 0.85;
                              _syncModelViewerOrbit(autoRotate: false);
                            },
                            onHorizontalDragEnd: (_) {
                              _syncModelViewerOrbit(
                                autoRotate: true,
                                force: true,
                              );
                            },
                            onHorizontalDragCancel: () {
                              _syncModelViewerOrbit(
                                autoRotate: true,
                                force: true,
                              );
                            },
                          ),
                        ),
                      ),

                      // Floating glass percentage & weight pill centered neatly
                      // inside the cylindrical middle body
                      Positioned(
                        top: (cylinderCenterY - 29.0)
                            .clamp(0.0, math.max(0.0, stageHeight - 58.0)),
                        child: IgnorePointer(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth:
                                  math.max(108.0, cylinderBodyWidth - 8.0),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: BackdropFilter(
                                filter:
                                    ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 7,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.midnightSlate.withValues(
                                      alpha: 0.68,
                                    ),
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: fillAccent.withValues(alpha: 0.48),
                                      width: 1.0,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black
                                            .withValues(alpha: 0.35),
                                        blurRadius: 12,
                                      ),
                                    ],
                                  ),
                                  child: ValueListenableBuilder<double>(
                                    valueListenable: _fillFractionNotifier,
                                    builder: (context, fillFraction, _) {
                                      return Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              '${(fillFraction * 100.0).round()}%',
                                              style: const TextStyle(
                                                fontSize: 26,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.9,
                                                height: 1.0,
                                                color: AppColors.textPrimary,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          FittedBox(
                                            fit: BoxFit.scaleDown,
                                            child: Text(
                                              '${(fillFraction * silo.maxCapacityKg).round()} / ${silo.maxCapacityKg.round()} kg',
                                              style: TextStyle(
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w700,
                                                color: AppColors.textPrimary
                                                    .withValues(alpha: 0.90),
                                              ),
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      // Compact sensor distance badge anchored cleanly at bottom-right
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4.5,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.midnightSlate.withValues(
                                alpha: 0.78,
                              ),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.16),
                              ),
                            ),
                            child: Text(
                              '${silo.distanceCm.toStringAsFixed(1)} cm',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: isLowStock
                                    ? AppColors.crimsonCritical
                                    : AppColors.grainAmberLight,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Custom [ClipPath] clipper matching the true 3D perspective boundaries of
/// the corrugated cylindrical barrel of `grain_silo.glb`:
/// - Top boundary (`100%` roof seam): corners start lower than the roof apex seam
///   and arch UPWARD by `25.0px` (`controlY = topCornerY - topCurveExtent`).
/// - Bottom boundary (`0%` cylinder base): corners start higher than the lowest
///   rim and arch DOWNWARD by `22.0px` (`controlY = bottomCornerY + bottomCurveExtent`).
class SiloBodyClipper extends CustomClipper<Path> {
  const SiloBodyClipper();

  static const double topCurveExtent = 18.0;
  static const double bottomCurveExtent = 38.0;

  @override
  Path getClip(Size size) {
    const double topCornerY = topCurveExtent;
    final double bottomCornerY = size.height - bottomCurveExtent;

    return Path()
      ..moveTo(0, topCornerY)
      ..quadraticBezierTo(
        size.width * 0.5,
        topCornerY - topCurveExtent,
        size.width,
        topCornerY,
      )
      ..lineTo(size.width, bottomCornerY)
      ..quadraticBezierTo(
        size.width * 0.5,
        bottomCornerY + bottomCurveExtent,
        0,
        bottomCornerY,
      )
      ..close();
  }

  @override
  bool shouldReclip(covariant SiloBodyClipper oldClipper) => false;
}

/// Proportional wireframe silhouette used only in headless widget tests or
/// desktop hosts without a native WebView platform implementation.
class _FallbackSiloWireframe extends StatelessWidget {
  const _FallbackSiloWireframe({
    required this.siloTopY,
    required this.renderedSiloHeight,
    required this.cylinderBodyWidth,
    required this.cylinderTopY,
    required this.cylinderBottomY,
  });

  final double siloTopY;
  final double renderedSiloHeight;
  final double cylinderBodyWidth;
  final double cylinderTopY;
  final double cylinderBottomY;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _FallbackSiloPainter(
        siloTopY: siloTopY,
        renderedSiloHeight: renderedSiloHeight,
        cylinderBodyWidth: cylinderBodyWidth,
        cylinderTopY: cylinderTopY,
        cylinderBottomY: cylinderBottomY,
      ),
    );
  }
}

class _FallbackSiloPainter extends CustomPainter {
  _FallbackSiloPainter({
    required this.siloTopY,
    required this.renderedSiloHeight,
    required this.cylinderBodyWidth,
    required this.cylinderTopY,
    required this.cylinderBottomY,
  });

  final double siloTopY;
  final double renderedSiloHeight;
  final double cylinderBodyWidth;
  final double cylinderTopY;
  final double cylinderBottomY;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2.0;
    final halfW = cylinderBodyWidth / 2.0;
    final roofApex = Offset(cx, siloTopY);
    final siloBottomY = siloTopY + renderedSiloHeight;
    final hopperTip = Offset(cx, siloBottomY - renderedSiloHeight * 0.055);

    final wirePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..color = Colors.white.withValues(alpha: 0.22);

    // Conical roof
    final roof = Path()
      ..moveTo(cx - halfW, cylinderTopY + 12)
      ..lineTo(roofApex.dx, roofApex.dy)
      ..lineTo(cx + halfW, cylinderTopY + 12);
    canvas.drawPath(roof, wirePaint);

    // Cylindrical walls
    canvas.drawLine(
      Offset(cx - halfW, cylinderTopY + 12),
      Offset(cx - halfW, cylinderBottomY - 14),
      wirePaint,
    );
    canvas.drawLine(
      Offset(cx + halfW, cylinderTopY + 12),
      Offset(cx + halfW, cylinderBottomY - 14),
      wirePaint,
    );

    // Hopper & stand legs
    final hopper = Path()
      ..moveTo(cx - halfW, cylinderBottomY - 14)
      ..lineTo(hopperTip.dx, hopperTip.dy)
      ..lineTo(cx + halfW, cylinderBottomY - 14);
    canvas.drawPath(hopper, wirePaint);
    canvas.drawLine(
      Offset(cx - halfW * 0.85, cylinderBottomY - 14),
      Offset(cx - halfW * 0.90, siloBottomY),
      wirePaint,
    );
    canvas.drawLine(
      Offset(cx + halfW * 0.85, cylinderBottomY - 14),
      Offset(cx + halfW * 0.90, siloBottomY),
      wirePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _FallbackSiloPainter oldDelegate) => false;
}
