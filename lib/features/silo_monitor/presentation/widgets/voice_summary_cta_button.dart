import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/liquid_glass_card.dart';

/// Full-width Liquid Glass CTA button using `flutter_tts` to speak aloud the
/// current silo stock level, temperature, humidity, and spoilage risk status.
class VoiceSummaryCtaButton extends StatelessWidget {
  const VoiceSummaryCtaButton({
    super.key,
    required this.isSpeaking,
    required this.onPressed,
  });

  final bool isSpeaking;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final accent = isSpeaking ? AppColors.emeraldSafe : AppColors.grainAmber;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: LiquidGlassCard(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        borderRadius: 22,
        fillColor: accent.withValues(alpha: 0.14),
        accentTint: accent,
        glowColor: accent,
        borderColor: accent.withValues(alpha: 0.45),
        onTap: onPressed,
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withValues(alpha: 0.38)),
              ),
              child: Icon(
                isSpeaking ? Icons.graphic_eq_rounded : Icons.mic_none_rounded,
                color: isSpeaking
                    ? AppColors.emeraldGlow
                    : AppColors.grainAmberLight,
                size: 23,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    isSpeaking
                        ? 'Speaking Live Status... (Tap to Stop)'
                        : 'Voice Status Summary',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  const Text(
                    'Speak stock, temperature, humidity & mold risk',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSpeaking ? Icons.stop_circle_outlined : Icons.volume_up_rounded,
              color: isSpeaking
                  ? AppColors.emeraldGlow
                  : AppColors.grainAmberLight,
              size: 22,
            ),
          ],
        ),
      ),
    );
  }
}
