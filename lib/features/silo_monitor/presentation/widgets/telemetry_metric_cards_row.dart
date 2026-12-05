import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/liquid_glass_card.dart';
import '../../domain/entities/silo_telemetry.dart';

/// Two-column bottom telemetry row displaying live Temperature (°C) and Humidity (%).
class TelemetryMetricCardsRow extends StatelessWidget {
  const TelemetryMetricCardsRow({
    super.key,
    required this.silo,
  });

  final SiloTelemetry silo;

  String _formatDelta(double delta, String unit, String normalTag) {
    final sign = delta >= 0 ? '+' : '';
    return '$sign${delta.toStringAsFixed(1)}$unit • $normalTag';
  }

  @override
  Widget build(BuildContext context) {
    final isTempElevated = silo.temperature >= 31.0;
    final isHumidityHigh = silo.humidity >= silo.maxHumidityThreshold;

    final tempColor =
        isTempElevated ? AppColors.crimsonCritical : AppColors.grainAmber;
    final humColor = isHumidityHigh
        ? AppColors.crimsonCritical
        : (silo.humidity >= silo.maxHumidityThreshold - 7.0
            ? AppColors.grainAmber
            : AppColors.emeraldSafe);

    final tempTag = isTempElevated ? 'Warm' : 'Stable';
    final humTag = isHumidityHigh
        ? 'High'
        : (silo.humidity >= silo.maxHumidityThreshold - 7.0
            ? 'Watch'
            : 'Safe');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _MetricGlassCard(
              icon: Icons.thermostat_rounded,
              label: 'TEMPERATURE',
              value: '${silo.temperature.toStringAsFixed(1)} °C',
              trendText: _formatDelta(silo.temperatureDelta, '°C', tempTag),
              accentColor: tempColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: _MetricGlassCard(
              icon: Icons.water_drop_outlined,
              label: 'HUMIDITY',
              value: '${silo.humidity.toStringAsFixed(1)} %',
              trendText: _formatDelta(silo.humidityDelta, '%', humTag),
              accentColor: humColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricGlassCard extends StatelessWidget {
  const _MetricGlassCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.trendText,
    required this.accentColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final String trendText;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return LiquidGlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 22,
      accentTint: accentColor,
      borderColor: Colors.white.withValues(alpha: 0.15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                  border: Border.all(
                    color: accentColor.withValues(alpha: 0.32),
                  ),
                ),
                child: Icon(icon, color: accentColor, size: 19),
              ),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: accentColor.withValues(alpha: 0.28)),
            ),
            child: Text(
              trendText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'monospace',
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
