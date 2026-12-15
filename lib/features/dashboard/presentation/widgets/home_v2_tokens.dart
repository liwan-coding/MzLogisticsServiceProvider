import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

/// Home v2 premium palette (brief) aligned to MoveX burgundy/amber.
abstract final class HomeV2Tokens {
  static const Color crimson = Color(0xFF9B1C1C);
  static const Color crimsonDeep = Color(0xFF7F1D1D);
  static const Color orange = Color(0xFFF97316);
  static const Color amber = Color(0xFFF59E0B);
  static const Color success = Color(0xFF16A34A);

  /// Prefer MoveX brand where tokens overlap.
  static const Color brand = AppColors.burgundy;
  static const Color brandDeep = AppColors.burgundyDeep;
  static const Color brandAmber = AppColors.brandAmber;

  static const Color canvasLight = Color(0xFFFFFFFF);
  static const Color canvasDark = Color(0xFF121014);
  static const Color cardDark = Color(0xFF1C1819);
  static const Color cardDarkElevated = Color(0xFF262022);

  static const LinearGradient meshHero = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [
      crimsonDeep,
      brand,
      AppColors.burgundyMid,
      orange,
      amber,
    ],
    stops: [0.0, 0.28, 0.48, 0.72, 1.0],
  );

  static List<BoxShadow> softShadow(bool dark) => dark
      ? const []
      : const [
          BoxShadow(
            color: Color(0x180F172A),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ];
}
