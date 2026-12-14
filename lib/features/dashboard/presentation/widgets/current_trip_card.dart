import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/directional_text.dart';
import '../../../../shared/models/trip.dart';
import 'home_section_stagger.dart';

/// Current trips carousel (85% viewport); muted empty card when none.
class CurrentTripCard extends StatelessWidget {
  const CurrentTripCard({super.key, required this.trips});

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
          const _EmptyTripCard()
        else if (trips.length == 1)
          _TripTile(trip: trips.first)
        else ...[
          SizedBox(
            height: 124,
            child: PageView.builder(
              controller: PageController(viewportFraction: 0.85),
              padEnds: false,
              itemCount: trips.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: EdgeInsetsDirectional.only(
                    end: index == trips.length - 1 ? 0 : 10,
                  ),
                  child: _TripTile(trip: trips[index]),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          _RouteDots(count: trips.length),
        ],
      ],
    );
  }
}

class _RouteDots extends StatelessWidget {
  const _RouteDots({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++) ...[
          if (i > 0) const SizedBox(width: 6),
          DecoratedBox(
            decoration: BoxDecoration(
              color: i == 0
                  ? AppColors.burgundy
                  : AppColors.burgundy.withValues(alpha: 0.25),
              shape: BoxShape.circle,
            ),
            child: const SizedBox(width: 6, height: 6),
          ),
        ],
      ],
    );
  }
}

class _EmptyTripCard extends StatelessWidget {
  const _EmptyTripCard();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1819) : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        child: Row(
          children: [
            Icon(
              Icons.route_outlined,
              color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                context.tr('dashboard.currentTripsEmpty'),
                style: TextStyle(
                  color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TripTile extends StatelessWidget {
  const _TripTile({required this.trip});

  final Trip trip;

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
      child: Semantics(
        button: true,
        label: '$ref, $status',
        child: Material(
          color: isDark ? const Color(0xFF1E1819) : AppColors.white,
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
              ),
              boxShadow: isDark ? null : AppColors.cardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: AppColors.burgundySoft,
                    child: Text(
                      initials,
                      style: const TextStyle(
                        color: AppColors.burgundyDeep,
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
                            color: isDark ? AppColors.cream : AppColors.ink,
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
                  const SizedBox(width: 6),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.brandAmberSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(
                          color: AppColors.burgundyDeep,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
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
