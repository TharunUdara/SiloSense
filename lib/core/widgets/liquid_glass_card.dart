import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Reusable Liquid Glass (Glassmorphism) container matching the approved Stitch UI.
///
/// Uses a `BackdropFilter` (`sigmaX: 16, sigmaY: 16`), a `6%` translucent white base
/// fill, an inner top-left specular highlight gradient, and a crisp `1px` translucent
/// glass border (`15%` white by default).
class LiquidGlassCard extends StatelessWidget {
  const LiquidGlassCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 24.0,
    this.blurSigma = 16.0,
    this.fillColor,
    this.borderColor,
    this.glowColor,
    this.accentTint,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final double blurSigma;
  final Color? fillColor;
  final Color? borderColor;
  final Color? glowColor;
  final Color? accentTint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(borderRadius);
    final effectiveFill = fillColor ?? Colors.white.withValues(alpha: 0.06);
    final effectiveBorder = borderColor ?? Colors.white.withValues(alpha: 0.15);

    Widget glassBody = Container(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
          if (glowColor != null)
            BoxShadow(
              color: glowColor!.withValues(alpha: 0.18),
              blurRadius: 24,
              spreadRadius: 1,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            padding: padding,
            decoration: BoxDecoration(
              color: effectiveFill,
              borderRadius: radius,
              border: Border.all(color: effectiveBorder, width: 1.0),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (accentTint ?? Colors.white).withValues(
                    alpha: accentTint != null ? 0.16 : 0.12,
                  ),
                  Colors.white.withValues(alpha: 0.04),
                  Colors.white.withValues(alpha: 0.02),
                ],
                stops: const [0.0, 0.42, 1.0],
              ),
            ),
            child: child,
          ),
        ),
      ),
    );

    if (onTap != null) {
      glassBody = Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          splashColor: (accentTint ?? Colors.white).withValues(alpha: 0.10),
          highlightColor: Colors.white.withValues(alpha: 0.04),
          child: glassBody,
        ),
      );
    }

    return glassBody;
  }
}
