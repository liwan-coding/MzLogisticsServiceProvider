import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import '../../../../shared/samples/sample_data.dart';
import '../../../../shared/widgets/phone_list.dart';
import 'dashboard_kpi.dart';

/// Weekly + Shipment requests + Projects insight cards.
/// Built from existing [DashboardSnapshot] / sample projects only — no new APIs.
class DashboardInsightCharts extends StatelessWidget {
  const DashboardInsightCharts({
    super.key,
    required this.snapshot,
    required this.isArabic,
    this.usingSamples = true,
    this.weekly,
  });

  final DashboardSnapshot snapshot;
  final bool isArabic;
  final bool usingSamples;
  /// Optional Weekly activity card — shown in the same desktop row.
  final Widget? weekly;

  @override
  Widget build(BuildContext context) {
    final shipment = _ShipmentRequestsCard(
      snapshot: snapshot,
      isArabic: isArabic,
    );
    final projects = _ProjectsCard(
      snapshot: snapshot,
      isArabic: isArabic,
      usingSamples: usingSamples,
    );
    return _InsightChartsRow(
      weekly: weekly,
      shipment: shipment,
      projects: projects,
    );
  }
}

/// Desktop 3-up (Weekly | Shipment | Projects); stacks on phone / narrow.
class _InsightChartsRow extends StatelessWidget {
  const _InsightChartsRow({
    required this.shipment,
    required this.projects,
    this.weekly,
  });

