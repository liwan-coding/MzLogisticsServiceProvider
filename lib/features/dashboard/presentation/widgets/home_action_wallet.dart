import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

class HomeWalletItem {
  const HomeWalletItem({
    required this.label,
    required this.helper,
    required this.cta,
    required this.value,
    required this.path,
    required this.icon,
    required this.gradient,
  });

  final String label;
  final String helper;
  final String cta;
  final int value;
  final String path;
  final IconData icon;
  final LinearGradient gradient;
}

/// Session-only expand memory (survives rebuilds; resets on app restart).
bool homeWalletExpandedSession = false;

/// Stacked urgency cards — collapsed deck by default; expand via stack/chevron.
/// Desktop: [forceExpandedGrid] shows a permanent N-col grid (no chevron).
class HomeActionWallet extends StatefulWidget {
  const HomeActionWallet({
    super.key,
    required this.items,
    this.forceExpandedGrid = false,
    this.gridColumns = 3,
    this.countFontSize,
    this.cardHeight,
    this.badgeBesideTitle = false,
    this.sectionTitleSize,
  });

  final List<HomeWalletItem> items;
  final bool forceExpandedGrid;
  final int gridColumns;
  final double? countFontSize;
  final double? cardHeight;
  /// Desktop: keep badge next to title (not pushed far right).
  final bool badgeBesideTitle;
  final double? sectionTitleSize;

  @override
  State<HomeActionWallet> createState() => _HomeActionWalletState();
}

