import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_live_strip.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Work pipeline — five live count circles from [DashboardSnapshot] aggregates.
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

  /// Brand red→orange across stages 0–3; Done stays green.
  static const List<Color> _stageColors = [
    Color(0xFF9B1C1C), // Requests
    Color(0xFFC2410C), // Quotes
    Color(0xFFEA580C), // Jobs
    Color(0xFFF97316), // On the road
    Color(0xFF16A34A), // Done
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stages = <_Stage>[
      _Stage(
        label: context.tr('dashboard.pipelineRequests'),
        value: snapshot.shipmentsOpen,
        path: '/shipments',
        color: _stageColors[0],
        needsAction: false,
      ),
      _Stage(
        label: context.tr('dashboard.pipelineQuotes'),
        value: snapshot.quotationsPending,
        path: '/quotations',
        color: _stageColors[1],
        needsAction: true,
      ),
      _Stage(
        label: context.tr('dashboard.pipelineJobs'),
        value: snapshot.jobsActive,
        path: '/jobs',
        color: _stageColors[2],
        needsAction: false,
      ),
      _Stage(
        label: context.tr('dashboard.pipelineOnRoad'),
        value: snapshot.tripsInTransit,
        path: '/trips',
        color: _stageColors[3],
        needsAction: false,
      ),
      _Stage(
        label: context.tr('dashboard.pipelineDone'),
        value: snapshot.jobsCompleted,
        path: '/jobs',
        color: _stageColors[4],
        needsAction: false,
      ),
    ];

    Widget stepper = Stack(
      children: [
        Positioned(
          left: 28,
          right: 28,
          top: 23,
          child: CustomPaint(
            size: const Size(double.infinity, 2),
            painter: _ConnectorPainter(
              color: isDark
                  ? const Color(0x33FFFFFF)
                  : const Color(0x40F97316),
            ),
          ),
        ),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final stage in stages)
              Expanded(child: _CountNode(stage: stage)),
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
              context.tr('dashboard.workPipeline'),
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
  const _Stage({
    required this.label,
    required this.value,
    required this.path,
    required this.color,
    required this.needsAction,
  });

  final String label;
  final int value;
  final String path;
  final Color color;
  final bool needsAction;
}

class _ConnectorPainter extends CustomPainter {
  _ConnectorPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..strokeCap = StrokeCap.round;
    var x = 0.0;
    while (x < size.width) {
      final end = (x + 5).clamp(0.0, size.width);
      canvas.drawLine(Offset(x, 1), Offset(end, 1), paint);
      x += 10;
    }
  }

  @override
  bool shouldRepaint(covariant _ConnectorPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _CountNode extends StatelessWidget {
  const _CountNode({required this.stage});

  final _Stage stage;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final active = stage.value > 0;
    final outline = isDark ? const Color(0x33FFFFFF) : const Color(0xFFE5DFD8);
    final muted = isDark ? AppColors.onSidebarMuted : AppColors.muted;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => context.go(stage.path),
        borderRadius: BorderRadius.circular(16),
        hoverColor: stage.color.withValues(alpha: 0.08),
        splashColor: stage.color.withValues(alpha: 0.14),
        mouseCursor: SystemMouseCursors.click,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
          child: Column(
            children: [
              SizedBox(
                width: 48,
                height: 48,
                child: Stack(
                  clipBehavior: Clip.none,
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: homeReduceMotion(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 220),
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: active ? stage.color : (isDark
                            ? HomeV2Tokens.cardDark
                            : AppColors.white),
                        border: Border.all(
                          color: active ? stage.color : outline,
                          width: active ? 0 : 1.5,
                        ),
                        boxShadow: active
                            ? [
                                BoxShadow(
                                  color: stage.color.withValues(alpha: 0.32),
                                  blurRadius: 12,
                                  offset: const Offset(0, 4),
                                ),
                              ]
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: HomeCountUp(
                        value: stage.value,
                        style: TextStyle(
                          color: active ? AppColors.white : muted,
                          fontWeight: FontWeight.w900,
                          fontSize: stage.value >= 100 ? 13 : 16,
                          height: 1,
                        ),
                      ),
                    ),
                    if (stage.needsAction && active)
                      const Positioned(
                        top: -1,
                        right: -1,
                        child: _ActionPulseDot(),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                stage.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: active
                      ? (isDark ? AppColors.cream : AppColors.ink)
                      : (isDark ? AppColors.onSidebarMuted : AppColors.inkGray),
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActionPulseDot extends StatefulWidget {
  const _ActionPulseDot();

  @override
  State<_ActionPulseDot> createState() => _ActionPulseDotState();
}

class _ActionPulseDotState extends State<_ActionPulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (homeReduceMotion(context)) {
      _c.stop();
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (homeReduceMotion(context)) {
      return Container(
        width: 10,
        height: 10,
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          color: HomeV2Tokens.amber,
        ),
      );
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = 0.55 + (_c.value * 0.45);
        return Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: HomeV2Tokens.amber.withValues(alpha: t),
            boxShadow: [
              BoxShadow(
                color: HomeV2Tokens.amber.withValues(alpha: 0.4 * _c.value),
                blurRadius: 6,
                spreadRadius: 0.5,
              ),
            ],
          ),
        );
      },
    );
  }
}
