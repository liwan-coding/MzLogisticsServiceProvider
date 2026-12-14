import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/directional_text.dart';
import '../../../../shared/models/trip.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Ticket-style current trips deck (perforation + stub); carousel when many.
class HomeTicketTripCard extends StatelessWidget {
  const HomeTicketTripCard({super.key, required this.trips});

  final List<Trip> trips;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('dashboard.currentTrips'),
          style: TextStyle(
            color: isDark ? AppColors.cream : AppColors.ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (trips.isEmpty)
          const _EmptyTicket()
        else if (trips.length == 1)
          _Ticket(trip: trips.first)
        else ...[
          SizedBox(
            height: 132,
            child: PageView.builder(
              controller: PageController(viewportFraction: 0.88),
              padEnds: false,
              itemCount: trips.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: index == trips.length - 1 ? 0 : 10,
                  ),
                  child: _Ticket(trip: trips[index], depth: index == 0),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < trips.length; i++) ...[
                if (i > 0) const SizedBox(width: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: i == 0
                        ? HomeV2Tokens.brand
                        : HomeV2Tokens.brand.withValues(alpha: 0.25),
                    shape: BoxShape.circle,
                  ),
                  child: const SizedBox(width: 6, height: 6),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _EmptyTicket extends StatelessWidget {
  const _EmptyTicket();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return CustomPaint(
      painter: _TicketBorderPainter(
        fill: isDark ? HomeV2Tokens.cardDark : AppColors.white,
        border: isDark ? const Color(0x33FFFFFF) : AppColors.border,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            Icon(
              Icons.confirmation_number_outlined,
              color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.tr('dashboard.currentTripsEmpty'),
                style: TextStyle(
                  color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket({required this.trip, this.depth = true});

  final Trip trip;
  final bool depth;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ref = (trip.reference?.trim().isNotEmpty ?? false)
        ? trip.reference!.trim()
        : '—';
    final route =
        directionalRouteOf(context, trip.pickupCity, trip.deliveryCity);
    final driver = trip.driver?.name?.trim();
    final status = context.l10n.status(trip.status);
    final initials = _initials(driver);

    return HomePressScale(
      onTap: () => context.go('/trips/${trip.id}'),
      child: DecoratedBox(
        decoration: BoxDecoration(
          boxShadow: depth ? HomeV2Tokens.softShadow(isDark) : null,
        ),
        child: CustomPaint(
          painter: _TicketBorderPainter(
            fill: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
            border: isDark ? const Color(0x33FFFFFF) : AppColors.border,
            accent: HomeV2Tokens.orange,
          ),
          child: IntrinsicHeight(
            child: Row(
              children: [
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 22,
                          backgroundColor:
                              HomeV2Tokens.crimson.withValues(alpha: 0.12),
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: HomeV2Tokens.crimsonDeep,
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                ref,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      isDark ? AppColors.cream : AppColors.ink,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                route,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.onSidebarMuted
                                      : AppColors.inkGray,
                                  fontSize: 12,
                                ),
                              ),
                              if (driver != null && driver.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  driver,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: isDark
                                        ? AppColors.onSidebarMuted
                                        : AppColors.muted,
                                    fontSize: 11.5,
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
                SizedBox(
                  width: 12,
                  child: CustomPaint(
                    painter: _PerforationPainter(
                      color: isDark
                          ? const Color(0x44FFFFFF)
                          : AppColors.border,
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
                SizedBox(
                  width: 76,
                  child: Center(
                    child: RotatedBox(
                      quarterTurns: 3,
                      child: Text(
                        status.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: HomeV2Tokens.orange,
                          fontWeight: FontWeight.w800,
                          fontSize: 10.5,
                          letterSpacing: 0.6,
                        ),
                      ),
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

  String _initials(String? name) {
    final parts =
        (name ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    if (parts.isEmpty) return 'DR';
    final list = parts.toList();
    if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
    return '${list.first.substring(0, 1)}${list.last.substring(0, 1)}'
        .toUpperCase();
  }
}

class _TicketBorderPainter extends CustomPainter {
  _TicketBorderPainter({
    required this.fill,
    required this.border,
    this.accent,
  });

  final Color fill;
  final Color border;
  final Color? accent;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(16),
    );
    canvas.drawRRect(r, Paint()..color = fill);
    canvas.drawRRect(
      r,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    if (accent != null) {
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(0, 0, 5, size.height),
          topLeft: const Radius.circular(16),
          bottomLeft: const Radius.circular(16),
        ),
        Paint()..color = accent!,
      );
    }
    // Side notches
    final notch = Paint()..color = fill;
    final notchBorder = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    void notchAt(double y) {
      canvas.drawCircle(Offset(0, y), 7, notch);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(0, y), radius: 7),
        -1.2,
        2.4,
        false,
        notchBorder,
      );
      canvas.drawCircle(Offset(size.width, y), 7, notch);
      canvas.drawArc(
        Rect.fromCircle(center: Offset(size.width, y), radius: 7),
        1.9,
        2.4,
        false,
        notchBorder,
      );
    }

    notchAt(size.height * 0.5);
  }

  @override
  bool shouldRepaint(covariant _TicketBorderPainter oldDelegate) =>
      oldDelegate.fill != fill ||
      oldDelegate.border != border ||
      oldDelegate.accent != accent;
}

class _PerforationPainter extends CustomPainter {
  _PerforationPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.2
      ..style = PaintingStyle.stroke;
    const dash = 4.0;
    var y = 10.0;
    while (y < size.height - 10) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + dash), paint);
      y += dash + 4;
    }
  }

  @override
  bool shouldRepaint(covariant _PerforationPainter oldDelegate) =>
      oldDelegate.color != color;
}
