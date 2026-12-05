import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Base Midnight Slate (`#090E1A`) scaffold layered with subtle radial ambient
/// glow orbs (`#F59E0B` @ 12% and `#10B981` @ 10%) behind frosted Liquid Glass cards.
class AmbientGlowScaffold extends StatelessWidget {
  const AmbientGlowScaffold({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.midnightSlate,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Top-left Warm Grain Amber (#F59E0B @ 12% opacity) radial ambient glow
          Positioned(
            top: -90,
            left: -80,
            child: IgnorePointer(
              child: Container(
                width: 340,
                height: 340,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.grainAmber.withValues(alpha: 0.12),
                      AppColors.grainAmber.withValues(alpha: 0.04),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Center-right Emerald/Cyan (#10B981 @ 10% opacity) radial ambient glow
          Positioned(
            top: 220,
            right: -95,
            child: IgnorePointer(
              child: Container(
                width: 360,
                height: 360,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.emeraldSafe.withValues(alpha: 0.10),
                      AppColors.emeraldSafe.withValues(alpha: 0.03),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ),
          // Subtle bottom-left Warm Amber secondary glow behind telemetry/CTA cards
          Positioned(
            bottom: -110,
            left: -60,
            child: IgnorePointer(
              child: Container(
                width: 300,
                height: 300,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      AppColors.grainAmber.withValues(alpha: 0.10),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          SafeArea(child: child),
        ],
      ),
    );
  }
}
