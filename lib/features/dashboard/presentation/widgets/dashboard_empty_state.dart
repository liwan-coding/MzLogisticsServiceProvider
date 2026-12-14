import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

/// Shown when all Home operational counts are zero — map + quick actions stay above.
class DashboardEmptyState extends StatelessWidget {
  const DashboardEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E1819) : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
          child: Column(
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 36,
                color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
              ),
              const SizedBox(height: 12),
              Text(
                context.tr('dashboard.emptyTitle'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? AppColors.cream : AppColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                context.tr('dashboard.emptyBody'),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Skeleton placeholders while Home reloads (avoid flashing zeros).
class HomeDashboardSkeleton extends StatelessWidget {
  const HomeDashboardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bone = isDark ? const Color(0xFF2A1C1F) : const Color(0xFFE8EAED);
    Widget block({double h = 16, double? w, double r = 10}) => DecoratedBox(
          decoration: BoxDecoration(
            color: bone,
            borderRadius: BorderRadius.circular(r),
          ),
          child: SizedBox(height: h, width: w ?? double.infinity),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        block(h: 88, r: 18),
        const SizedBox(height: 14),
        block(h: 200, r: 18),
        const SizedBox(height: 14),
        block(h: 14, w: 120),
        const SizedBox(height: 10),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 10),
              Expanded(child: block(h: 72, r: 14)),
            ],
          ],
        ),
        const SizedBox(height: 14),
        block(h: 120, r: 16),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: block(h: 96, r: 16)),
            const SizedBox(width: 10),
            Expanded(child: block(h: 96, r: 16)),
          ],
        ),
      ],
    );
  }
}
