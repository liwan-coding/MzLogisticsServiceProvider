import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';

/// Compact status pill with brand colors for list tickets.
class StatusPill extends StatelessWidget {
  const StatusPill({
    super.key,
    required this.status,
    this.label,
    this.compact = true,
  });

  final String? status;
  final String? label;
  final bool compact;

  static Color colorFor(String? status) {
    switch (status) {
      case 'unassigned':
      case 'cancelled':
      case 'expired':
      case 'rejected':
      case 'withdrawn':
      case 'failed':
      case 'void':
        return HomeV2Tokens.crimson;
      case 'assigned':
      case 'published':
      case 'submitted':
      case 'pending_dispatch':
      case 'maintenance':
      case 'pending_activation':
      case 'pending':
      case 'processing':
      case 'issued':
      case 'payout_reserved':
        return HomeV2Tokens.amber;
      case 'in_transit':
      case 'arrived_at_pickup':
      case 'loaded':
      case 'arrived':
      case 'delivered':
      case 'quoted':
      case 'in_progress':
      case 'on_trip':
      case 'in_use':
      case 'job_earning':
      case 'unread':
        return HomeV2Tokens.orange;
      case 'completed':
      case 'awarded':
      case 'accepted':
      case 'available':
      case 'active':
      case 'paid':
      case 'earning_released':
      case 'read':
        return HomeV2Tokens.success;
      case 'inactive':
      case 'unavailable':
        return AppColors.muted;
      default:
        return AppColors.muted;
    }
  }

  bool get _moving {
    final s = status;
    return s == 'in_transit' ||
        s == 'arrived_at_pickup' ||
        s == 'loaded' ||
        s == 'arrived' ||
        s == 'delivered';
  }

  @override
  Widget build(BuildContext context) {
    final color = colorFor(status);
    final text = label ?? context.l10n.status(status);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 10 : 12,
          vertical: compact ? 4 : 6,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_moving) ...[
              _MovingDot(color: color),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w800,
                  fontSize: compact ? 11 : 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MovingDot extends StatefulWidget {
  const _MovingDot({required this.color});
  final Color color;

  @override
  State<_MovingDot> createState() => _MovingDotState();
}

class _MovingDotState extends State<_MovingDot>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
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
      return Icon(Icons.local_shipping_rounded, size: 12, color: widget.color);
    }
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final dx = -2 + _c.value * 4;
        return Transform.translate(
          offset: Offset(dx, 0),
          child: child,
        );
      },
      child: Icon(Icons.local_shipping_rounded, size: 12, color: widget.color),
    );
  }
}
