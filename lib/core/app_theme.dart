import 'package:flutter/material.dart';

/// TrainerPlus renk paleti: koyu zemin, turuncu vurgu.
class AppColors {
  static const background = Color(0xFF0B0B0C);
  static const card = Color(0xFF1C1C1E);
  static const cardHigh = Color(0xFF2C2C2E);
  static const accent = Color(0xFFFF8A00);
  static const muted = Color(0xFF9A9AA0);
  static const divider = Color(0x1FFFFFFF);

  /// Yarı saydam turuncu tonlar (sabit değerler, sürüm farklarından etkilenmez).
  static const accentFaint = Color(0x2AFF8A00);
  static const accentSoft = Color(0x33FF8A00);
  static const glow = Color(0x40FF8A00);
  static const glowClear = Color(0x00FF8A00);
  static const glassFill = Color(0x33FFFFFF);
  static const glassFillStrong = Color(0x40FFFFFF);
}

ThemeData buildAppTheme() {
  final base = ColorScheme.fromSeed(
    seedColor: AppColors.accent,
    brightness: Brightness.dark,
  );
  final scheme = base.copyWith(
    primary: AppColors.accent,
    onPrimary: const Color(0xFF1A1000),
    primaryContainer: const Color(0xFF3D2500),
    onPrimaryContainer: const Color(0xFFFFDDB5),
    surface: AppColors.background,
    surfaceTint: Colors.transparent,
    surfaceContainerLowest: Colors.black,
    surfaceContainerLow: AppColors.card,
    surfaceContainer: AppColors.card,
    surfaceContainerHigh: AppColors.cardHigh,
    surfaceContainerHighest: AppColors.cardHigh,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.background,
  );
}
