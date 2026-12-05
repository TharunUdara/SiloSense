import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/liquid_glass_card.dart';
import '../../domain/entities/spoilage_assessment.dart';

/// Page 2 top Liquid Glass banner displaying computed Spoilage & Mold Risk
/// (`LOW RISK`, `MEDIUM RISK`, or `HIGH RISK`) and bakery storage advice.
class SpoilageRiskBanner extends StatelessWidget {
  const SpoilageRiskBanner({
    super.key,
    required this.assessment,
  });

  final SpoilageAssessment assessment;

  Color get _riskColor {
    switch (assessment.level) {
      case SpoilageRiskLevel.low:
        return AppColors.emeraldSafe;
      case SpoilageRiskLevel.medium:
        return AppColors.grainAmber;
      case SpoilageRiskLevel.high:
        return AppColors.crimsonCritical;
    }
  }

  IconData get _riskIcon {
    switch (assessment.level) {
      case SpoilageRiskLevel.low:
        return Icons.verified_user_outlined;
      case SpoilageRiskLevel.medium:
        return Icons.warning_amber_rounded;
      case SpoilageRiskLevel.high:
        return Icons.gpp_bad_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _riskColor;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LiquidGlassCard(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        borderRadius: 24,
        accentTint: color,
        glowColor: color,
        borderColor: color.withValues(alpha: 0.38),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(11),
                    border: Border.all(color: color.withValues(alpha: 0.34)),
                  ),
                  child: Icon(_riskIcon, color: color, size: 19),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'SPOILAGE & MOLD RISK',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.1,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: color.withValues(alpha: 0.32)),
                  ),
                  child: Text(
                    '${assessment.riskScore}%',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4.5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.18),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: color.withValues(alpha: 0.45)),
                    boxShadow: [
                      BoxShadow(
                        color: color.withValues(alpha: 0.25),
                        blurRadius: 10,
                      ),
                    ],
                  ),
                  child: Text(
                    assessment.badgeLabel,
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: color,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              assessment.advisoryMessage,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                height: 1.35,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 11),
            // 3-segment LOW / MEDIUM / HIGH visual meter matching Stitch design
            Row(
              children: [
                _RiskSegment(
                  label: 'LOW',
                  isActive: assessment.level == SpoilageRiskLevel.low,
                  activeColor: AppColors.emeraldSafe,
                  align: CrossAxisAlignment.start,
                ),
                const SizedBox(width: 8),
                _RiskSegment(
                  label: 'MEDIUM',
                  isActive: assessment.level == SpoilageRiskLevel.medium,
                  activeColor: AppColors.grainAmber,
                  align: CrossAxisAlignment.center,
                ),
                const SizedBox(width: 8),
                _RiskSegment(
                  label: 'HIGH',
                  isActive: assessment.level == SpoilageRiskLevel.high,
                  activeColor: AppColors.crimsonCritical,
                  align: CrossAxisAlignment.end,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _RiskSegment extends StatelessWidget {
  const _RiskSegment({
    required this.label,
    required this.isActive,
    required this.activeColor,
    required this.align,
  });

  final String label;
  final bool isActive;
  final Color activeColor;
  final CrossAxisAlignment align;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: align,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            height: 5,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              color: isActive
                  ? activeColor
                  : Colors.white.withValues(alpha: 0.12),
              boxShadow: isActive
                  ? [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.6),
                        blurRadius: 8,
                      ),
                    ]
                  : null,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontFamily: 'monospace',
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              color: isActive ? activeColor : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}
