import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/page_visuals.dart';
import '../../../core/utils/directional_text.dart';
import '../../../shared/models/trip.dart';
import '../../../shared/utils/quantity_units.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/filter_bar.dart';
import '../../../shared/widgets/icon_well.dart';
import '../../../shared/widgets/info_grid.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/phone_list.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../trips/presentation/trips_screen.dart';
import '../domain/dispatch_plan.dart';
import 'assign_sheet.dart';
import '../../../shared/widgets/sample_preview_banner.dart';
import '../../../shared/samples/sample_data.dart';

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

    return AppPage(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: context.tr('dispatch.title'),
            subtitle: context.tr('dispatch.subtitle'),
          ),
          if (ref.watch(unassignedTripsProvider).maybeWhen(
                data: (page) =>
                    page.items.isNotEmpty &&
                    isSampleEntityId(page.items.first.id),
                orElse: () => false,
              )) ...[
            const SizedBox(height: 12),
            const SamplePreviewBanner(),
          ],
          const SizedBox(height: 12),
          FilterBar(
            children: [
              FilterSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (value) =>
                    ref.read(dispatchSearchProvider.notifier).state = value,
              ),
            ],
          ),
          AsyncBody(
            value: ref.watch(unassignedTripsProvider),
            onRetry: () => ref.invalidate(unassignedTripsProvider),
            isEmpty: (data) => data.isEmpty,
            empty: EmptyState(
              message: context.tr('dispatch.empty'),
              icon: Icons.assignment_ind_outlined,
            ),
            builder: (data) {
              final search = ref
                  .watch(dispatchSearchProvider)
                  .trim()
                  .toLowerCase();
              final groups = DispatchJobGroup.fromTrips(data.items).where((
                group,
              ) {
                if (search.isEmpty) {
                  return true;
                }
                final trip = group.trips.first;
                final haystack =
                    '${group.job?.reference ?? ''} ${trip.reference ?? ''} ${trip.pickupCity ?? ''} ${trip.deliveryCity ?? ''}'
                        .toLowerCase();
                return haystack.contains(search);
              }).toList();
              if (groups.isEmpty) {
                return EmptyState(
                  message: context.tr('dispatch.empty'),
                  icon: Icons.assignment_ind_outlined,
                );
              }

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

              final phone = isPhoneLayout(context);
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Tight strip: trips → jobs → trucks (content-sized, no stretch).
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        MetricCard(
                          label: context.tr('dispatch.waitingTrips'),
                          value: '$waitingTrips',
                          icon: Icons.route_outlined,
                          tone: IconTone.coral,
                          tight: true,
                        ),
                        MetricCard(
                          label: context.tr('dispatch.waitingJobs'),
                          value: '${groups.length}',
                          icon: Icons.work_outline_rounded,
                          tone: IconTone.warning,
                          tight: true,
                        ),
                        MetricCard(
                          label: context.tr('dispatch.quotedNeed'),
                          value: '$quotedTrucks',
                          icon: Icons.fire_truck_outlined,
                          tone: IconTone.teal,
                          tight: true,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: phone ? 12 : 14),
                  for (var i = 0; i < groups.length; i++) ...[
                    if (i > 0) SizedBox(height: phone ? 12 : 12),
                    _DispatchGroupCard(group: groups[i]),
                  ],
                ],
              );
            },
          ),
        ],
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
    final phone = isPhoneLayout(context);

    final header = Padding(
      padding: EdgeInsets.fromLTRB(phone ? 14 : 16, phone ? 14 : 16, phone ? 14 : 16, phone ? 10 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconWell(
            icon: Icons.assignment_ind_outlined,
            tone: IconTone.warning,
            size: phone ? IconWellSize.sm : IconWellSize.md,
          ),
          SizedBox(width: phone ? 10 : 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job?.reference ??
                      first.reference ??
                      context.tr('dispatch.queue'),
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: phone ? 15 : null,
                      ),
                ),
                SizedBox(height: phone ? 6 : 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    StatusBadge(status: job?.status ?? first.status),
                    if (route != null)
                      DetailChip(
                        label: route,
                        icon: Icons.route_outlined,
                      ),
                    DetailChip(
                      label: context.tr('dispatch.quotedTrucks', {
                        'count': '$quoted',
                        'waiting': '${group.trips.length}',
                      }),
                      icon: Icons.local_shipping_outlined,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final tripSectionLabel = Padding(
      padding: EdgeInsets.fromLTRB(phone ? 14 : 16, 0, phone ? 14 : 16, phone ? 4 : 8),
      child: Text(
        context.tr('dispatch.tripsInQueue'),
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
              color: AppColors.muted,
              fontWeight: FontWeight.w600,
              fontSize: phone ? 12 : null,
            ),
      ),
    );

    final actions = Padding(
      padding: EdgeInsets.fromLTRB(phone ? 14 : 16, phone ? 10 : 8, phone ? 14 : 16, phone ? 14 : 16),
      child: phone
          ? Row(
              children: [
                Expanded(
                  child: AppButton(
                    label: group.assignableNow > 1
                        ? context.tr('dispatch.assignAll', {
                            'count': '${group.assignableNow}',
                          })
                        : context.tr('common.assign'),
                    amber: true,
                    icon: Icons.assignment_turned_in_outlined,
                    onPressed: () => showAssignSheet(
                      context,
                      ref,
                      trip: group.trips.first,
                      job: job,
                    ),
                  ),
                ),
                if (job != null) ...[
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: context.tr('dispatch.openJob'),
                    onPressed: () => context.go('/jobs/${job.id}'),
                    icon: const Icon(Icons.work_outline_rounded),
                  ),
                ],
              ],
            )
          : Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                AppButton(
                  label: group.assignableNow > 1
                      ? context.tr('dispatch.assignAll', {
                          'count': '${group.assignableNow}',
                        })
                      : context.tr('common.assign'),
                  amber: true,
                  icon: Icons.assignment_turned_in_outlined,
                  onPressed: () => showAssignSheet(
                    context,
                    ref,
                    trip: group.trips.first,
                    job: job,
                  ),
                ),
                if (job != null)
                  AppButton(
                    label: context.tr('dispatch.openJob'),
                    outlined: true,
                    icon: Icons.work_outline_rounded,
                    onPressed: () => context.go('/jobs/${job.id}'),
                  ),
              ],
            ),
    );

    if (phone) {
      // One inset shell only — header + hairline trip rows (no nested cards).
      return DecoratedBox(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              tripSectionLabel,
              for (var i = 0; i < group.trips.length; i++) ...[
                if (i > 0)
                  const Divider(
                    height: 1,
                    thickness: 1,
                    indent: 52,
                    endIndent: 12,
                    color: AppColors.border,
                  ),
                _TripQueueTile(
                  trip: group.trips[i],
                  onTap: () => context.go('/trips/${group.trips[i].id}'),
                ),
              ],
              const Divider(height: 1, color: AppColors.border),
              actions,
            ],
          ),
        ),
      );
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          header,
          tripSectionLabel,
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                for (final trip in group.trips) ...[
                  _TripQueueTile(
                    trip: trip,
                    onTap: () => context.go('/trips/${trip.id}'),
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          ),
          actions,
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
    final phone = isPhoneLayout(context);
    final row = Padding(
      padding: EdgeInsets.symmetric(
        horizontal: phone ? 14 : 12,
        vertical: phone ? 12 : 12,
      ),
      child: Row(
        children: [
          Container(
            width: phone ? 28 : 32,
            height: phone ? 28 : 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: IconTone.success.background,
              borderRadius: BorderRadius.circular(phone ? 8 : 10),
            ),
            child: Icon(
              Icons.route_outlined,
              size: phone ? 15 : 18,
              color: IconTone.success.foreground,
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
                    fontWeight: FontWeight.w600,
                    fontSize: phone ? 14 : null,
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
                    color: AppColors.muted,
                    fontSize: phone ? 12 : 13,
                  ),
                ),
              ],
            ),
          ),
          StatusBadge(status: trip.status),
          if (onTap != null) ...[
            const SizedBox(width: 2),
            Icon(
              phoneChevronOf(context),
              size: 20,
              color: AppColors.muted.withValues(alpha: 0.85),
            ),
          ],
        ],
      ),
    );

    if (phone) {
      return Material(
        color: AppColors.white,
        child: InkWell(onTap: onTap, child: row),
      );
    }

    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: row,
      ),
    );
  }
}
