import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/page_visuals.dart';
import '../../../../shared/widgets/equal_grid.dart';
import '../../../../shared/widgets/icon_well.dart';
import '../../../../shared/widgets/phone_list.dart';

enum DashboardKpiTone { neutral, info, warning, success, danger }

/// MoveX accents for FleetTrack-style KPI chrome (no purple).
extension DashboardKpiToneColors on DashboardKpiTone {
  Color get accent => switch (this) {
        DashboardKpiTone.neutral => AppColors.burgundy,
        DashboardKpiTone.info => AppColors.info,
        DashboardKpiTone.warning => AppColors.brandAmberDeep,
        DashboardKpiTone.success => AppColors.success,
        DashboardKpiTone.danger => AppColors.burgundyDeep,
      };

  Color get accentSoft => switch (this) {
        DashboardKpiTone.neutral => AppColors.burgundySoft,
        DashboardKpiTone.info => AppColors.infoSoft,
        DashboardKpiTone.warning => AppColors.brandAmberSoft,
        DashboardKpiTone.success => AppColors.successSoft,
        DashboardKpiTone.danger => AppColors.burgundySoft,
      };
}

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
    this.dense = false,
  });

  final String title;
  final Widget child;
  final bool padded;
  final bool framed;
  /// Tighter title gap + card padding (Needs attention).
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneLayout(context);
    final titleGap = dense ? (phone ? 8.0 : 10.0) : (phone ? 10.0 : 14.0);
    final pad = !padded
        ? EdgeInsets.zero
        : dense
            ? EdgeInsets.fromLTRB(
                phone ? 12 : 14,
                phone ? 12 : 14,
                phone ? 12 : 14,
                phone ? 10 : 12,
              )
            : EdgeInsets.fromLTRB(
                phone ? 14 : 18,
                phone ? 14 : 16,
                phone ? 14 : 18,
                phone ? 14 : 16,
              );

    // Expand only under a tight height (matched-row SizedBox) — not under
    // loose/unbounded scroll constraints (IntrinsicHeight collapses LayoutBuilder).
    return LayoutBuilder(
      builder: (context, constraints) {
        final tightHeight = framed &&
            constraints.hasBoundedHeight &&
            constraints.maxHeight.isFinite &&
            constraints.maxHeight > 0 &&
            constraints.minHeight >= constraints.maxHeight;
        final body = Column(
          mainAxisSize: tightHeight ? MainAxisSize.max : MainAxisSize.min,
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
            SizedBox(height: titleGap),
            child,
            if (tightHeight) const Spacer(),
          ],
        );
        if (!framed) return body;
        final panel = DecoratedBox(
          decoration: dashboardPanelDecoration,
          child: Padding(
            padding: pad,
            child: body,
          ),
        );
        if (!tightHeight) return panel;
        return SizedBox(
          height: constraints.maxHeight,
          width: double.infinity,
          child: panel,
        );
      },
    );
  }
}

class DashboardKpiGrid extends StatelessWidget {
  const DashboardKpiGrid({super.key, required this.metrics});

  final List<DashboardKpi> metrics;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneLayout(context);
    // FleetTrack-style denser strip: up to 4 across on desktop, 2 on phone.
    return EqualGrid(
      minItemWidth: phone ? 140 : 170,
      maxColumns: phone ? 2 : 4,
      gap: phone ? 8 : 12,
      children: [
        for (final metric in metrics) _KpiTile(metric: metric, compact: true),
      ],
    );
  }
}

class DashboardAttentionList extends StatelessWidget {
  const DashboardAttentionList({
    super.key,
    required this.items,
    this.maxColumns = 5,
    this.minItemWidth = 148,
  });

  final List<DashboardAttentionItem> items;
  /// Desktop column cap (use 1 when seated beside Payment Overview).
  final int maxColumns;
  final double minItemWidth;

  @override
  Widget build(BuildContext context) {
    if (isPhoneLayout(context)) {
      return MobileGroupedShell(
        children: [for (final item in items) _MobileAttentionRow(item: item)],
      );
    }
    return EqualGrid(
      minItemWidth: minItemWidth,
      maxColumns: maxColumns,
      gap: 8,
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
    final radius = compact ? 14.0 : 14.0;
    final accent = metric.tone.accent;
    final soft = metric.tone.accentSoft;
    final bar = 3.5;
    return _DashboardCard(
      onTap: metric.onTap,
      radius: radius,
      decoration: AppColors.cardDecoration(radius: radius),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: compact ? 96 : 112),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(radius),
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // FleetTrack-style thin left accent (start edge in RTL).
                Container(
                  width: bar,
                  color: accent,
                ),
                Expanded(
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
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                metric.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: compact ? 12.5 : 13.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.25,
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: compact ? 34 : 38,
                              height: compact ? 34 : 38,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: soft,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                metric.icon,
                                size: compact ? 17 : 19,
                                color: accent,
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: compact ? 10 : 12),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            metric.value,
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: compact ? 24 : 26,
                              fontWeight: FontWeight.w700,
                              height: 1.1,
                              letterSpacing: rtl ? 0 : -0.4,
                              color: AppColors.ink,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ),
                      ],
                    ),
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

class _AttentionTile extends StatelessWidget {
  const _AttentionTile({required this.item});

  final DashboardAttentionItem item;

  @override
  Widget build(BuildContext context) {
    // Compact single-line chip — sits nearby in a shared row.
    return _DashboardCard(
      onTap: item.onTap,
      radius: 10,
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(10, 8, 10, 8),
        child: Row(
          children: [
            Icon(item.icon, size: 16, color: AppColors.inkGray),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                item.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                  color: AppColors.ink,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Text(
              item.count,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ],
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
      decoration: AppColors.cardDecoration(radius: AppColors.radius),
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
                boxShadow: lifted
                    ? AppColors.cardHoverShadow
                    : AppColors.cardShadow,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Soft single shadows — white cards on cool-gray canvas.
const dashboardCardShadow = AppColors.cardShadow;

const dashboardCardHoverShadow = AppColors.cardHoverShadow;

final dashboardPanelDecoration = AppColors.cardDecoration(radius: 14);

final dashboardSurfaceDecoration = AppColors.cardDecoration(radius: 14);
