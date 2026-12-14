import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Mockup "Your journey progress" — dashed connector + glowing active nodes.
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
        Icons.local_shipping_outlined,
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Text(
              context.tr('dashboard.journeyProgress'),
              style: TextStyle(
                color: isDark ? AppColors.cream : AppColors.ink,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 6),
            const Icon(Icons.auto_awesome, size: 16, color: HomeV2Tokens.orange),
          ],
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 92,
          child: Stack(
            children: [
              Positioned(
                left: 28,
                right: 28,
                top: 22,
                child: CustomPaint(
                  size: const Size(double.infinity, 2),
                  painter: _DashedLinePainter(
                    color: isDark
                        ? const Color(0x44FFFFFF)
                        : const Color(0x33F97316),
                  ),
                ),
              ),
              Row(
                children: [
                  for (final s in stages) Expanded(child: _Node(stage: s)),
                ],
              ),
            ],
          ),
        ),
      ],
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

class _DashedLinePainter extends CustomPainter {
  _DashedLinePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 1), Offset(x + 5, 1), p);
      x += 10;
    }
  }

  @override
  bool shouldRepaint(covariant _DashedLinePainter oldDelegate) =>
      oldDelegate.color != color;
}

class _Node extends StatelessWidget {
  const _Node({required this.stage});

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
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.white,
              border: Border.all(
                color: on
                    ? stage.color
                    : (isDark ? const Color(0x33FFFFFF) : AppColors.border),
                width: on ? 2.5 : 1,
              ),
              boxShadow: on
                  ? [
                      BoxShadow(
                        color: stage.color.withValues(alpha: 0.45),
                        blurRadius: 14,
                        spreadRadius: 1,
                      ),
                    ]
                  : HomeV2Tokens.softShadow(isDark),
            ),
            child: Icon(
              stage.icon,
              size: 20,
              color: on
                  ? stage.color
                  : (isDark ? AppColors.onSidebarMuted : AppColors.muted),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            stage.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
              fontSize: 10,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
