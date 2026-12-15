import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_live_strip.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

enum _StepKind { upcoming, current, completed }

/// Journey progress — only one current step; prior completed; future muted.
class HomePipelineCard extends StatelessWidget {
  const HomePipelineCard({
    super.key,
    required this.snapshot,
    /// Wrap in elevated card; optionally pin live strip at bottom.
    this.asCard = false,
    this.activeTrips,
    this.stepperMaxWidth,
    /// Fill equal-height row cell (desktop); live strip pins to bottom.
    this.expand = false,
  });

  final DashboardSnapshot snapshot;
  final bool asCard;
  final int? activeTrips;
  final double? stepperMaxWidth;
  final bool expand;

  /// Furthest in-progress stage: On the road > Jobs > Quotes > Requests > Done.
  int _currentIndex(List<_Stage> stages) {
    // Prefer live movement, then active jobs, then quotes, then requests.
    if (snapshot.tripsInTransit > 0) return 3;
    if (snapshot.jobsActive > 0) return 2;
    if (snapshot.quotationsPending > 0) return 1;
    if (snapshot.shipmentsOpen > 0) return 0;
    if (snapshot.jobsCompleted > 0) return 4;
    return -1; // nothing active
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stages = <_Stage>[
      _Stage(
        context.tr('dashboard.pipelineRequests'),
        snapshot.shipmentsOpen,
        '/shipments',
        Icons.assignment_outlined,
        HomeV2Tokens.crimson,
      ),
      _Stage(
        context.tr('dashboard.pipelineQuotes'),
        snapshot.quotationsPending,
        '/quotations',
        Icons.description_outlined,
        HomeV2Tokens.orange,
      ),
      _Stage(
        context.tr('dashboard.pipelineJobs'),
        snapshot.jobsActive,
        '/jobs',
        Icons.work_outline_rounded,
        HomeV2Tokens.orange,
      ),
      _Stage(
        context.tr('dashboard.pipelineOnRoad'),
        snapshot.tripsInTransit,
        '/trips',
        Icons.local_shipping_rounded,
        HomeV2Tokens.orange,
      ),
      _Stage(
        context.tr('dashboard.pipelineDone'),
        snapshot.jobsCompleted,
        '/jobs',
        Icons.check_rounded,
        HomeV2Tokens.success,
      ),
    ];
    final current = _currentIndex(stages);

    Widget stepper = Stack(
      children: [
        Positioned(
          left: 28,
          right: 28,
          top: 23,
          child: CustomPaint(
            size: const Size(double.infinity, 2),
            painter: _DashedLinePainter(
              color: isDark
                  ? const Color(0x33FFFFFF)
                  : const Color(0x40F97316),
              progressTo: current < 0
                  ? 0
                  : (current / (stages.length - 1)).clamp(0.0, 1.0),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < stages.length; i++)
              Expanded(
                child: _Node(
                  stage: stages[i],
                  kind: current < 0
                      ? _StepKind.upcoming
                      : (i < current
                          ? _StepKind.completed
                          : (i == current
                              ? _StepKind.current
                              : _StepKind.upcoming)),
                ),
              ),
          ],
        ),
      ],
    );

    if (stepperMaxWidth != null) {
      stepper = Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: stepperMaxWidth!),
          child: stepper,
        ),
      );
    }

    final column = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              context.tr('dashboard.journeyProgress'),
              style: TextStyle(
                color: isDark ? AppColors.cream : AppColors.ink,
                fontSize: expand ? 18 : 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.auto_awesome, size: 16, color: HomeV2Tokens.orange),
          ],
        ),
        const SizedBox(height: 14),
        // Height follows nodes (no fixed 132) so “Current” → next section gap
        // is exactly the SizedBox between sections in dashboard_screen.
        stepper,
        if (asCard && activeTrips != null) ...[
          if (expand) const Spacer() else const SizedBox(height: 20),
          if (expand) const SizedBox(height: 16),
          HomeLiveStrip(activeTrips: activeTrips!),
        ],
      ],
    );

    if (!asCard) return column;

    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: HomeV2Tokens.softShadow(isDark),
        border: Border.all(
          color: isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
        child: column,
      ),
    );

    return expand ? SizedBox.expand(child: card) : card;
  }
}

class _Stage {
  const _Stage(this.label, this.value, this.path, this.icon, this.color);
  final String label;
  final int value;
  final String path;
  final IconData icon;
  final Color color;
}

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter({required this.color, required this.progressTo});
  final Color color;
  final double progressTo;

  @override
  void paint(Canvas canvas, Size size) {
    final muted = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    final hot = Paint()
      ..color = HomeV2Tokens.orange
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    var x = 0.0;
    final cut = size.width * progressTo;
    while (x < size.width) {
      final end = (x + 5).clamp(0.0, size.width);
      canvas.drawLine(
        Offset(x, 1),
        Offset(end, 1),
        x + 2.5 <= cut ? hot : muted,
      );
      x += 10;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.progressTo != progressTo;
}

class _Node extends StatelessWidget {
  const _Node({required this.stage, required this.kind});

  final _Stage stage;
  final _StepKind kind;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCurrent = kind == _StepKind.current;
    final isDone = kind == _StepKind.completed;

    final Color ring;
    final Color iconColor;
    final Color fill;
    if (isCurrent) {
      ring = stage.color;
      iconColor = AppColors.white;
      fill = stage.color;
    } else if (isDone) {
      ring = HomeV2Tokens.success.withValues(alpha: 0.7);
      iconColor = HomeV2Tokens.success;
      fill = isDark ? const Color(0xFF1A2A1E) : const Color(0xFFE8F5EC);
    } else {
      ring = isDark ? const Color(0x33FFFFFF) : const Color(0xFFE5DFD8);
      iconColor = isDark ? AppColors.onSidebarMuted : AppColors.muted;
      fill = isDark ? HomeV2Tokens.cardDark : AppColors.white;
    }

    return HomePressScale(
      onTap: () => context.go(stage.path),
      child: Column(
        children: [
          Container(
            width: isCurrent ? 48 : 44,
            height: isCurrent ? 48 : 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: fill,
              border: Border.all(color: ring, width: isCurrent ? 0 : 1.5),
              boxShadow: isCurrent
                  ? [
                      BoxShadow(
                        color: stage.color.withValues(alpha: 0.45),
                        blurRadius: 16,
                        spreadRadius: 1,
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              isDone ? Icons.check_rounded : stage.icon,
              size: isCurrent ? 22 : 18,
              color: iconColor,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            stage.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isCurrent
                  ? (isDark ? AppColors.cream : AppColors.ink)
                  : (isDark ? AppColors.onSidebarMuted : AppColors.inkGray),
              fontSize: isCurrent ? 11 : 10,
              fontWeight: isCurrent ? FontWeight.w800 : FontWeight.w600,
            ),
          ),
          if (isCurrent) ...[
            const SizedBox(height: 7),
            DecoratedBox(
              decoration: BoxDecoration(
                color: HomeV2Tokens.orange.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                child: Text(
                  context.tr('dashboard.journeyCurrent'),
                  style: const TextStyle(
                    color: HomeV2Tokens.orange,
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
