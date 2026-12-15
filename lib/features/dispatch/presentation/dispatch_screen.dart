import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/directional_text.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/trip.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/utils/quantity_units.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import '../../trips/presentation/trips_screen.dart';
import '../domain/dispatch_plan.dart';
import 'assign_sheet.dart';

final dispatchSearchProvider = StateProvider<String>((ref) => '');

class DispatchScreen extends ConsumerWidget {
  const DispatchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref
        .watch(sessionProvider)
        .permissions
        .can(AppPermissions.tripsAssign)) {
      return const NoPermissionState();
    }

    final asyncTrips = ref.watch(unassignedTripsProvider);
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);

    return RefreshIndicator(
      color: HomeV2Tokens.brand,
      onRefresh: () async {
        ref.invalidate(unassignedTripsProvider);
        await ref.read(unassignedTripsProvider.future);
      },
      child: asyncTrips.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('dispatch.titleShort'),
              countLabel: context.tr(
                'dispatch.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('dispatch.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (_) {},
              ),
            ),
            const SliverFillRemaining(child: LoadingState()),
          ],
        ),
        error: (_, __) => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('dispatch.titleShort'),
              countLabel: context.tr('dispatch.titleShort'),
              description: context.tr('dispatch.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(unassignedTripsProvider),
              ),
            ),
          ],
        ),
        data: (data) {
          final search =
              ref.watch(dispatchSearchProvider).trim().toLowerCase();
          final groups = DispatchJobGroup.fromTrips(data.items).where((group) {
            if (search.isEmpty) return true;
            final trip = group.trips.first;
            final haystack =
                '${group.job?.reference ?? ''} ${trip.reference ?? ''} ${trip.pickupCity ?? ''} ${trip.deliveryCity ?? ''}'
                    .toLowerCase();
            return haystack.contains(search);
          }).toList();

          final waitingTrips = groups.fold<int>(
            0,
            (sum, group) => sum + group.trips.length,
          );
          final quotedTrucks = groups.fold<int>(
            0,
            (sum, group) =>
                sum +
                (group.job?.quotation?.dispatchTruckCount ??
                    group.trips.length),
          );
          final countLabel = context.tr(
            waitingTrips == 1
                ? 'dispatch.resultCountOne'
                : 'dispatch.resultCountOther',
            {'count': '$waitingTrips'},
          );
          final filteredEmpty = groups.isEmpty && search.isNotEmpty;

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints:
                  const BoxConstraints(maxWidth: HomeLayout.contentMax),
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(
                  parent: BouncingScrollPhysics(),
                ),
                slivers: [
                  GradientHeaderSliver(
                    title: context.tr('dispatch.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('dispatch.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.searchReference'),
                      onChanged: (value) => ref
                          .read(dispatchSearchProvider.notifier)
                          .state = value,
                    ),
                  ),
                  if (filteredEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          24,
                          sidePad,
                          bottomPad,
                        ),
                        child: _EmptyFiltered(
                          onClear: () => ref
                              .read(dispatchSearchProvider.notifier)
                              .state = '',
                        ),
                      ),
                    )
                  else if (groups.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          24,
                          sidePad,
                          bottomPad,
                        ),
                        child: EmptyState(
                          message: context.tr('dispatch.empty'),
                          icon: Icons.assignment_ind_outlined,
                        ),
                      ),
                    )
                  else
                    ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, 0),
                          child: Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _MetricChip(
                                label: context.tr('dispatch.waitingTrips'),
                                value: '$waitingTrips',
                                icon: Icons.route_outlined,
                              ),
                              _MetricChip(
                                label: context.tr('dispatch.waitingJobs'),
                                value: '${groups.length}',
                                icon: Icons.work_outline_rounded,
                              ),
                              _MetricChip(
                                label: context.tr('dispatch.quotedNeed'),
                                value: '$quotedTrucks',
                                icon: Icons.fire_truck_outlined,
                              ),
                            ],
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          16,
                          sidePad,
                          bottomPad,
                        ),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, index) {
                              return Padding(
                                padding: EdgeInsets.only(
                                  bottom: index < groups.length - 1 ? 12 : 0,
                                ),
                                child: HomeSectionStagger(
                                  index: index,
                                  child: _DispatchGroupCard(
                                    group: groups[index],
                                  ),
                                ),
                              );
                            },
                            childCount: groups.length,
                          ),
                        ),
                      ),
                    ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC),
        ),
        boxShadow: HomeV2Tokens.softShadow(isDark),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: HomeV2Tokens.brand),
            const SizedBox(width: 8),
            Text(
              value,
              style: TextStyle(
                color: isDark ? AppColors.cream : AppColors.ink,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DispatchGroupCard extends ConsumerWidget {
  const _DispatchGroupCard({required this.group});

  final DispatchJobGroup group;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final job = group.job;
    final first = group.trips.first;
    final route = routeLabelOf(context, first.pickupCity, first.deliveryCity);
    final quoted = job?.quotation?.dispatchTruckCount ?? group.trips.length;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final origin = (first.pickupCity?.trim().isNotEmpty ?? false)
        ? first.pickupCity!.trim()
        : '—';
    final destination = (first.deliveryCity?.trim().isNotEmpty ?? false)
        ? first.deliveryCity!.trim()
        : '—';

    return TicketCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job?.reference ??
                      first.reference ??
                      context.tr('dispatch.queue'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              StatusPill(status: job?.status ?? first.status),
            ],
          ),
          const SizedBox(height: 10),
          TicketRouteRow(
            origin: origin,
            destination: destination,
            status: 'assigned',
          ),
          const TicketDashedDivider(),
          Text(
            [
              if (route != null) route,
              context.tr('dispatch.quotedTrucks', {
                'count': '$quoted',
                'waiting': '${group.trips.length}',
              }),
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('dispatch.tripsInQueue'),
            style: TextStyle(
              color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
              fontWeight: FontWeight.w700,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          for (var i = 0; i < group.trips.length; i++) ...[
            if (i > 0) const SizedBox(height: 8),
            _TripQueueTile(
              trip: group.trips[i],
              onTap: () => context.go('/trips/${group.trips[i].id}'),
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => showAssignSheet(
                    context,
                    ref,
                    trip: group.trips.first,
                    job: job,
                  ),
                  icon: const Icon(Icons.assignment_turned_in_outlined, size: 18),
                  label: Text(
                    group.assignableNow > 1
                        ? context.tr('dispatch.assignAll', {
                            'count': '${group.assignableNow}',
                          })
                        : context.tr('common.assign'),
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: HomeV2Tokens.amber,
                    foregroundColor: AppColors.ink,
                    minimumSize: const Size(0, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              if (job != null) ...[
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => context.go('/jobs/${job.id}'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HomeV2Tokens.brand,
                    side: const BorderSide(color: HomeV2Tokens.brand),
                    minimumSize: const Size(44, 44),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Icon(Icons.work_outline_rounded, size: 20),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _TripQueueTile extends StatelessWidget {
  const _TripQueueTile({required this.trip, this.onTap});

  final Trip trip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? HomeV2Tokens.cardDark : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: HomeV2Tokens.brand.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.route_outlined,
                  size: 15,
                  color: HomeV2Tokens.brand,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trip.reference ?? context.tr('trips.detailTitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: isDark ? AppColors.cream : AppColors.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      QuantityUnits.tripLoadLabel(
                        context,
                        quantity: trip.plannedQuantity,
                        unit: trip.quantityUnit,
                        weightTons: trip.plannedWeightTons,
                      ),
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
                ),
              ),
              StatusPill(status: trip.status),
              if (onTap != null) ...[
                const SizedBox(width: 2),
                Icon(
                  Icons.chevron_right,
                  size: 18,
                  color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyFiltered extends StatelessWidget {
  const _EmptyFiltered({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(
          Icons.assignment_ind_outlined,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('dispatch.emptyFiltered'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? AppColors.cream : AppColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: onClear,
          child: Text(
            context.tr('dispatch.clearFilters'),
            style: const TextStyle(
              color: HomeV2Tokens.brand,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}
