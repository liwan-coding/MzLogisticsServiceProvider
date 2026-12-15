import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/trip.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Mockup ticket: route + driver + stub chevron + 1/N.
class HomeTicketTripCard extends StatelessWidget {
  const HomeTicketTripCard({
    super.key,
    required this.trips,
    /// Wide: ~2 visible tickets + arrows; hide 1/1 when single.
    this.wide = false,
    /// Stretch to fill equal-height row cells (desktop).
    this.fillHeight = false,
  });

  final List<Trip> trips;
  final bool wide;
  final bool fillHeight;

  @override
  Widget build(BuildContext context) {
    if (trips.isEmpty) {
      return fillHeight
          ? const SizedBox.expand(child: _EmptyTicket())
          : const _EmptyTicket();
    }
    return _TicketPager(
      trips: trips,
      wide: wide,
      fillHeight: fillHeight,
    );
  }
}

class _TicketPager extends StatefulWidget {
  const _TicketPager({
    required this.trips,
    required this.wide,
    this.fillHeight = false,
  });
  final List<Trip> trips;
  final bool wide;
  final bool fillHeight;

  @override
  State<_TicketPager> createState() => _TicketPagerState();
}

class _TicketPagerState extends State<_TicketPager> {
  late PageController _controller;
  var _index = 0;

  double get _fraction =>
      widget.wide && widget.trips.length > 1 ? 0.55 : 1.0;

  @override
  void initState() {
    super.initState();
    _controller = PageController(viewportFraction: _fraction);
  }

