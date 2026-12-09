import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/page_visuals.dart';
import '../../../../shared/widgets/equal_grid.dart';
import '../../../../shared/widgets/icon_well.dart';

enum DashboardKpiTone { neutral, info, warning, success, danger }

class DashboardKpi {
  const DashboardKpi({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.hint,
    this.tone = DashboardKpiTone.neutral,
  });

  final String label;
  final String value;
  final String? hint;
  final IconData icon;
  final VoidCallback onTap;
  final DashboardKpiTone tone;
}

class DashboardAttentionItem {
  const DashboardAttentionItem({
    required this.label,
    required this.count,
    required this.icon,
    required this.tone,
    required this.viewLabel,
    required this.onTap,
  });

  final String label;
  final String count;
  final IconData icon;
  final DashboardKpiTone tone;
  final String viewLabel;
  final VoidCallback onTap;
}

class DashboardQuickLink {
  const DashboardQuickLink({
    required this.title,
    required this.hint,
    required this.icon,
    required this.tone,
    required this.onTap,
  });

  final String title;
  final String hint;
  final IconData icon;
  final IconTone tone;
  final VoidCallback onTap;
}

class DashboardSection extends StatelessWidget {
  const DashboardSection({super.key, required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.2,
            color: AppColors.muted,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }
}

class DashboardKpiGrid extends StatelessWidget {
  const DashboardKpiGrid({super.key, required this.metrics});

  final List<DashboardKpi> metrics;

  @override
  Widget build(BuildContext context) {
    return EqualGrid(
      minItemWidth: 200,
      children: [
        for (var i = 0; i < metrics.length; i++)
          _TicketKpiTile(metric: metrics[i], index: i + 1),
      ],
    );
  }
}

class DashboardAttentionList extends StatelessWidget {
  const DashboardAttentionList({super.key, required this.items});

  final List<DashboardAttentionItem> items;

  @override
  Widget build(BuildContext context) {
    return EqualGrid(
      minItemWidth: 220,
      children: [for (final item in items) _AttentionTile(item: item)],
    );
  }
}

class DashboardQuickLinkGrid extends StatelessWidget {
  const DashboardQuickLinkGrid({super.key, required this.links});

  final List<DashboardQuickLink> links;

  @override
  Widget build(BuildContext context) {
    return EqualGrid(
      minItemWidth: 220,
      children: [for (final link in links) _QuickLinkTile(link: link)],
    );
  }
}

class _TicketKpiTile extends StatelessWidget {
  const _TicketKpiTile({required this.metric, required this.index});

  final DashboardKpi metric;
  final int index;

  @override
  Widget build(BuildContext context) {
    final alert = metric.tone == DashboardKpiTone.danger ||
        metric.tone == DashboardKpiTone.warning;
    final valueColor = alert ? AppColors.coral : AppColors.ink;
    final rtl = Directionality.of(context) == TextDirection.rtl;

    return _DashboardCard(
      onTap: metric.onTap,
      radius: 8,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: alert ? AppColors.coral : AppColors.border,
          width: alert ? 1.6 : 1,
        ),
      ),
      child: ClipPath(
        clipper: const _TicketNotchClipper(),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 156),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              metric.label.toUpperCase(),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.8,
                                height: 1.3,
                                color: AppColors.muted,
                              ),
                            ),
                          ),
                          Text(
                            'KPI ${index.toString().padLeft(2, '0')}',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                              color: AppColors.muted,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          metric.value,
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                            height: 1.05,
                            letterSpacing: rtl ? 0 : -0.8,
                            color: valueColor,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        metric.hint ?? '',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          height: 1.35,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Container(
                height: 34,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: const BoxDecoration(
                  color: Color(0xFFF0EADF),
                  border: Border(top: BorderSide(color: AppColors.border)),
                ),
                child: Row(
                  children: [
                    Icon(metric.icon, size: 14, color: AppColors.muted),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        metric.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: AppColors.muted,
                        ),
                      ),
                    ),
                    const Icon(Icons.barcode_reader, size: 14, color: AppColors.muted),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TicketNotchClipper extends CustomClipper<Path> {
  const _TicketNotchClipper();

  @override
  Path getClip(Size size) {
    const notch = 7.0;
    final midY = size.height * 0.58;
    final path = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.width, size.height),
          const Radius.circular(8),
        ),
      );
    path.fillType = PathFillType.evenOdd;
    path.addOval(Rect.fromCircle(center: Offset(0, midY), radius: notch));
    path.addOval(Rect.fromCircle(center: Offset(size.width, midY), radius: notch));
    return path;
  }

  @override
  bool shouldReclip(covariant CustomClipper<Path> oldClipper) => false;
}

