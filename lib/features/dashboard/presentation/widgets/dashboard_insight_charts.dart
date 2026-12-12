import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import '../../../../shared/samples/sample_data.dart';
import 'dashboard_kpi.dart';

/// Shipment requests (gauge + tick bars) and projects (jobs bars).
/// Built from existing [DashboardSnapshot] / sample projects only — no new APIs.
class DashboardInsightCharts extends StatelessWidget {
  const DashboardInsightCharts({
    super.key,
    required this.snapshot,
    required this.isArabic,
    this.usingSamples = true,
  });

  final DashboardSnapshot snapshot;
  final bool isArabic;
  final bool usingSamples;

  @override
  Widget build(BuildContext context) {
    return ResponsiveInsightSplit(
      primary: _ShipmentRequestsCard(
        snapshot: snapshot,
        isArabic: isArabic,
      ),
      secondary: _ProjectsCard(
        snapshot: snapshot,
        isArabic: isArabic,
        usingSamples: usingSamples,
      ),
    );
  }
}

/// Local split so we don't force equalHeight on the shared ResponsiveSplit.
class ResponsiveInsightSplit extends StatelessWidget {
  const ResponsiveInsightSplit({
    super.key,
    required this.primary,
    required this.secondary,
  });

  final Widget primary;
  final Widget secondary;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 900) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              primary,
              const SizedBox(height: 12),
              secondary,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 6, child: primary),
            const SizedBox(width: 12),
            Expanded(flex: 5, child: secondary),
          ],
        );
      },
    );
  }
}

class _ShipmentRequestsCard extends StatelessWidget {
  const _ShipmentRequestsCard({
    required this.snapshot,
    required this.isArabic,
  });

  final DashboardSnapshot snapshot;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    // Open vs handled from existing shipment request totals.
    final total = math.max(snapshot.shipmentsTotal, 1);
    final open = snapshot.shipmentsOpen.clamp(0, total);
    final handled = (total - open).clamp(0, total);
    final rate = handled / total;
    final pct = (rate * 100).round();
    // Sample week-over-week lift for the gauge caption.
    const deltaPct = 8;

