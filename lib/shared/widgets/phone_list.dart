import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Phone / narrow-handset breakpoint for native list treatments.
const double kPhoneBreakpoint = 600;

bool isPhoneLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width < kPhoneBreakpoint;

bool isPhoneWidth(double width) => width < kPhoneBreakpoint;

/// Grouped iOS/Android-style inset list: one shell, hairline dividers, no card gaps.
class MobileGroupedShell extends StatelessWidget {
  const MobileGroupedShell({
    super.key,
    required this.children,
    this.dividerIndent = 52,
  });

  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0)
                Divider(
                  height: 1,
                  thickness: 1,
                  indent: dividerIndent,
                  endIndent: 12,
                  color: AppColors.border,
                ),
              children[i],
            ],
          ],
        ),
      ),
    );
  }
}

IconData phoneChevronOf(BuildContext context) =>
    Directionality.of(context) == TextDirection.rtl
        ? Icons.chevron_left
        : Icons.chevron_right;

/// Compact text-button theme for row-trailing actions on phone lists.
ThemeData phoneQuietActionTheme(BuildContext context) {
  final base = Theme.of(context);
  return base.copyWith(
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.teal800,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
        minimumSize: const Size(0, 28),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
        textStyle: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          height: 1.1,
        ),
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        foregroundColor: AppColors.teal800,
        minimumSize: const Size(32, 32),
        padding: const EdgeInsets.all(4),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.compact,
      ),
    ),
  );
}