class _AttentionTile extends StatelessWidget {
  const _AttentionTile({required this.item});

  final DashboardAttentionItem item;

  @override
  Widget build(BuildContext context) {
    final colors = _toneColors(item.tone);
    return _DashboardCard(
      onTap: item.onTap,
      radius: 8,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.accent.withValues(alpha: 0.55)),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 84),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.pill,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Icon(item.icon, size: 20, color: colors.icon),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.label,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      item.viewLabel,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(minWidth: 32, minHeight: 28),
                padding: const EdgeInsets.symmetric(horizontal: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.coral,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  item.count,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.onAccent,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickLinkTile extends StatelessWidget {
  const _QuickLinkTile({required this.link});

  final DashboardQuickLink link;

  @override
  Widget build(BuildContext context) {
    return _DashboardCard(
      onTap: link.onTap,
      radius: 8,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 92),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconWell(icon: link.icon, tone: link.tone, size: IconWellSize.lg),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      link.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      link.hint,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardCard extends StatefulWidget {
  const _DashboardCard({
    required this.onTap,
    required this.radius,
    required this.decoration,
    required this.child,
  });

  final VoidCallback onTap;
  final double radius;
  final BoxDecoration decoration;
  final Widget child;

  @override
  State<_DashboardCard> createState() => _DashboardCardState();
}

class _DashboardCardState extends State<_DashboardCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final lifted = _hovered && !reduceMotion;
    final radius = BorderRadius.circular(widget.radius);
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: Duration(milliseconds: reduceMotion ? 0 : 160),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, lifted ? -2 : 0, 0),
        transformAlignment: Alignment.center,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: radius,
            hoverColor: Colors.transparent,
            splashColor: AppColors.rowHover,
            child: Ink(
              decoration: widget.decoration.copyWith(
                borderRadius: radius,
                boxShadow: lifted ? dashboardCardHoverShadow : const [],
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

class _ToneColors {
  const _ToneColors({
    required this.background,
    required this.accent,
    required this.icon,
    required this.pill,
    required this.iconTone,
  });

  final Color background;
  final Color accent;
  final Color icon;
  final Color pill;
  final IconTone iconTone;
}

_ToneColors _toneColors(DashboardKpiTone tone) {
  return switch (tone) {
    DashboardKpiTone.neutral => const _ToneColors(
      background: AppColors.white,
      accent: AppColors.ink,
      icon: AppColors.ink,
      pill: AppColors.chipBg,
      iconTone: IconTone.teal,
    ),
    DashboardKpiTone.info => const _ToneColors(
      background: AppColors.white,
      accent: AppColors.info,
      icon: AppColors.info,
      pill: AppColors.infoSoft,
      iconTone: IconTone.info,
    ),
    DashboardKpiTone.warning => const _ToneColors(
      background: AppColors.white,
      accent: AppColors.coral,
      icon: AppColors.coralDeep,
      pill: AppColors.coralSoft,
      iconTone: IconTone.warning,
    ),
    DashboardKpiTone.success => const _ToneColors(
      background: AppColors.white,
      accent: AppColors.success,
      icon: AppColors.success,
      pill: AppColors.successSoft,
      iconTone: IconTone.success,
    ),
    DashboardKpiTone.danger => const _ToneColors(
      background: AppColors.white,
      accent: AppColors.coral,
      icon: AppColors.coralDeep,
      pill: AppColors.coralSoft,
      iconTone: IconTone.danger,
    ),
  };
}

const dashboardCardShadow = [
  BoxShadow(color: Color(0x1414110F), blurRadius: 2, offset: Offset(0, 1)),
  BoxShadow(color: Color(0x1014110F), blurRadius: 18, offset: Offset(0, 8)),
];

const dashboardCardHoverShadow = [
  BoxShadow(color: Color(0x1A14110F), blurRadius: 20, offset: Offset(0, 10)),
];

const dashboardPanelDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.all(Radius.circular(AppColors.radius)),
  border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
  boxShadow: dashboardCardShadow,
);

const dashboardSurfaceDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.all(Radius.circular(AppColors.radius)),
  border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
  boxShadow: dashboardCardShadow,
);
