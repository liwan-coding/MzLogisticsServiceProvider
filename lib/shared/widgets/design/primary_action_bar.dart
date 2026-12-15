import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import 'gradient_header.dart';

/// Sticky bottom action strip for detail screens (Assign / Quote / etc.).
class PrimaryActionBar extends StatelessWidget {
  const PrimaryActionBar({
    super.key,
    required this.child,
    this.visible = true,
  });

  final Widget child;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bottom = FloatingNavMetrics.contentBottomPadding(context);
    return Material(
      color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
      elevation: 8,
      shadowColor: const Color(0x330F172A),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, 12, 16, bottom > 24 ? 12 : bottom),
        child: SafeArea(
          top: false,
          // Nav clearance is in FloatingNavMetrics; avoid double-counting.
          minimum: EdgeInsets.only(bottom: bottom > 40 ? 0 : 8),
          child: child,
        ),
      ),
    );
  }
}

class PrimaryActionButton extends StatelessWidget {
  const PrimaryActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.amber = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool amber;

  @override
  Widget build(BuildContext context) {
    final bg = amber ? HomeV2Tokens.amber : HomeV2Tokens.brand;
    final fg = amber ? AppColors.ink : AppColors.white;
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: FilledButton.icon(
        onPressed: onPressed,
        icon: icon != null
            ? Icon(icon, size: 20, color: fg)
            : const SizedBox.shrink(),
        label: Text(
          label,
          style: TextStyle(
            color: fg,
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
        style: FilledButton.styleFrom(
          backgroundColor: bg,
          disabledBackgroundColor: bg.withValues(alpha: 0.4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
    );
  }
}
