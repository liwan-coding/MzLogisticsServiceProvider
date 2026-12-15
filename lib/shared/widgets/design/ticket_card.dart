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

/// Origin ---truck--- Destination row.
class TicketRouteRow extends StatelessWidget {
  const TicketRouteRow({
    super.key,
    required this.origin,
    required this.destination,
    this.citySize = 15,
  });

  final String origin;
  final String destination;
  final double citySize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = TextStyle(
      color: isDark ? AppColors.cream : AppColors.ink,
      fontWeight: FontWeight.w800,
      fontSize: citySize,
    );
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
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(double.infinity, 2),
                  painter: _DashPainter(
                    color: HomeV2Tokens.orange.withValues(alpha: 0.55),
                  ),
                ),
                const Icon(
                  Icons.local_shipping_rounded,
                  size: 16,
                  color: HomeV2Tokens.orange,
                ),
              ],
            ),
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
