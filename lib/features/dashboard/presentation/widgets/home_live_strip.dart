import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Slim full-width live trips strip (replaces Active trips bento tile).
class HomeLiveStrip extends StatelessWidget {
  const HomeLiveStrip({super.key, required this.activeTrips});

  final int activeTrips;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final live = activeTrips > 0;
    final label = live
        ? context.tr(
            activeTrips == 1
                ? 'dashboard.tripsActiveLiveOne'
                : 'dashboard.tripsActiveLiveOther',
            {'count': '$activeTrips'},
          )
        : context.tr('dashboard.noTripsOnRoad');

    final bg = live
        ? (isDark
            ? const Color(0xFF16301F)
            : const Color(0xFFEAF8EE))
        : (isDark ? HomeV2Tokens.cardDark : const Color(0xFFF3F1EE));
    final fg = live
        ? (isDark ? const Color(0xFF86EFAC) : HomeV2Tokens.success)
        : (isDark ? AppColors.onSidebarMuted : const Color(0xFF6B6560));

    return HomePressScale(
      onTap: () => context.go('/trips'),
      child: Semantics(
        button: true,
        label: label,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: live
                    ? HomeV2Tokens.success.withValues(alpha: isDark ? 0.45 : 0.28)
                    : (isDark ? const Color(0x33FFFFFF) : const Color(0xFFE5E0DA)),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              child: Row(
                children: [
                  _PulseDot(active: live, color: fg),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? AppColors.cream : AppColors.ink,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  if (live) ...[
                    const SizedBox(width: 6),
                    _SlidingTruck(color: fg),
                    const SizedBox(width: 4),
                  ],
                  Icon(Icons.chevron_right_rounded, color: fg, size: 22),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PulseDot extends StatefulWidget {
  const _PulseDot({required this.active, required this.color});
  final bool active;
  final Color color;

  @override
  State<_PulseDot> createState() => _PulseDotState();
}

class _PulseDotState extends State<_PulseDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );
    if (widget.active) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _PulseDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (homeReduceMotion(context)) {
      _c.stop();
      _c.value = 1;
      return;
    }
    if (widget.active && !_c.isAnimating) {
      _c.repeat(reverse: true);
    } else if (!widget.active && _c.isAnimating) {
      _c.stop();
      _c.value = 0.6;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active || homeReduceMotion(context)) {
      return Container(
        width: 10,
        height: 10,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withValues(alpha: widget.active ? 0.9 : 0.45),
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
            color: widget.color.withValues(alpha: t),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.35 * _c.value),
                blurRadius: 8,
                spreadRadius: 1,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SlidingTruck extends StatefulWidget {
  const _SlidingTruck({required this.color});
  final Color color;

  @override
  State<_SlidingTruck> createState() => _SlidingTruckState();
}

class _SlidingTruckState extends State<_SlidingTruck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    if (homeReduceMotion(context)) {
      return Icon(Icons.local_shipping_rounded, size: 18, color: widget.color);
    }
    return SizedBox(
      width: 28,
      height: 18,
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final dx = (rtl ? -1 : 1) * (-4 + _c.value * 8);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: Icon(Icons.local_shipping_rounded, size: 18, color: widget.color),
      ),
    );
  }
}
