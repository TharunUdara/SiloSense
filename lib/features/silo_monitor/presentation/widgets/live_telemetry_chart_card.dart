import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/liquid_glass_card.dart';
import '../../domain/entities/telemetry_point.dart';

/// Real-time dual-line `fl_chart` card tracking the last 20 live readings of
/// Temperature (°C in Amber) and Humidity (% in Emerald).
class LiveTelemetryChartCard extends StatelessWidget {
  const LiveTelemetryChartCard({
    super.key,
    required this.history,
  });

  final List<TelemetryPoint> history;

  @override
  Widget build(BuildContext context) {
    final points = history;
    final tempSpots = <FlSpot>[];
    final humiditySpots = <FlSpot>[];

    double minVal = 15.0;
    double maxVal = 85.0;

    for (var i = 0; i < points.length; i++) {
      final p = points[i];
      tempSpots.add(FlSpot(i.toDouble(), p.temperature));
      humiditySpots.add(FlSpot(i.toDouble(), p.humidity));
      minVal = math.min(minVal, math.min(p.temperature - 5, p.humidity - 5));
      maxVal = math.max(maxVal, math.max(p.temperature + 5, p.humidity + 8));
    }

    final latestTemp = points.isNotEmpty ? points.last.temperature : 26.4;
    final latestHum = points.isNotEmpty ? points.last.humidity : 62.5;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LiquidGlassCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
        borderRadius: 24,
        borderColor: Colors.white.withValues(alpha: 0.15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Real-Time Telemetry',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Last 20 Live Readings',
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                _LegendPill(
                  color: AppColors.grainAmber,
                  label: '${latestTemp.toStringAsFixed(1)}°C',
                ),
                const SizedBox(width: 6),
                _LegendPill(
                  color: AppColors.emeraldGlow,
                  label: '${latestHum.toStringAsFixed(1)}%',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.only(right: 6, top: 4),
                child: LineChart(
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  LineChartData(
                    minX: 0,
                    maxX: 19,
                    minY: minVal.floorToDouble(),
                    maxY: maxVal.ceilToDouble(),
                    clipData: const FlClipData.all(),
                    gridData: FlGridData(
                      show: true,
                      drawVerticalLine: false,
                      horizontalInterval: 20,
                      getDrawingHorizontalLine: (_) => FlLine(
                        color: Colors.white.withValues(alpha: 0.08),
                        strokeWidth: 1,
                        dashArray: const [4, 4],
                      ),
                    ),
                    borderData: FlBorderData(show: false),
                    titlesData: FlTitlesData(
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          interval: 25,
                          getTitlesWidget: (value, meta) {
                            if (value == meta.min || value == meta.max) {
                              return const SizedBox.shrink();
                            }
                            return Text(
                              value.toInt().toString(),
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 9.5,
                                color: AppColors.textMuted,
                              ),
                            );
                          },
                        ),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 34,
                          interval: 5,
                          getTitlesWidget: (value, _) {
                            final idx = value.round();
                            String text = '';
                            if (idx == 0) text = '-20s';
                            if (idx == 5) text = '-15s';
                            if (idx == 10) text = '-10s';
                            if (idx == 15) text = '-5s';
                            if (idx == 19) text = 'Now';
                            if (text.isEmpty) return const SizedBox.shrink();
                            return Padding(
                              padding: const EdgeInsets.only(top: 5),
                              child: Text(
                                text,
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 9.5,
                                  fontWeight: idx == 19
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: idx == 19
                                      ? AppColors.textPrimary
                                      : AppColors.textSecondary,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineTouchData: LineTouchData(
                      handleBuiltInTouches: true,
                      touchTooltipData: LineTouchTooltipData(
                        getTooltipColor: (_) =>
                            AppColors.midnightSlate.withValues(alpha: 0.92),
                        getTooltipItems: (touchedSpots) {
                          return touchedSpots.map((spot) {
                            final isTemp = spot.barIndex == 0;
                            return LineTooltipItem(
                              isTemp
                                  ? 'Temp: ${spot.y.toStringAsFixed(1)} °C'
                                  : 'Hum: ${spot.y.toStringAsFixed(1)} %',
                              TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: isTemp
                                    ? AppColors.grainAmberLight
                                    : AppColors.emeraldGlow,
                              ),
                            );
                          }).toList();
                        },
                      ),
                    ),
                    lineBarsData: [
                      // Temperature (°C) in Warm Amber (#F59E0B)
                      LineChartBarData(
                        spots: tempSpots,
                        isCurved: true,
                        curveSmoothness: 0.32,
                        color: AppColors.grainAmber,
                        barWidth: 2.8,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, barData) =>
                              barData.spots.isNotEmpty &&
                              spot.x == barData.spots.last.x,
                          getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                            radius: 4.2,
                            color: AppColors.grainAmber,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          ),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.grainAmber.withValues(alpha: 0.25),
                              AppColors.grainAmber.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                      // Humidity (%) in Emerald (#10B981 / #4EDEA3)
                      LineChartBarData(
                        spots: humiditySpots,
                        isCurved: true,
                        curveSmoothness: 0.32,
                        color: AppColors.emeraldGlow,
                        barWidth: 2.8,
                        isStrokeCapRound: true,
                        dotData: FlDotData(
                          show: true,
                          checkToShowDot: (spot, barData) =>
                              barData.spots.isNotEmpty &&
                              spot.x == barData.spots.last.x,
                          getDotPainter: (_, _, _, _) => FlDotCirclePainter(
                            radius: 4.2,
                            color: AppColors.emeraldGlow,
                            strokeWidth: 2,
                            strokeColor: Colors.white,
                          ),
                        ),
                        belowBarData: BarAreaData(
                          show: true,
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              AppColors.emeraldSafe.withValues(alpha: 0.24),
                              AppColors.emeraldSafe.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({
    required this.color,
    required this.label,
  });

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}
