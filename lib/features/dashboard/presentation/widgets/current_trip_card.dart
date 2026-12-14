import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/directional_text.dart';
import '../../../../shared/models/trip.dart';

/// Shows live in-progress trips; hides entirely when [trips] is empty (no fake rows).
class CurrentTripCard extends StatelessWidget {
  const CurrentTripCard({super.key, required this.trips});

  final List<Trip> trips;

  @override
  Widget build(BuildContext context) {
    if (trips.isEmpty) return const SizedBox.shrink();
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
        if (trips.length == 1)
          _TripTile(trip: trips.first)
        else
          SizedBox(
            height: 118,
            child: PageView.builder(
              controller: PageController(viewportFraction: 0.92),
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
      ],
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
    final route = directionalRouteOf(context, trip.pickupCity, trip.deliveryCity);
    final driver = trip.driver?.name?.trim();
    final status = context.l10n.status(trip.status);

    return Semantics(
      button: true,
      label: '$ref, $status',
      child: Material(
        color: isDark ? const Color(0xFF1E1819) : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => context.go('/trips/${trip.id}'),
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
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.burgundySoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        Icons.route_outlined,
                        color: AppColors.burgundyDeep,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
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
                            fontSize: 14,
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
                            fontSize: 12.5,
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
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.brandAmberSoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      child: Text(
                        status,
                        style: const TextStyle(
                          color: AppColors.burgundyDeep,
                          fontSize: 11,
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
}
