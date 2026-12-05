import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';

/// Industrial Dark Mode ThemeData configured for SiloSense Liquid Glass surfaces.
class AppTheme {
  const AppTheme._();

  static ThemeData get darkTheme {
    const colorScheme = ColorScheme.dark(
      primary: AppColors.grainAmber,
      onPrimary: Color(0xFF2A1700),
      secondary: AppColors.emeraldSafe,
      onSecondary: Color(0xFF002113),
      error: AppColors.crimsonCritical,
      onError: Colors.white,
      surface: AppColors.midnightSlate,
      onSurface: AppColors.textPrimary,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AppColors.midnightSlate,
      colorScheme: colorScheme,
      splashFactory: InkRipple.splashFactory,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          statusBarBrightness: Brightness.dark,
          systemNavigationBarColor: AppColors.midnightSlate,
          systemNavigationBarIconBrightness: Brightness.light,
        ),
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: AppColors.grainAmber,
        inactiveTrackColor: Colors.white.withValues(alpha: 0.14),
        thumbColor: AppColors.grainAmber,
        overlayColor: AppColors.grainAmber.withValues(alpha: 0.22),
        trackHeight: 6.0,
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10.0),
      ),
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          fontSize: 44,
          fontWeight: FontWeight.w800,
          letterSpacing: -1.2,
          color: AppColors.textPrimary,
        ),
        headlineMedium: TextStyle(
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.5,
          color: AppColors.textPrimary,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.2,
          color: AppColors.textPrimary,
        ),
        bodyMedium: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          height: 1.4,
          color: AppColors.textPrimary,
        ),
        labelSmall: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.9,
          color: AppColors.textSecondary,
        ),
      ),
    );
  }
}
