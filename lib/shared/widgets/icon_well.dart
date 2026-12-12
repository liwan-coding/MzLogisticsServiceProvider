import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/page_visuals.dart';

enum IconWellSize { sm, md, lg }

class IconWell extends StatelessWidget {
  const IconWell({
    super.key,
    required this.icon,
    this.tone = IconTone.muted,
    this.size = IconWellSize.md,
    /// Neutral cream chip + ink icon. Default on — avoids rainbow pastel chrome.
    this.quiet = true,
  });

  final IconData icon;
  final IconTone tone;
  final IconWellSize size;
  final bool quiet;

  double get _box => switch (size) {
        IconWellSize.sm => 32,
        IconWellSize.md => 40,
        IconWellSize.lg => 48,
      };

  double get _icon => switch (size) {
        IconWellSize.sm => 18,
        IconWellSize.md => 20,
        IconWellSize.lg => 24,
      };

  @override
  Widget build(BuildContext context) {
    return Container(
      width: _box,
      height: _box,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: quiet ? AppColors.chipBg : tone.background,
        borderRadius: BorderRadius.circular(quiet ? 8 : 10),
      ),
      child: Icon(
        icon,
        size: _icon,
        color: quiet ? AppColors.inkGray : tone.foreground,
      ),
    );
  }
}

class BrandMark extends StatelessWidget {
  const BrandMark({
    super.key,
    this.size = 36,
    this.onDark = false,
    this.wordmark = false,
  });

  final double size;
  /// Light wordmark for charcoal/burgundy panels.
  final bool onDark;
  /// Full “moveX” wordmark instead of compact X mark.
  final bool wordmark;

  static const lightWordmark = 'assets/brand/movex-wordmark-light-320.png';
  static const darkWordmark = 'assets/brand/movex-wordmark-dark-320.png';
  static const lightMark = 'assets/brand/movex-mark-x-light.png';

  /// Full lockup aspect (move + X + tagline). Light/dark masters differ slightly.
  static const double lightWordmarkAspect = 320 / 96;
  static const double darkWordmarkAspect = 320 / 92;

  @override
  Widget build(BuildContext context) {
    if (wordmark) {
      final asset = onDark ? lightWordmark : darkWordmark;
      final aspect = onDark ? lightWordmarkAspect : darkWordmarkAspect;
      // Reserve full wordmark width so BoxFit/parents cannot crop the X.
      final height = size;
      final width = size * aspect;
      return SizedBox(
        width: width,
        height: height,
        child: Image.asset(
          asset,
          width: width,
          height: height,
          fit: BoxFit.contain,
          alignment: Alignment.center,
          filterQuality: FilterQuality.high,
          gaplessPlayback: true,
          semanticLabel: 'moveX',
        ),
      );
    }

    // Compact mark: amber/burgundy chip with official X.
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: onDark ? Colors.transparent : AppColors.burgundy,
        borderRadius: BorderRadius.circular(size * 0.28),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: EdgeInsets.all(size * 0.12),
        child: Image.asset(
          lightMark,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          semanticLabel: 'moveX',
        ),
      ),
    );
  }
}
