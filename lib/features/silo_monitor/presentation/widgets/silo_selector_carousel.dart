import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/liquid_glass_card.dart';
import '../../domain/entities/silo_telemetry.dart';

/// Horizontal side-scrollable selector carousel for Silo #01 (Wheat Flour),
/// Silo #02 (White Rice), and Silo #03 (Ceylon Tea).
class SiloSelectorCarousel extends StatelessWidget {
  const SiloSelectorCarousel({
    super.key,
    required this.silos,
    required this.selectedIndex,
    required this.isPrimaryLive,
    required this.onSelectSilo,
  });

  final List<SiloTelemetry> silos;
  final int selectedIndex;
  final bool isPrimaryLive;
  final ValueChanged<int> onSelectSilo;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 102,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: silos.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final silo = silos[index];
          final isSelected = index == selectedIndex;
          final isLowStock = silo.isCriticalLowStock;

          final dotColor = silo.isSimulated
              ? AppColors.textSecondary
              : (isPrimaryLive
                  ? AppColors.emeraldSafe
                  : AppColors.crimsonCritical);

          final badgeColor = isLowStock
              ? AppColors.crimsonCritical
              : (silo.isSimulated
                  ? AppColors.textSecondary
                  : AppColors.emeraldGlow);

          final sourceTag = silo.isSimulated
              ? 'SIM'
              : (isPrimaryLive ? 'LIVE' : 'SYNC');

          return SizedBox(
            width: 158,
            child: LiquidGlassCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              borderRadius: 20,
              accentTint: isSelected ? AppColors.grainAmber : null,
              glowColor: isSelected ? AppColors.grainAmber : null,
              borderColor: isSelected
                  ? AppColors.grainAmber.withValues(alpha: 0.55)
                  : Colors.white.withValues(alpha: 0.14),
              onTap: () => onSelectSilo(index),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        silo.siloNumberLabel.toUpperCase(),
                        style: TextStyle(
                          fontFamily: 'monospace',
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: isSelected
                              ? AppColors.grainAmberLight
                              : AppColors.textSecondary,
                        ),
                      ),
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                          boxShadow: !silo.isSimulated && isPrimaryLive
                              ? [
                                  BoxShadow(
                                    color: dotColor.withValues(alpha: 0.8),
                                    blurRadius: 6,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    silo.itemName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                      letterSpacing: -0.2,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.30),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.30),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      '$sourceTag • ${silo.stockPercentage.round()}%',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: badgeColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
