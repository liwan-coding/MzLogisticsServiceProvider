import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/trip.dart';
import 'home_layout.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Desktop-only “Trips on the road” table (existing trip fields).
class HomeTripsTable extends StatelessWidget {
  const HomeTripsTable({super.key, required this.trips});

  final List<Trip> trips;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final headerStyle = TextStyle(
      color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
      fontWeight: FontWeight.w700,
      fontSize: 12.5,
      letterSpacing: 0.2,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: HomeV2Tokens.softShadow(isDark),
        border: Border.all(
          color: isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.tr('dashboard.tripsOnTheRoad'),
              style: TextStyle(
                color: isDark ? AppColors.cream : AppColors.ink,
                fontSize: HomeLayout.sectionType,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 14),
            if (trips.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Text(
                  context.tr('dashboard.currentTripsEmpty'),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
                    fontWeight: FontWeight.w600,
                    fontSize: HomeLayout.baseType,
                  ),
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Row(
                  children: [
                    Expanded(flex: 2, child: Text(context.tr('dashboard.tableTripCode'), style: headerStyle)),
                    Expanded(flex: 4, child: Text(context.tr('dashboard.tableRoute'), style: headerStyle)),
                    Expanded(flex: 3, child: Text(context.tr('dashboard.tableDriver'), style: headerStyle)),
                    Expanded(flex: 2, child: Text(context.tr('dashboard.tableStatus'), style: headerStyle)),
                    SizedBox(
                      width: 72,
                      child: Text(
                        context.tr('common.view'),
                        style: headerStyle,
                        textAlign: TextAlign.end,
                      ),
                    ),
                  ],
                ),
              ),
              Divider(
                height: 1,
                color: isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC),
              ),
              for (final trip in trips) _TripRow(trip: trip),
            ],
          ],
        ),
      ),
    );
  }
}

class _TripRow extends StatefulWidget {
  const _TripRow({required this.trip});
  final Trip trip;

  @override
  State<_TripRow> createState() => _TripRowState();
}

class _TripRowState extends State<_TripRow> {
  bool _hovered = false;

  String _code(Trip t) {
    final ref = t.reference?.trim();
    if (ref != null && ref.isNotEmpty) return ref;
    if (t.sequence != null) return 'TRP-${t.sequence}';
    return 'TRP-${t.id}';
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

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trip = widget.trip;
    final pickup = (trip.pickupCity?.trim().isNotEmpty ?? false)
        ? trip.pickupCity!.trim()
        : '—';
    final delivery = (trip.deliveryCity?.trim().isNotEmpty ?? false)
        ? trip.deliveryCity!.trim()
        : '—';
    final driver = trip.driver?.name?.trim();
    final status = context.l10n.status(trip.status);
    final ink = isDark ? AppColors.cream : AppColors.ink;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, _hovered ? -1 : 0, 0),
        decoration: BoxDecoration(
          color: _hovered
              ? (isDark
                  ? Colors.white.withValues(alpha: 0.05)
                  : const Color(0x14F97316))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: _hovered && !homeReduceMotion(context)
              ? const [
                  BoxShadow(
                    color: Color(0x140F172A),
                    blurRadius: 12,
                    offset: Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => context.go('/trips/${trip.id}'),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
              child: Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: Text(
                      _code(trip),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 4,
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(
                            pickup,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(horizontal: 6),
                          child: Icon(
                            Icons.local_shipping_rounded,
                            size: 16,
                            color: HomeV2Tokens.orange,
                          ),
                        ),
                        Flexible(
                          child: Text(
                            delivery,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 3,
                    child: Row(
                      children: [
                        CircleAvatar(
                          radius: 14,
                          backgroundColor:
                              HomeV2Tokens.crimson.withValues(alpha: 0.12),
                          child: Text(
                            _initials(driver),
                            style: const TextStyle(
                              color: HomeV2Tokens.crimsonDeep,
                              fontWeight: FontWeight.w800,
                              fontSize: 10,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            (driver == null || driver.isEmpty) ? '—' : driver,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: ink,
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: HomeV2Tokens.orange.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          child: Text(
                            status,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: HomeV2Tokens.orange,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  SizedBox(
                    width: 72,
                    child: Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 40),
                        child: TextButton(
                          onPressed: () => context.go('/trips/${trip.id}'),
                          style: TextButton.styleFrom(
                            foregroundColor: HomeV2Tokens.crimson,
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            minimumSize: const Size(44, 40),
                          ),
                          child: Text(
                            context.tr('common.view'),
                            style: const TextStyle(fontWeight: FontWeight.w800),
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
      ),
    );
  }
}
