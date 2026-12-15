import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Slim full-width strip for trips waiting to start (active − in-transit).
class HomeLiveStrip extends StatelessWidget {
  const HomeLiveStrip({super.key, required this.waitingToStart});

  /// Count of active trips that are not yet [tripsInTransit].
  final int waitingToStart;

  @override
  Widget build(BuildContext context) {
    if (waitingToStart <= 0) return const SizedBox.shrink();

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = context.tr(
      waitingToStart == 1
          ? 'dashboard.tripsWaitingOne'
          : 'dashboard.tripsWaitingOther',
      {'count': '$waitingToStart'},
    );

    final bg = isDark ? const Color(0xFF2A2114) : const Color(0xFFFFF7E8);
    final fg = isDark ? const Color(0xFFFBBF24) : HomeV2Tokens.amber;
    final border = HomeV2Tokens.amber.withValues(alpha: isDark ? 0.45 : 0.32);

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
              border: Border.all(color: border),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
              child: Row(
                children: [
                  _PulseDot(color: fg),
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
                  const SizedBox(width: 6),
                  Icon(Icons.chevron_right, color: fg, size: 22),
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
  const _PulseDot({required this.color});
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
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: widget.color.withValues(alpha: 0.9),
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
