import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';

/// MoveX list/detail section card (soft shadow, radius 20).
class MoveSectionCard extends StatelessWidget {
  const MoveSectionCard({
    super.key,
    required this.child,
    this.title,
    this.trailing,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 16),
  });

  final Widget child;
  final String? title;
  final Widget? trailing;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: HomeV2Tokens.softShadow(isDark),
        border: Border.all(
          color: isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC),
        ),
      ),
      child: Padding(
        padding: padding,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (title != null) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title!,
                      style: TextStyle(
                        color: isDark ? AppColors.cream : AppColors.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (trailing != null) trailing!,
                ],
              ),
              const SizedBox(height: 12),
            ],
            child,
          ],
        ),
      ),
    );
  }
}

/// Label/value row for MoveX detail sections.
class MoveInfoRow extends StatelessWidget {
  const MoveInfoRow({
    super.key,
    required this.label,
    required this.value,
    this.icon,
  });

  final String label;
  final String value;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (icon != null) ...[
            Icon(
              icon,
              size: 18,
              color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: TextStyle(
                color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
                fontWeight: FontWeight.w600,
                height: 1.35,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            flex: 3,
            child: Text(
              value,
              style: TextStyle(
                color: isDark ? AppColors.cream : AppColors.ink,
                fontWeight: FontWeight.w700,
                height: 1.35,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
