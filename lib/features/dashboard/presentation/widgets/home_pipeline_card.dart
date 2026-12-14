import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Journey pipeline — connected stages from existing KPI counts.
class HomePipelineCard extends StatelessWidget {
  const HomePipelineCard({super.key, required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stages = <_Stage>[
      _Stage(
        context.tr('dashboard.pipelineRequests'),
        snapshot.shipmentsOpen,
        '/shipments',
        Icons.inbox_outlined,
        HomeV2Tokens.crimson,
      ),
      _Stage(
        context.tr('dashboard.pipelineQuotes'),
        snapshot.quotationsPending,
        '/quotations',
        Icons.request_quote_outlined,
        HomeV2Tokens.orange,
      ),
      _Stage(
        context.tr('dashboard.pipelineJobs'),
        snapshot.jobsActive,
        '/jobs',
        Icons.work_outline_rounded,
        HomeV2Tokens.brand,
      ),
      _Stage(
        context.tr('dashboard.pipelineOnRoad'),
        snapshot.tripsInTransit,
        '/trips',
        Icons.local_shipping_outlined,
        HomeV2Tokens.amber,
      ),
      _Stage(
        context.tr('dashboard.pipelineDone'),
        snapshot.jobsCompleted,
        '/jobs',
        Icons.check_circle_outline_rounded,
        HomeV2Tokens.success,
      ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
        ),
        boxShadow: HomeV2Tokens.softShadow(isDark),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    context.tr('dashboard.pipelineTitle'),
                    style: TextStyle(
                      color: isDark ? AppColors.cream : AppColors.ink,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                Icon(
                  Icons.route_outlined,
                  size: 18,
                  color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 108,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    children: [
                      Positioned(
                        left: 36,
                        right: 36,
                        top: 22,
                        child: CustomPaint(
                          size: Size(constraints.maxWidth - 72, 2),
                          painter: _JourneyLinePainter(
                            active: stages.map((s) => s.value > 0).toList(),
                            rtl: Directionality.of(context) ==
                                TextDirection.rtl,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          for (final stage in stages)
                            Expanded(child: _JourneyNode(stage: stage)),
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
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

class _JourneyLinePainter extends CustomPainter {
  _JourneyLinePainter({required this.active, required this.rtl});

  final List<bool> active;
  final bool rtl;

  @override
  void paint(Canvas canvas, Size size) {
    if (active.length < 2) return;
    final n = active.length;
    final paintTrack = Paint()
      ..color = const Color(0x33FFFFFF)
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    // Use muted track in light via alpha on ink
    paintTrack.color = const Color(0x221A1214);
    canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2), paintTrack);

    for (var i = 0; i < n - 1; i++) {
      if (!active[i] && !active[i + 1]) continue;
      final x0 = size.width * (i + 0.5) / n;
      final x1 = size.width * (i + 1.5) / n;
      final paint = Paint()
        ..shader = LinearGradient(
          colors: [
            HomeV2Tokens.orange.withValues(alpha: active[i] ? 0.9 : 0.25),
            HomeV2Tokens.amber.withValues(alpha: active[i + 1] ? 0.9 : 0.25),
          ],
        ).createShader(Rect.fromPoints(Offset(x0, 0), Offset(x1, size.height)))
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(
        Offset(rtl ? size.width - x0 : x0, size.height / 2),
        Offset(rtl ? size.width - x1 : x1, size.height / 2),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _JourneyLinePainter oldDelegate) =>
      oldDelegate.active != active || oldDelegate.rtl != rtl;
}

class _JourneyNode extends StatelessWidget {
  const _JourneyNode({required this.stage});

  final _Stage stage;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final on = stage.value > 0;
    return HomePressScale(
      onTap: () => context.go(stage.path),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: on
                  ? stage.color.withValues(alpha: isDark ? 0.35 : 0.14)
                  : (isDark ? const Color(0xFF2A2224) : AppColors.surface),
              border: Border.all(
                color: on
                    ? stage.color.withValues(alpha: 0.7)
                    : (isDark ? const Color(0x33FFFFFF) : AppColors.border),
                width: on ? 2 : 1,
              ),
              boxShadow: on && !isDark
                  ? [
                      BoxShadow(
                        color: stage.color.withValues(alpha: 0.25),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Icon(
              stage.icon,
              size: 18,
              color: on
                  ? stage.color
                  : (isDark ? AppColors.onSidebarMuted : AppColors.muted),
            ),
          ),
          const SizedBox(height: 8),
          HomeCountUp(
            value: stage.value,
            style: TextStyle(
              color: isDark ? AppColors.cream : AppColors.ink,
              fontSize: 15,
              fontWeight: FontWeight.w800,
              height: 1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            stage.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
