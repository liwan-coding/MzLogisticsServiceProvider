import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

/// Phone / narrow-handset breakpoint for native list treatments.
const double kPhoneBreakpoint = 600;

bool isPhoneLayout(BuildContext context) =>
    MediaQuery.sizeOf(context).width < kPhoneBreakpoint;

bool isPhoneWidth(double width) => width < kPhoneBreakpoint;

/// Grouped iOS/Android-style list shell used on phone widths.
class MobileGroupedShell extends StatelessWidget {
  const MobileGroupedShell({
    super.key,
    required this.children,
    this.dividerIndent = 58,
  });

  final List<Widget> children;
  final double dividerIndent;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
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
