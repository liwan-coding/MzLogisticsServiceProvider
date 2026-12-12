import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/page_visuals.dart';
import '../../../../shared/widgets/equal_grid.dart';
import '../../../../shared/widgets/icon_well.dart';
import '../../../../shared/widgets/phone_list.dart';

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
  const DashboardSection({
    super.key,
    required this.title,
    required this.child,
    this.padded = true,
    this.framed = true,
  });

  final String title;
  final Widget child;
  final bool padded;
  final bool framed;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneLayout(context);
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: phone ? 15 : 16,
            fontWeight: FontWeight.w700,
            letterSpacing: 0,
            color: AppColors.ink,
            height: 1.3,
          ),
        ),
        SizedBox(height: phone ? 10 : 14),
        child,
      ],
    );
    if (!framed) return body;
    return DecoratedBox(
      decoration: dashboardPanelDecoration,
      child: Padding(
        padding: padded
            ? EdgeInsets.fromLTRB(
                phone ? 14 : 18,
                phone ? 14 : 16,
                phone ? 14 : 18,
                phone ? 14 : 16,
              )
            : EdgeInsets.zero,
        child: body,
      ),
    );
  }
}

class DashboardKpiGrid extends StatelessWidget {
  const DashboardKpiGrid({super.key, required this.metrics});

  final List<DashboardKpi> metrics;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneLayout(context);
    // Easy Van–style 4-up strip (2-col on phone).
    return EqualGrid(
      minItemWidth: phone ? 140 : 160,
      maxColumns: phone ? 2 : 4,
      gap: phone ? 8 : 12,
      children: [
        for (final metric in metrics) _KpiTile(metric: metric, compact: true),
      ],
    );
  }
}

class DashboardAttentionList extends StatelessWidget {
  const DashboardAttentionList({super.key, required this.items});

  final List<DashboardAttentionItem> items;

  @override
  Widget build(BuildContext context) {
    if (isPhoneLayout(context)) {
      return MobileGroupedShell(
        children: [for (final item in items) _MobileAttentionRow(item: item)],
      );
    }
    return EqualGrid(
      minItemWidth: 220,
      children: [for (final item in items) _AttentionTile(item: item)],
    );
  }
}

class _MobileAttentionRow extends StatelessWidget {
  const _MobileAttentionRow({required this.item});

  final DashboardAttentionItem item;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      child: InkWell(
        onTap: item.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 52),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10),
            child: Row(
              children: [
                Icon(item.icon, size: 20, color: AppColors.inkGray),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    item.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.25,
                      color: AppColors.ink,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  item.count,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  phoneChevronOf(context),
                  size: 20,
                  color: AppColors.muted.withValues(alpha: 0.75),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class DashboardQuickLinkGrid extends StatelessWidget {
  const DashboardQuickLinkGrid({super.key, required this.links});

  final List<DashboardQuickLink> links;

  @override
  Widget build(BuildContext context) {
    if (isPhoneLayout(context)) {
      return MobileGroupedShell(
        dividerIndent: 52,
        children: [for (final link in links) _MobileQuickLinkRow(link: link)],
      );
    }
    return EqualGrid(
      minItemWidth: 220,
      children: [for (final link in links) _QuickLinkTile(link: link)],
    );
  }
}

class _MobileQuickLinkRow extends StatelessWidget {
  const _MobileQuickLinkRow({required this.link});

  final DashboardQuickLink link;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      child: InkWell(
        onTap: link.onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(12, 10, 8, 10),
            child: Row(
              children: [
                IconWell(
                  icon: link.icon,
                  tone: IconTone.muted,
                  size: IconWellSize.sm,
                  quiet: true,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        link.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        link.hint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: AppColors.muted,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  phoneChevronOf(context),
                  size: 22,
                  color: AppColors.muted.withValues(alpha: 0.85),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _KpiTile extends StatelessWidget {
  const _KpiTile({required this.metric, this.compact = false});

  final DashboardKpi metric;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final radius = compact ? 12.0 : 12.0;
    return _DashboardCard(
      onTap: metric.onTap,
      radius: radius,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: compact ? 88 : 112),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 12 : 16,
            compact ? 12 : 14,
            compact ? 12 : 16,
            compact ? 12 : 14,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                metric.icon,
                size: compact ? 18 : 20,
                color: AppColors.inkGray,
              ),
              SizedBox(height: compact ? 10 : 12),
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerStart,
                child: Text(
                  metric.value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: compact ? 22 : 26,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                    letterSpacing: rtl ? 0 : -0.4,
                    color: AppColors.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                metric.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 12 : 13,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttentionTile extends StatelessWidget {
  const _AttentionTile({required this.item});

  final DashboardAttentionItem item;

  @override
  Widget build(BuildContext context) {
    return _DashboardCard(
      onTap: item.onTap,
      radius: 12,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 72),
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(14, 12, 14, 12),
          child: Row(
            children: [
              Icon(item.icon, size: 20, color: AppColors.inkGray),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  item.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    height: 1.35,
                    color: AppColors.ink,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                item.count,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink,
                  fontFeatures: [FontFeature.tabularFigures()],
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
      radius: AppColors.radius,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppColors.radius),
        border: Border.all(color: AppColors.border),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 92),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              IconWell(
                icon: link.icon,
                tone: IconTone.muted,
                size: IconWellSize.md,
                quiet: true,
              ),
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
                        fontWeight: FontWeight.w600,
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
        duration: Duration(milliseconds: reduceMotion ? 0 : 180),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: radius,
            hoverColor: AppColors.rowHover.withValues(alpha: 0.35),
            splashColor: AppColors.rowHover,
            child: Ink(
              decoration: widget.decoration.copyWith(
                borderRadius: radius,
                border: Border.all(
                  color: lifted ? AppColors.hoverBorder : AppColors.border,
                ),
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Quiet border cards — no stacked glow shadows.
const dashboardCardShadow = <BoxShadow>[];

const dashboardCardHoverShadow = <BoxShadow>[];

const dashboardPanelDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.all(Radius.circular(12)),
  border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
);

const dashboardSurfaceDecoration = BoxDecoration(
  color: AppColors.white,
  borderRadius: BorderRadius.all(Radius.circular(12)),
  border: Border.fromBorderSide(BorderSide(color: AppColors.border)),
);
