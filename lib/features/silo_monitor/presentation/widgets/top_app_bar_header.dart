import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/liquid_glass_card.dart';

/// Top application header displaying the "SiloSense" branding and the live
/// ESP32 Firebase connection badge (`LIVE • ESP32` vs `OFFLINE`).
class TopAppBarHeader extends StatelessWidget {
  const TopAppBarHeader({
    super.key,
    required this.currentPageIndex,
    required this.activeSiloLabel,
    required this.isLiveConnected,
  });

  final int currentPageIndex;
  final String activeSiloLabel;
  final bool isLiveConnected;

  @override
  Widget build(BuildContext context) {
    final statusColor =
        isLiveConnected ? AppColors.emeraldSafe : AppColors.crimsonCritical;
    final statusText = isLiveConnected ? 'LIVE • ESP32' : 'OFFLINE';
    final subtitleText = currentPageIndex == 0
        ? 'OVERVIEW'
        : 'ANALYTICS • ${activeSiloLabel.toUpperCase()}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
      child: Row(
        children: [
          LiquidGlassCard(
            padding: const EdgeInsets.all(9),
            borderRadius: 14,
            accentTint: AppColors.grainAmber,
            borderColor: AppColors.grainAmber.withValues(alpha: 0.28),
            child: const Icon(
              Icons.warehouse_rounded,
              color: AppColors.grainAmber,
              size: 20,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'SiloSense',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                    color: AppColors.textPrimary,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  child: Text(
                    subtitleText,
                    key: ValueKey<String>(subtitleText),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.3,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          LiquidGlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            borderRadius: 999,
            accentTint: statusColor,
            glowColor: statusColor,
            borderColor: statusColor.withValues(alpha: 0.42),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 280),
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusColor,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withValues(alpha: 0.85),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 7),
                Text(
                  statusText,
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                    color: isLiveConnected
                        ? AppColors.textPrimary
                        : AppColors.crimsonCritical,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