  @override
  void didUpdateWidget(covariant _TicketPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextFrac = _fraction;
    if (_controller.viewportFraction != nextFrac) {
      final old = _controller;
      _controller = PageController(
        initialPage: _index,
        viewportFraction: nextFrac,
      );
      old.dispose();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = (_index + delta).clamp(0, widget.trips.length - 1);
    _controller.animateToPage(
      next,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final trips = widget.trips;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final multi = trips.length > 1;
    final wide = widget.wide;
    // Desktop equal-height row only — never bleed into mobile/tablet chrome.
    final desktop = widget.fillHeight;

    final pager = Stack(
      alignment: Alignment.center,
      children: [
        PageView.builder(
          controller: _controller,
          clipBehavior: Clip.none,
          padEnds: !wide,
          itemCount: trips.length,
          onPageChanged: (i) => setState(() => _index = i),
          itemBuilder: (context, i) {
            final ticket = _Ticket(
              trip: trips[i],
              constrainRoute: wide,
              // Large type / spaceBetween only on desktop fill row.
              largeType: desktop,
            );
            return Padding(
              padding: EdgeInsets.fromLTRB(
                wide ? 6 : 4,
                wide ? 6 : 4,
                wide ? 6 : 4,
                wide ? 6 : 4,
              ),
              child: ticket,
            );
          },
        ),
        // Arrows: desktop breakpoint only.
        if (desktop && multi) ...[
          PositionedDirectional(
            start: 0,
            child: _PagerArrow(
              icon: Icons.chevron_left_rounded,
              enabled: _index > 0,
              onTap: () => _go(-1),
            ),
          ),
          PositionedDirectional(
            end: 0,
            child: _PagerArrow(
              icon: Icons.chevron_right_rounded,
              enabled: _index < trips.length - 1,
              onTap: () => _go(1),
            ),
          ),
        ],
      ],
    );

    // Mobile: small centered 1/N pill, hidden when single.
    // Desktop: plain 1/N under arrows when multi. Tablet: no indicator.
    final List<Widget> chrome;
    if (!wide && multi) {
      chrome = [
        const SizedBox(height: 8),
        Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
              borderRadius: BorderRadius.circular(999),
              boxShadow: HomeV2Tokens.softShadow(isDark),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              child: Text(
                '${_index + 1} / ${trips.length}',
                style: TextStyle(
                  color: isDark ? AppColors.cream : AppColors.inkGray,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          ),
        ),
      ];
    } else if (desktop && multi) {
      chrome = [
        const SizedBox(height: 8),
        Center(
          child: Text(
            '${_index + 1} / ${trips.length}',
            style: TextStyle(
              color: isDark ? AppColors.cream : AppColors.inkGray,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
        ),
      ];
    } else {
      chrome = const [];
    }

    // Compact mobile height; taller only for wide/desktop fill.
    final pagerH = desktop ? 188.0 : (wide ? 136.0 : 112.0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: double.infinity,
          height: pagerH,
          child: pager,
        ),
        ...chrome,
      ],
    );
  }
}

class _PagerArrow extends StatelessWidget {
  const _PagerArrow({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: (isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white)
          .withValues(alpha: enabled ? 0.95 : 0.55),
      shape: const CircleBorder(),
      elevation: enabled ? 2 : 0,
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: enabled ? onTap : null,
        mouseCursor:
            enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
        child: SizedBox(
          width: 36,
          height: 36,
          child: Icon(
            icon,
            size: 22,
            color: enabled
                ? (isDark ? AppColors.cream : AppColors.ink)
                : AppColors.muted,
          ),
        ),
      ),
    );
  }
}

class _EmptyTicket extends StatelessWidget {
  const _EmptyTicket();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: HomeV2Tokens.softShadow(isDark),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Text(
          context.tr('dashboard.currentTripsEmpty'),
          style: TextStyle(
            color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _Ticket extends StatelessWidget {
  const _Ticket({
    required this.trip,
    this.constrainRoute = false,
    this.largeType = false,
  });
  final Trip trip;
  final bool constrainRoute;
  final bool largeType;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pickup = (trip.pickupCity?.trim().isNotEmpty ?? false)
        ? trip.pickupCity!.trim()
        : '—';
    final delivery = (trip.deliveryCity?.trim().isNotEmpty ?? false)
        ? trip.deliveryCity!.trim()
        : '—';
    final driver = trip.driver?.name?.trim();
    final status = context.l10n.status(trip.status);
    final initials = _initials(driver);
    final fill = isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white;

    final route = _RouteRow(
      pickup: pickup,
      delivery: delivery,
      citySize: largeType ? 24 : 14,
    );

    return HomePressScale(
      onTap: () => context.go('/trips/${trip.id}'),
      child: CustomPaint(
        painter: _TicketPainter(fill: fill, isDark: isDark),
        child: Padding(
          padding: EdgeInsets.fromLTRB(18, largeType ? 16 : 10, 6, largeType ? 16 : 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  // Compact mobile: center stack. Desktop fill: spaceBetween.
                  mainAxisAlignment: largeType
                      ? MainAxisAlignment.spaceBetween
                      : MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: constrainRoute
                              ? Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 360),
                                    child: route,
                                  ),
                                )
                              : route,
                        ),
                        const SizedBox(width: 6),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: HomeV2Tokens.orange.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: Text(
                              status,
                              style: TextStyle(
                                color: HomeV2Tokens.orange,
                                fontWeight: FontWeight.w800,
                                fontSize: largeType ? 12.5 : 11,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (!largeType) const SizedBox(height: 8),
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 16,
                          backgroundColor:
                              HomeV2Tokens.crimson.withValues(alpha: 0.12),
                          child: Text(
                            initials,
                            style: const TextStyle(
                              color: HomeV2Tokens.crimsonDeep,
                              fontWeight: FontWeight.w800,
                              fontSize: 11,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.tr('dashboard.driverLabel'),
                                style: TextStyle(
                                  color: isDark
                                      ? AppColors.onSidebarMuted
                                      : AppColors.muted,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                (driver == null || driver.isEmpty)
                                    ? '—'
                                    : driver,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color:
                                      isDark ? AppColors.cream : AppColors.ink,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(
                width: 12,
                child: CustomPaint(
                  painter: _PerforationPainter(
                    color: isDark ? const Color(0x44FFFFFF) : AppColors.border,
                  ),
                ),
              ),
              const SizedBox(
                width: 36,
                child: Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.muted,
                  size: 26,
                ),
              ),
            ],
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

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.pickup,
    required this.delivery,
    this.citySize = 14,
  });
  final String pickup;
  final String delivery;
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
            pickup,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: style,
          ),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Stack(
              alignment: Alignment.center,
              children: [
                CustomPaint(
                  size: const Size(double.infinity, 2),
                  painter: _RouteDashPainter(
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
            delivery,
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

class _TicketPainter extends CustomPainter {
  _TicketPainter({required this.fill, required this.isDark});
  final Color fill;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(18));
    final path = Path()..addRRect(rrect);
    // Side notches
    path.addOval(
      Rect.fromCircle(center: Offset(0, size.height * 0.58), radius: 9),
    );
    path.addOval(
      Rect.fromCircle(center: Offset(size.width, size.height * 0.58), radius: 9),
    );
    final ticket = Path.combine(PathOperation.difference, Path()..addRRect(rrect), Path()
      ..addOval(Rect.fromCircle(center: Offset(0, size.height * 0.58), radius: 9))
      ..addOval(Rect.fromCircle(
          center: Offset(size.width, size.height * 0.58), radius: 9)));

    // No drawShadow — PageView/parent clips make it a rectangular box under
    // the notches. Depth comes from a soft path-following stroke only.
    canvas.drawPath(ticket, Paint()..color = fill);
    final border = isDark
        ? const Color(0x44FFFFFF)
        : HomeV2Tokens.orange.withValues(alpha: 0.42);
    canvas.drawPath(
      ticket,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(covariant _TicketPainter oldDelegate) =>
      oldDelegate.fill != fill || oldDelegate.isDark != isDark;
}

class _PerforationPainter extends CustomPainter {
  _PerforationPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.3;
    var y = 10.0;
    while (y < size.height - 10) {
      canvas.drawLine(Offset(size.width / 2, y), Offset(size.width / 2, y + 4), p);
      y += 8;
    }
  }

  @override
  bool shouldRepaint(covariant _PerforationPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _RouteDashPainter extends CustomPainter {
  _RouteDashPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.6;
    var x = 0.0;
    while (x < size.width) {
      canvas.drawLine(
        Offset(x, size.height / 2),
        Offset(x + 4, size.height / 2),
        p,
      );
      x += 8;
    }
  }

  @override
  bool shouldRepaint(covariant _RouteDashPainter oldDelegate) =>
      oldDelegate.color != color;
}
