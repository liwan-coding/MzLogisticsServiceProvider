import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Shown when all Home operational counts are zero and there are no live trips.
class DashboardEmptyState extends StatelessWidget {
  const DashboardEmptyState({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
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

/// Shimmer skeleton while Home reloads (avoid flashing zeros).
class HomeDashboardSkeleton extends StatefulWidget {
  const HomeDashboardSkeleton({super.key});

  @override
  State<HomeDashboardSkeleton> createState() => _HomeDashboardSkeletonState();
}

class _HomeDashboardSkeletonState extends State<HomeDashboardSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (homeReduceMotion(context)) {
      _controller.stop();
      _controller.value = 0.35;
    } else if (!_controller.isAnimating) {
      _controller.repeat();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final base = isDark ? HomeV2Tokens.cardDarkElevated : const Color(0xFFE8EAED);
    final highlight =
        isDark ? const Color(0xFF3A2A2E) : const Color(0xFFF5F6F8);

    Widget bone({double h = 16, double? w, double r = 10}) {
      return AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(r),
              gradient: LinearGradient(
                begin: Alignment(-1 + 2 * _controller.value, 0),
                end: Alignment(1 + 2 * _controller.value, 0),
                colors: [base, highlight, base],
              ),
            ),
            child: SizedBox(height: h, width: w ?? double.infinity),
          );
        },
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        bone(h: 120, r: 18),
        const SizedBox(height: 14),
        bone(h: 14, w: 140),
        const SizedBox(height: 10),
        bone(h: 88, r: 14),
        const SizedBox(height: 14),
        Row(
          children: [
            for (var i = 0; i < 4; i++) ...[
              if (i > 0) const SizedBox(width: 8),
              Expanded(child: bone(h: 72, r: 14)),
            ],
          ],
        ),
        const SizedBox(height: 14),
        bone(h: 100, r: 16),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: bone(h: 88, r: 14)),
            const SizedBox(width: 10),
            Expanded(child: bone(h: 88, r: 14)),
          ],
        ),
      ],
    );
  }
}