class _HomeActionWalletState extends State<HomeActionWallet>
    with SingleTickerProviderStateMixin {
  late bool _expanded;
  late final AnimationController _expand;

  @override
  void initState() {
    super.initState();
    _expanded = widget.forceExpandedGrid || homeWalletExpandedSession;
    _expand = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
      value: _expanded ? 1 : 0,
    );
  }

  @override
  void dispose() {
    _expand.dispose();
    super.dispose();
  }

  void _setExpanded(bool value) {
    if (widget.forceExpandedGrid || _expanded == value) return;
    setState(() {
      _expanded = value;
      homeWalletExpandedSession = value;
    });
    if (homeReduceMotion(context)) {
      _expand.value = value ? 1 : 0;
    } else if (value) {
      _expand.forward();
    } else {
      _expand.reverse();
    }
  }

  void _toggle() => _setExpanded(!_expanded);

  @override
  Widget build(BuildContext context) {
    final items = widget.items.where((e) => e.value > 0).toList();
    if (items.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badge = items.fold<int>(0, (s, e) => s + e.value);
    final reduce = homeReduceMotion(context);
    final multi = items.length > 1;
    final grid = widget.forceExpandedGrid;

    final badgeChip = DecoratedBox(
      decoration: BoxDecoration(
        color: HomeV2Tokens.crimson,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
        child: HomeCountUp(
          value: badge,
          style: const TextStyle(
            color: AppColors.white,
            fontWeight: FontWeight.w800,
            fontSize: 12,
          ),
        ),
      ),
    );

    final title = Text(
      context.tr('dashboard.needsYourAttention'),
      style: TextStyle(
        color: isDark ? AppColors.cream : AppColors.ink,
        fontSize: widget.sectionTitleSize ?? 16,
        fontWeight: FontWeight.w800,
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (widget.badgeBesideTitle) ...[
              title,
              const SizedBox(width: 10),
              badgeChip,
              const Spacer(),
            ] else ...[
              Expanded(child: title),
              badgeChip,
            ],
            if (multi && !grid) ...[
              const SizedBox(width: 2),
              IconButton(
                onPressed: _toggle,
                tooltip: _expanded
                    ? context.tr('dashboard.walletCollapse')
                    : context.tr('dashboard.walletExpand'),
                visualDensity: VisualDensity.compact,
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
                  curve: Curves.easeOutCubic,
                  child: Icon(
                    Icons.expand_more_rounded,
                    color: isDark ? AppColors.cream : AppColors.inkGray,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 12),
        if (grid)
          _WalletGrid(
            items: items,
            columns: widget.gridColumns,
            countFontSize: widget.countFontSize,
            cardHeight: widget.cardHeight,
          )
        else
          AnimatedSize(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: _expanded || !multi
                ? _ExpandedList(
                    items: items,
                    expand: _expand,
                    countFontSize: widget.countFontSize,
                    cardHeight: widget.cardHeight,
                  )
                : _CollapsedStack(
                    items: items,
                    onExpand: () => _setExpanded(true),
                  ),
          ),
      ],
    );
  }
}

class _WalletGrid extends StatelessWidget {
  const _WalletGrid({
    required this.items,
    required this.columns,
    this.countFontSize,
    this.cardHeight,
  });

  final List<HomeWalletItem> items;
  final int columns;
  final double? countFontSize;
  final double? cardHeight;

  @override
  Widget build(BuildContext context) {
    final cols = columns.clamp(1, 3);
    return LayoutBuilder(
      builder: (context, c) {
        final gap = 16.0;
        final w = (c.maxWidth - gap * (cols - 1)) / cols;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: w,
                child: _WalletCard(
                  item: item,
                  interactive: true,
                  countFontSize: countFontSize,
                  height: cardHeight,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _CollapsedStack extends StatelessWidget {
  const _CollapsedStack({required this.items, required this.onExpand});

  final List<HomeWalletItem> items;
  final VoidCallback onExpand;

  static const double _cardH = 96;
  static const double _peek = 10;

  @override
  Widget build(BuildContext context) {
    final behind = (items.length - 1).clamp(0, 2);
    // Full card height + peek of each real behind card (rounded, not a flat strip).
    final height = _cardH + behind * _peek + 6;

    return Semantics(
      button: true,
      label: context.tr('dashboard.walletExpand'),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onExpand,
        child: SizedBox(
          height: height,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              for (var i = behind; i >= 1; i--)
                Positioned(
                  left: 0,
                  right: 0,
                  top: _peek * i,
                  child: Transform(
                    alignment: Alignment.topCenter,
                    // Width-only scale so the peek keeps full height + 24px radius.
                    transform: Matrix4.diagonal3Values(
                      i == 1 ? 0.95 : 0.90,
                      1.0,
                      1.0,
                    ),
                    child: _WalletCard(
                      item: items[i < items.length ? i : items.length - 1],
                      interactive: false,
                      showContent: false,
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: _WalletCard(item: items.first, interactive: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedList extends StatelessWidget {
  const _ExpandedList({
    required this.items,
    required this.expand,
    this.countFontSize,
    this.cardHeight,
  });

  final List<HomeWalletItem> items;
  final Animation<double> expand;
  final double? countFontSize;
  final double? cardHeight;

  @override
  Widget build(BuildContext context) {
    final reduce = homeReduceMotion(context);
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          if (reduce || items.length == 1)
            _WalletCard(
              item: items[i],
              interactive: true,
              countFontSize: countFontSize,
              height: cardHeight,
            )
          else
            FadeTransition(
              opacity: CurvedAnimation(
                parent: expand,
                curve: Interval(
                  (0.08 * i).clamp(0.0, 0.55),
                  1,
                  curve: Curves.easeOutCubic,
                ),
              ),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.05),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: expand,
                    curve: Interval(
                      (0.08 * i).clamp(0.0, 0.55),
                      1,
                      curve: Curves.easeOutBack,
                    ),
                  ),
                ),
                child: _WalletCard(
                  item: items[i],
                  interactive: true,
                  countFontSize: countFontSize,
                  height: cardHeight,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({
    required this.item,
    required this.interactive,
    this.showContent = true,
    this.countFontSize,
    this.height,
  });

  final HomeWalletItem item;
  final bool interactive;
  /// Peek cards keep full gradient + radius; hide text so the strip reads as depth.
  final bool showContent;
  final double? countFontSize;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final glow = item.gradient.colors.first;
    final countSize = countFontSize ?? 40.0;
    final h = height ?? 96.0;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: glow.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: interactive ? () => context.go(item.path) : null,
          borderRadius: BorderRadius.circular(24),
          hoverColor: Colors.white.withValues(alpha: 0.06),
          mouseCursor: interactive
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          child: Ink(
            height: h,
            decoration: BoxDecoration(
              gradient: item.gradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: showContent
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                    child: Row(
                      children: [
                        HomeCountUp(
                          value: item.value,
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: countSize,
                            fontWeight: FontWeight.w900,
                            height: 1,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                item.helper,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      AppColors.white.withValues(alpha: 0.86),
                                  fontWeight: FontWeight.w500,
                                  fontSize: 12,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: h >= 110 ? 40 : 36,
                          ),
                          child: Material(
                            color: AppColors.white,
                            borderRadius: BorderRadius.circular(999),
                            child: InkWell(
                              // Collapsed deck: let the stack absorb taps to expand.
                              onTap: interactive
                                  ? () => context.go(item.path)
                                  : null,
                              borderRadius: BorderRadius.circular(999),
                              mouseCursor: interactive
                                  ? SystemMouseCursors.click
                                  : SystemMouseCursors.basic,
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 8,
                                ),
                                child: Text(
                                  item.cta,
                                  style: TextStyle(
                                    color: item.gradient.colors.last,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12.5,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                : const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}