    return DecoratedBox(
      decoration: dashboardPanelDecoration,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isArabic ? 'طلبات الشحن' : 'Shipment requests',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      height: 1.3,
                    ),
                  ),
                ),
                _PeriodPill(label: isArabic ? 'أسبوعي' : 'Weekly'),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 148,
              child: Row(
                children: [
                  Expanded(
                    flex: 5,
                    child: _SuccessGauge(
                      rate: rate,
                      percentLabel: '$pct%',
                      deltaLabel: '+$deltaPct%',
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 6,
                    child: _SuccessTickBars(rate: rate),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _LegendDot(
                  color: AppColors.burgundy,
                  label: isArabic ? 'مكتمل $handled' : 'Handled $handled',
                ),
                const SizedBox(width: 18),
                _LegendDot(
                  color: AppColors.border,
                  label: isArabic ? 'مفتوح $open' : 'Open $open',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProjectBar {
  const _ProjectBar({required this.label, required this.jobs});

  final String label;
  final int jobs;
}

class _ProjectsCard extends StatelessWidget {
  const _ProjectsCard({
    required this.snapshot,
    required this.isArabic,
    required this.usingSamples,
  });

  final DashboardSnapshot snapshot;
  final bool isArabic;
  final bool usingSamples;

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    final maxJobs =
        rows.map((r) => r.jobs).fold<int>(1, (a, b) => a > b ? a : b);
    final peakIndex = rows.indexWhere((r) => r.jobs == maxJobs);

    return DecoratedBox(
      decoration: dashboardPanelDecoration,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isArabic ? 'المشاريع' : 'Projects',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      height: 1.3,
                    ),
                  ),
                ),
                _PeriodPill(
                  label: isArabic ? 'نشط' : 'Active',
                ),
              ],
            ),
            const SizedBox(height: 16),
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) const SizedBox(height: 10),
              _CapacityRow(
                label: rows[i].label,
                labelWidth: 78,
                factor: rows[i].jobs / maxJobs,
                showTip: i == peakIndex,
                tipLabel: isArabic
                    ? '${rows[i].jobs} وظائف'
                    : '${rows[i].jobs} jobs',
              ),
            ],
            const SizedBox(height: 14),
            Row(
              children: [
                _LegendDot(
                  color: AppColors.burgundy,
                  label: isArabic ? 'وظائف' : 'Jobs',
                ),
                const Spacer(),
                _LegendDot(
                  color: AppColors.border,
                  label: isArabic ? 'متبقي' : 'Remaining',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  List<_ProjectBar> _rows() {
    if (usingSamples) {
      final projects = sampleProjects();
      return [
        for (final p in projects)
          _ProjectBar(
            label: isArabic
                ? _shortAr(p.nameAr)
                : _shortEn(p.nameEn),
            jobs: p.jobsCount,
          ),
      ];
    }
    // Live snapshot has no project list — use job KPIs as workload bars.
    return [
      _ProjectBar(
        label: isArabic ? 'نشط' : 'Active',
        jobs: snapshot.jobsActive,
      ),
      _ProjectBar(
        label: isArabic ? 'إرسال' : 'Dispatch',
        jobs: snapshot.jobsPendingDispatch,
      ),
      _ProjectBar(
        label: isArabic ? 'مكتمل' : 'Done',
        jobs: snapshot.jobsCompleted,
      ),
    ];
  }

  static String _shortEn(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return name;
    return parts.first;
  }

  static String _shortAr(String name) {
    final trimmed = name.trim();
    if (trimmed.length <= 10) return trimmed;
    return trimmed.substring(0, 10);
  }
}

class _PeriodPill extends StatelessWidget {
  const _PeriodPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.inkGray,
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.inkGray,
            fontSize: 12,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SuccessGauge extends StatelessWidget {
  const _SuccessGauge({
    required this.rate,
    required this.percentLabel,
    required this.deltaLabel,
  });

  final double rate;
  final String percentLabel;
  final String deltaLabel;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GaugePainter(rate: rate.clamp(0.0, 1.0)),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.only(top: 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                percentLabel,
                style: const TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                  height: 1.1,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                deltaLabel,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: AppColors.success,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GaugePainter extends CustomPainter {
  _GaugePainter({required this.rate});

  final double rate;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = 14.0;
    final radius =
        math.min(size.width / 2, size.height * 0.92) - stroke / 2;
    final center = Offset(size.width / 2, size.height * 0.92);
    final rect = Rect.fromCircle(center: center, radius: radius);
    const start = math.pi;
    const sweep = math.pi;

    final track = Paint()
      ..color = AppColors.chipBg
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final fill = Paint()
      ..color = AppColors.burgundy
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(rect, start, sweep, false, track);
    if (rate > 0) {
      canvas.drawArc(rect, start, sweep * rate, false, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _GaugePainter oldDelegate) =>
      oldDelegate.rate != rate;
}

class _SuccessTickBars extends StatelessWidget {
  const _SuccessTickBars({required this.rate});

  final double rate;

  static const _count = 24;

  @override
  Widget build(BuildContext context) {
    final successTicks =
        (rate * _count).round().clamp(0, _count);
    // Varied heights for a natural sparkline silhouette.
    const heights = <double>[
      0.35, 0.48, 0.42, 0.62, 0.55, 0.70, 0.58, 0.78, 0.65, 0.82, 0.74, 0.90,
      0.68, 0.85, 0.72, 0.95, 0.55, 0.48, 0.60, 0.42, 0.50, 0.38, 0.45, 0.32,
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        return Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: constraints.maxHeight * 0.92,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < _count; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: FractionallySizedBox(
                      heightFactor: heights[i],
                      alignment: Alignment.bottomCenter,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: i < successTicks
                              ? AppColors.burgundy
                              : AppColors.chipBg,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CapacityRow extends StatelessWidget {
  const _CapacityRow({
    required this.label,
    required this.factor,
    required this.showTip,
    required this.tipLabel,
    this.labelWidth = 36,
  });

  final String label;
  final double labelWidth;
  final double factor;
  final bool showTip;
  final String tipLabel;

  @override
  Widget build(BuildContext context) {
    final pct = (factor.clamp(0.0, 1.0) * 100).round();
    return Row(
      children: [
        SizedBox(
          width: labelWidth,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.inkGray,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: SizedBox(
            height: 22,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.centerLeft,
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: AppColors.chipBg,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const SizedBox.expand(),
                ),
                FractionallySizedBox(
                  widthFactor: factor.clamp(0.04, 1.0),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.burgundy,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                if (showTip)
                  Positioned(
                    left: (factor.clamp(0.2, 0.85) * 100) - 36,
                    top: -28,
                    child: _CapacityTip(label: tipLabel),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 10),
        SizedBox(
          width: 40,
          child: Text(
            '$pct%',
            textAlign: TextAlign.end,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
      ],
    );
  }
}

class _CapacityTip extends StatelessWidget {
  const _CapacityTip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(8),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A0F172A),
                blurRadius: 8,
                offset: Offset(0, 2),
              ),
            ],
            border: Border.all(color: AppColors.border),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            ),
          ),
        ),
        CustomPaint(
          size: const Size(10, 6),
          painter: _TipCaretPainter(),
        ),
      ],
    );
  }
}

class _TipCaretPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width / 2, size.height)
      ..lineTo(size.width, 0)
      ..close();
    canvas.drawPath(path, Paint()..color = AppColors.white);
    canvas.drawPath(
      path,
      Paint()
        ..color = AppColors.border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