  final Widget? weekly;
  final Widget shipment;
  final Widget projects;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final phone = isPhoneLayout(context) || constraints.maxWidth < 720;
        final wide = !phone && constraints.maxWidth >= 1040 && weekly != null;

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: weekly!),
              const SizedBox(width: 12),
              Expanded(child: shipment),
              const SizedBox(width: 12),
              Expanded(child: projects),
            ],
          );
        }

        // Phone / tablet: full vertical stack — avoids half-width overflow.
        if (phone || weekly != null) {
          final stackGap = isPhoneLayout(context) ? 14.0 : 12.0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (weekly != null) ...[
                weekly!,
                SizedBox(height: stackGap),
              ],
              shipment,
              SizedBox(height: stackGap),
              projects,
            ],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: shipment),
            const SizedBox(width: 12),
            Expanded(child: projects),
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
    final phone = isPhoneLayout(context);

    return DecoratedBox(
      decoration: dashboardPanelDecoration,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          phone ? 14 : 18,
          phone ? 14 : 16,
          phone ? 14 : 18,
          phone ? 12 : 14,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // Side-by-side gauge+bars only when the card is wide enough.
            final sideBySide = constraints.maxWidth >= 340;
            final gauge = _SuccessGauge(
              rate: rate,
              percentLabel: '$pct%',
              deltaLabel: '+$deltaPct%',
            );
            final ticks = _SuccessTickBars(rate: rate);

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        isArabic ? 'طلبات الشحن' : 'Shipment requests',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: phone ? 15 : 16,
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
                if (sideBySide)
                  SizedBox(
                    height: phone ? 132 : 148,
                    child: Row(
                      children: [
                        Expanded(flex: 5, child: gauge),
                        const SizedBox(width: 10),
                        Expanded(flex: 6, child: ticks),
                      ],
                    ),
                  )
                else ...[
                  SizedBox(height: 120, child: gauge),
                  const SizedBox(height: 10),
                  SizedBox(height: 88, child: ticks),
                ],
                const SizedBox(height: 12),
                // Wrap + Flexible dots so legend never overflows ~7px on phone.
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 12,
                  runSpacing: 6,
                  children: [
                    _LegendDot(
                      color: AppColors.burgundy,
                      label:
                          isArabic ? 'مكتمل $handled' : 'Handled $handled',
                    ),
                    _LegendDot(
                      color: AppColors.border,
                      label: isArabic ? 'مفتوح $open' : 'Open $open',
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _ProjectBar {
  const _ProjectBar({required this.jobs});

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

    final phone = isPhoneLayout(context);
    return DecoratedBox(
      decoration: dashboardPanelDecoration,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          phone ? 14 : 18,
          phone ? 14 : 16,
          phone ? 14 : 18,
          phone ? 12 : 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    isArabic ? 'المشاريع' : 'Projects',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: phone ? 15 : 16,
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
            SizedBox(height: phone ? 14 : 18),
            SizedBox(
              height: phone ? 148 : 168,
              child: _ProjectsVerticalChart(
                rows: rows,
                maxJobs: maxJobs,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<_ProjectBar> _rows() {
    if (usingSamples) {
      return [
        for (final p in sampleProjects()) _ProjectBar(jobs: p.jobsCount),
      ];
    }
    // Live snapshot has no project list — use job KPIs as workload bars.
    return [
      _ProjectBar(jobs: snapshot.jobsActive),
      _ProjectBar(jobs: snapshot.jobsPendingDispatch),
      _ProjectBar(jobs: snapshot.jobsCompleted),
    ];
  }
}

/// Vertical rounded-top bars + dotted grid (ref style, MoveX burgundy).
class _ProjectsVerticalChart extends StatelessWidget {
  const _ProjectsVerticalChart({
    required this.rows,
    required this.maxJobs,
  });

  final List<_ProjectBar> rows;
  final int maxJobs;

  static const _chartHeight = 140.0;
  static const _chartHeightPhone = 120.0;
  static const _labelGap = 8.0;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneLayout(context);
    final chartHeight = phone ? _chartHeightPhone : _chartHeight;
    final hPad = phone ? 12.0 : 20.0;
    final barGap = phone ? 14.0 : 22.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: chartHeight,
          child: CustomPaint(
            painter: _DottedGridPainter(),
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: hPad),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < rows.length; i++) ...[
                    if (i > 0) SizedBox(width: barGap),
                    Expanded(
                      child: _ProjectsVerticalBar(
                        factor: (rows[i].jobs / maxJobs).clamp(0.08, 1.0),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: _labelGap),
        Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad),
          child: Row(
            children: [
              for (var i = 0; i < rows.length; i++) ...[
                if (i > 0) SizedBox(width: barGap),
                Expanded(
                  child: Text(
                    '${rows[i].jobs}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: phone ? 11.5 : 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.inkGray,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ProjectsVerticalBar extends StatelessWidget {
  const _ProjectsVerticalBar({required this.factor});

  final double factor;
  static const _barWidth = 16.0;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final barHeight =
            (constraints.maxHeight * factor.clamp(0.08, 1.0)).clamp(8.0, double.infinity);
        return Stack(
          children: [
            Positioned(
              left: (constraints.maxWidth - _barWidth) / 2,
              bottom: 0,
              width: _barWidth,
              height: barHeight,
              child: const DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(999),
                  ),
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [
                      AppColors.burgundyDeep,
                      AppColors.burgundy,
                      AppColors.burgundyMid,
                    ],
                    stops: [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _DottedGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;

    // Three dotted horizontals: base, mid, top.
    const levels = <double>[1.0, 0.5, 0.08];
    const dash = 3.0;
    const gap = 4.0;
    for (final t in levels) {
      final y = size.height * t;
      var x = 0.0;
      while (x < size.width) {
        final end = math.min(x + dash, size.width);
        canvas.drawLine(Offset(x, y), Offset(end, y), paint);
        x += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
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
    final phone = isPhoneLayout(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          label,
          maxLines: 1,
          softWrap: false,
          overflow: TextOverflow.fade,
          style: TextStyle(
            color: AppColors.inkGray,
            fontSize: phone ? 11 : 12,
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
        final areaH = constraints.maxHeight * 0.92;
        return Align(
          alignment: Alignment.bottomCenter,
          child: SizedBox(
            height: areaH,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < _count; i++) ...[
                  if (i > 0) const SizedBox(width: 3),
                  Expanded(
                    child: Stack(
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: areaH * heights[i],
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              color: i < successTicks
                                  ? AppColors.burgundy
                                  : AppColors.chipBg,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ],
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
