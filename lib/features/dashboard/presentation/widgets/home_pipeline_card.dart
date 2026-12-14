import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_section_stagger.dart';

class PipelineStage {
  const PipelineStage({
    required this.label,
    required this.value,
    required this.path,
    required this.icon,
  });

  final String label;
  final int value;
  final String path;
  final IconData icon;
}

/// Today's pipeline — 5-stage stepper from existing KPI counts (no map SDK).
class HomePipelineCard extends StatelessWidget {
  const HomePipelineCard({super.key, required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stages = <PipelineStage>[
      PipelineStage(
        label: context.tr('dashboard.pipelineRequests'),
        value: snapshot.shipmentsOpen,
        path: '/shipments',
        icon: Icons.inbox_outlined,
      ),
      PipelineStage(
        label: context.tr('dashboard.pipelineQuotes'),
        value: snapshot.quotationsPending,
        path: '/quotations',
        icon: Icons.request_quote_outlined,
      ),
      PipelineStage(
        label: context.tr('dashboard.pipelineJobs'),
        value: snapshot.jobsActive,
        path: '/jobs',
        icon: Icons.work_outline_rounded,
      ),
      PipelineStage(
        label: context.tr('dashboard.pipelineOnRoad'),
        value: snapshot.tripsInTransit,
        path: '/trips',
        icon: Icons.local_shipping_outlined,
      ),
      PipelineStage(
        label: context.tr('dashboard.pipelineDone'),
        value: snapshot.jobsCompleted,
        path: '/jobs',
        icon: Icons.check_circle_outline_rounded,
      ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1819) : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
        ),
        boxShadow: isDark ? null : AppColors.cardShadow,
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('dashboard.pipelineTitle'),
              style: TextStyle(
                color: isDark ? AppColors.cream : AppColors.ink,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (var i = 0; i < stages.length; i++) ...[
                    if (i > 0)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(
                          start: 2,
                          end: 2,
                          bottom: 18,
                        ),
                        child: Icon(
                          Directionality.of(context) == TextDirection.rtl
                              ? Icons.chevron_left_rounded
                              : Icons.chevron_right_rounded,
                          size: 18,
                          color: isDark
                              ? AppColors.onSidebarMuted
                              : AppColors.muted,
                        ),
                      ),
                    _StageChip(stage: stages[i]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageChip extends StatelessWidget {
  const _StageChip({required this.stage});

  final PipelineStage stage;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final active = stage.value > 0;
    return HomePressScale(
      onTap: () => context.go(stage.path),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minWidth: 72, minHeight: 44),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: active
                ? AppColors.burgundy.withValues(alpha: isDark ? 0.28 : 0.08)
                : (isDark ? const Color(0xFF2A1C1F) : AppColors.surface),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active
                  ? AppColors.burgundy.withValues(alpha: 0.35)
                  : (isDark ? const Color(0x33FFFFFF) : AppColors.border),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  stage.icon,
                  size: 18,
                  color: active
                      ? (isDark ? AppColors.brandAmber : AppColors.burgundy)
                      : (isDark ? AppColors.onSidebarMuted : AppColors.muted),
                ),
                const SizedBox(height: 6),
                HomeCountUp(
                  value: stage.value,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  stage.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
