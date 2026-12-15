import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';

/// Notched ticket shell (rounded 20, side notches, soft path shadow).
class TicketCard extends StatelessWidget {
  const TicketCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 14),
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fill = isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white;
    final body = CustomPaint(
      painter: TicketShapePainter(fill: fill, isDark: isDark),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) return body;
    return HomePressScale(onTap: onTap!, child: body);
  }
}

/// Where the truck sits on the route line.
enum TicketTruckPhase { atOrigin, inTransit, atDestination }

TicketTruckPhase ticketTruckPhaseFor(String? status) {
  switch (status) {
    case 'completed':
      return TicketTruckPhase.atDestination;
    case 'in_transit':
    case 'arrived_at_pickup':
    case 'loaded':
    case 'arrived':
    case 'delivered':
      return TicketTruckPhase.inTransit;
    case 'unassigned':
    case 'assigned':
    default:
      return TicketTruckPhase.atOrigin;
  }
}

/// Origin ---truck--- Destination row. Truck position/color follows [status].
class TicketRouteRow extends StatelessWidget {
  const TicketRouteRow({
    super.key,
    required this.origin,
    required this.destination,
    this.status,
    this.citySize = 15,
  });

  final String origin;
  final String destination;
  final String? status;
  final double citySize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = TextStyle(
      color: isDark ? AppColors.cream : AppColors.ink,
      fontWeight: FontWeight.w800,
      fontSize: citySize,
    );
    final phase = ticketTruckPhaseFor(status);
    return Row(
      children: [
        Flexible(
          child: Text(
            origin,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: _RouteTruckTrack(phase: phase),
          ),
        ),
        Flexible(
          child: Text(
            destination,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.end,
            style: style,
          ),
        ),
      ],
    );
  }
}

class _RouteTruckTrack extends StatelessWidget {
  const _RouteTruckTrack({required this.phase});
  final TicketTruckPhase phase;

  @override
  Widget build(BuildContext context) {
    final color = switch (phase) {
      TicketTruckPhase.atOrigin => AppColors.muted,
      TicketTruckPhase.inTransit => HomeV2Tokens.orange,
      TicketTruckPhase.atDestination => HomeV2Tokens.success,
    };
    final dash = switch (phase) {
      TicketTruckPhase.atOrigin =>
        AppColors.muted.withValues(alpha: 0.45),
      TicketTruckPhase.inTransit =>
        HomeV2Tokens.orange.withValues(alpha: 0.55),
      TicketTruckPhase.atDestination =>
        HomeV2Tokens.success.withValues(alpha: 0.5),
    };

    return SizedBox(
      height: 20,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(double.infinity, 2),
            painter: _DashPainter(color: dash),
          ),
          _PhaseTruck(phase: phase, color: color),
        ],
      ),
    );
  }
}

class _PhaseTruck extends StatefulWidget {
  const _PhaseTruck({required this.phase, required this.color});
  final TicketTruckPhase phase;
  final Color color;

  @override
  State<_PhaseTruck> createState() => _PhaseTruckState();
}

class _PhaseTruckState extends State<_PhaseTruck>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnim();
  }

  @override
  void didUpdateWidget(covariant _PhaseTruck oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.phase != widget.phase) _syncAnim();
  }

  void _syncAnim() {
    final move = widget.phase == TicketTruckPhase.inTransit &&
        !homeReduceMotion(context);
    if (move) {
      if (!_c.isAnimating) _c.repeat(reverse: true);
    } else {
      _c.stop();
      _c.value = 0;
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    // Alignment along the track: start = origin, end = destination.
    final alignX = switch (widget.phase) {
      TicketTruckPhase.atOrigin => rtl ? 1.0 : -1.0,
      TicketTruckPhase.inTransit => 0.0,
      TicketTruckPhase.atDestination => rtl ? -1.0 : 1.0,
    };

    Widget icon = Icon(
      Icons.local_shipping_rounded,
      size: 16,
      color: widget.color,
    );

    if (widget.phase == TicketTruckPhase.inTransit &&
        !homeReduceMotion(context)) {
      icon = AnimatedBuilder(
        animation: _c,
        builder: (context, child) {
          final dx = (rtl ? -1 : 1) * (-3 + _c.value * 6);
          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: icon,
      );
    }

    return Align(
      alignment: Alignment(alignX, 0),
      child: icon,
    );
  }
}

/// Horizontal dashed divider between ticket bands.
class TicketDashedDivider extends StatelessWidget {
  const TicketDashedDivider({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 12,
      width: double.infinity,
      child: CustomPaint(
        painter: _DashPainter(
          color: isDark ? const Color(0x44FFFFFF) : AppColors.border,
          horizontal: true,
        ),
      ),
    );
  }
}

class TicketShapePainter extends CustomPainter {
  TicketShapePainter({required this.fill, required this.isDark});
  final Color fill;
  final bool isDark;

  Path _ticket(Size size) {
    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(20),
    );
    final base = Path()..addRRect(rrect);
    final notches = Path()
      ..addOval(
        Rect.fromCircle(center: Offset(0, size.height * 0.55), radius: 9),
      )
      ..addOval(
        Rect.fromCircle(
          center: Offset(size.width, size.height * 0.55),
          radius: 9,
        ),
      );
    return Path.combine(PathOperation.difference, base, notches);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final ticket = _ticket(size);
    if (!isDark) {
      canvas.drawShadow(ticket, const Color(0x330F172A), 10, true);
    }
    canvas.drawPath(ticket, Paint()..color = fill);
    final border = isDark
        ? const Color(0x44FFFFFF)
        : HomeV2Tokens.orange.withValues(alpha: 0.38);
    canvas.drawPath(
      ticket,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
  }

  @override
  bool shouldRepaint(covariant TicketShapePainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.isDark != isDark;
}

class _DashPainter extends CustomPainter {
  _DashPainter({required this.color, this.horizontal = true});
  final Color color;
  final bool horizontal;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.4;
    if (horizontal) {
      var x = 0.0;
      final y = size.height / 2;
      while (x < size.width) {
        canvas.drawLine(Offset(x, y), Offset(x + 4, y), p);
        x += 8;
      }
    } else {
      var y = 0.0;
      final x = size.width / 2;
      while (y < size.height) {
        canvas.drawLine(Offset(x, y), Offset(x, y + 4), p);
        y += 8;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.horizontal != horizontal;
}
