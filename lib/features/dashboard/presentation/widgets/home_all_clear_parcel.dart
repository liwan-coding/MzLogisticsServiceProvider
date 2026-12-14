import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_v2_tokens.dart';

/// Mockup "All clear" cream card with parcel + check badge (CustomPainter).
class HomeAllClearParcel extends StatelessWidget {
  const HomeAllClearParcel({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : const Color(0xFFFFF4E8),
        borderRadius: BorderRadius.circular(22),
        boxShadow: HomeV2Tokens.softShadow(isDark),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 12, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        context.tr('dashboard.allClearTitle'),
                        style: TextStyle(
                          color: isDark ? AppColors.cream : AppColors.ink,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.auto_awesome,
                        size: 16,
                        color: HomeV2Tokens.orange,
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('dashboard.allClearBody'),
                    style: TextStyle(
                      color: isDark
                          ? AppColors.onSidebarMuted
                          : AppColors.inkGray,
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(
              width: 88,
              height: 78,
              child: CustomPaint(painter: _ParcelPainter()),
            ),
          ],
        ),
      ),
    );
  }
}

class _ParcelPainter extends CustomPainter {
  const _ParcelPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final box = Paint()..color = const Color(0xFFE8C9A0);
    final tape = Paint()
      ..color = HomeV2Tokens.crimson
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final r = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.12, size.height * 0.18, size.width * 0.7, size.height * 0.62),
      const Radius.circular(8),
    );
    canvas.drawRRect(r, box);
    canvas.drawRRect(
      r,
      Paint()
        ..color = const Color(0xFFB8895A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
    final cx = size.width * 0.47;
    final cy = size.height * 0.48;
    canvas.drawLine(Offset(cx - 12, cy - 12), Offset(cx + 12, cy + 12), tape);
    canvas.drawLine(Offset(cx + 12, cy - 12), Offset(cx - 12, cy + 12), tape);

    // Green check badge
    final badgeC = Offset(size.width * 0.78, size.height * 0.28);
    canvas.drawCircle(badgeC, 12, Paint()..color = HomeV2Tokens.success);
    final check = Paint()
      ..color = AppColors.white
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(
      Path()
        ..moveTo(badgeC.dx - 5, badgeC.dy)
        ..lineTo(badgeC.dx - 1, badgeC.dy + 4)
        ..lineTo(badgeC.dx + 6, badgeC.dy - 4),
      check,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
