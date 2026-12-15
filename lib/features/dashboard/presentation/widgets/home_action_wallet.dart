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

/// Stacked urgency cards — only non-zero items, expand/collapse.
class HomeActionWallet extends StatefulWidget {
  const HomeActionWallet({super.key, required this.items});

  final List<HomeWalletItem> items;

  @override
  State<HomeActionWallet> createState() => _HomeActionWalletState();
}

class _HomeActionWalletState extends State<HomeActionWallet>
    with SingleTickerProviderStateMixin {
  var _expanded = false;
  late final AnimationController _expand;

  @override
  void initState() {
    super.initState();
    _expand = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
  }

  @override
  void dispose() {
    _expand.dispose();
    super.dispose();
  }

  void _toggle() {
    setState(() => _expanded = !_expanded);
    if (homeReduceMotion(context)) {
      _expand.value = _expanded ? 1 : 0;
    } else if (_expanded) {
      _expand.forward();
    } else {
      _expand.reverse();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.items.where((e) => e.value > 0).toList();
    if (items.isEmpty) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badge = items.fold<int>(0, (s, e) => s + e.value);
    final reduce = homeReduceMotion(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                context.tr('dashboard.needsYourAttention'),
                style: TextStyle(
                  color: isDark ? AppColors.cream : AppColors.ink,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                color: HomeV2Tokens.crimson.withValues(alpha: isDark ? 0.28 : 0.12),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                child: HomeCountUp(
                  value: badge,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : HomeV2Tokens.crimsonDeep,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
            if (items.length > 1) ...[
              const SizedBox(width: 4),
              IconButton(
                onPressed: _toggle,
                tooltip: _expanded
                    ? context.tr('dashboard.walletCollapse')
                    : context.tr('dashboard.walletExpand'),
                visualDensity: VisualDensity.compact,
                icon: AnimatedRotation(
                  turns: _expanded ? 0.5 : 0,
                  duration: reduce
                      ? Duration.zero
                      : const Duration(milliseconds: 280),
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
        if (_expanded || items.length == 1)
          _ExpandedList(items: items, expand: _expand)
        else
          _CollapsedStack(items: items, onExpand: _toggle),
      ],
    );
  }
}

class _CollapsedStack extends StatelessWidget {
  const _CollapsedStack({required this.items, required this.onExpand});

  final List<HomeWalletItem> items;
  final VoidCallback onExpand;

  @override
  Widget build(BuildContext context) {
    // Top card ~120px; peek 12px of cards behind; scales 0.95 / 0.90.
    const topH = 120.0;
    const peek = 12.0;
    final behind = (items.length - 1).clamp(0, 2);
    final height = topH + behind * peek + 8;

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
                  left: 8.0 * i,
                  right: 8.0 * i,
                  top: peek * i,
                  child: Transform.scale(
                    scale: i == 1 ? 0.95 : 0.90,
                    alignment: Alignment.topCenter,
                    child: Opacity(
                      opacity: i == 1 ? 0.92 : 0.82,
                      child: _WalletCard(
                        item: items[i < items.length ? i : items.length - 1],
                        compact: true,
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                child: _WalletCard(item: items.first, compact: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ExpandedList extends StatelessWidget {
  const _ExpandedList({required this.items, required this.expand});

  final List<HomeWalletItem> items;
  final Animation<double> expand;

  @override
  Widget build(BuildContext context) {
    final reduce = homeReduceMotion(context);
    return Column(
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          if (reduce || items.length == 1)
            _WalletCard(item: items[i], compact: false)
          else
            FadeTransition(
              opacity: CurvedAnimation(
                parent: expand,
                curve: Interval(
                  (0.08 * i).clamp(0.0, 0.6),
                  1,
                  curve: Curves.easeOutCubic,
                ),
              ),
              child: SlideTransition(
                position: Tween<Offset>(
                  begin: const Offset(0, 0.06),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: expand,
                    curve: Interval(
                      (0.08 * i).clamp(0.0, 0.6),
                      1,
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                ),
                child: _WalletCard(item: items[i], compact: false),
              ),
            ),
        ],
      ],
    );
  }
}

class _WalletCard extends StatelessWidget {
  const _WalletCard({required this.item, required this.compact});

  final HomeWalletItem item;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: item.gradient.colors.first.withValues(alpha: 0.26),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // Collapsed peek stack: parent handles expand; don't navigate yet.
          onTap: compact ? null : () => context.go(item.path),
          borderRadius: BorderRadius.circular(24),
          child: Ink(
            height: compact ? 120 : null,
            decoration: BoxDecoration(
              gradient: item.gradient,
              borderRadius: BorderRadius.circular(24),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Stack(
                children: [
                  PositionedDirectional(
                    end: -8,
                    bottom: -10,
                    child: Icon(
                      item.icon,
                      size: 72,
                      color: AppColors.white.withValues(alpha: 0.14),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            HomeCountUp(
                              value: item.value,
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 48,
                                fontWeight: FontWeight.w900,
                                height: 1,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: AppColors.white,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 15,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.helper,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: AppColors.white
                                            .withValues(alpha: 0.88),
                                        fontWeight: FontWeight.w500,
                                        fontSize: 12.5,
                                        height: 1.25,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (!compact) ...[
                          const SizedBox(height: 14),
                          Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(minHeight: 44),
                              child: Material(
                                color: AppColors.white,
                                borderRadius: BorderRadius.circular(999),
                                child: InkWell(
                                  onTap: () => context.go(item.path),
                                  borderRadius: BorderRadius.circular(999),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    child: Text(
                                      item.cta,
                                      style: TextStyle(
                                        color: item.gradient.colors.last,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
