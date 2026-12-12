import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/page_visuals.dart';

enum IconWellSize { sm, md, lg }

class IconWell extends StatelessWidget {
  const IconWell({
    super.key,
    required this.icon,
    this.tone = IconTone.teal,
    this.size = IconWellSize.md,
  });

  final IconData icon;
  final IconTone tone;
  final IconWellSize size;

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
        color: tone.background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(icon, size: _icon, color: tone.foreground),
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

  @override
  Widget build(BuildContext context) {
    if (wordmark) {
      final asset = onDark ? lightWordmark : darkWordmark;
      // Wide wordmark: height drives scale; width follows aspect (~3.3:1).
      return Image.asset(
        asset,
        height: size,
        fit: BoxFit.contain,
        alignment: AlignmentDirectional.centerStart,
        filterQuality: FilterQuality.high,
        semanticLabel: 'moveX',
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
        boxShadow: onDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x339D1C20),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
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
