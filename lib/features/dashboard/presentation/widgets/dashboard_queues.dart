import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/api/paginated.dart';
import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/utils/directional_text.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/page_visuals.dart';
import '../../../../shared/models/job.dart';
import '../../../../shared/models/shipment.dart';
import '../../../../shared/models/trip.dart';
import '../../../../shared/providers/session_provider.dart';
import '../../../../shared/widgets/equal_grid.dart';
import '../../../../shared/widgets/icon_well.dart';
import '../../../../shared/widgets/phone_list.dart';
import '../../../../shared/widgets/status_badge.dart';
import '../../../../shared/samples/sample_filters.dart';
import '../sample_dashboard.dart';
import 'dashboard_kpi.dart';

final dashboardOpenShipmentsProvider =
    FutureProvider.autoDispose<Paginated<Shipment>>((ref) async {
  final page = await ref
      .watch(shipmentRepositoryProvider)
      .list(status: 'published', page: 1);
  return resolveFilteredPage(
    live: page,
    samples: sampleShipments(),
    page: 1,
    matches: (item) => matchesStatus(item.status, 'published'),
  );
});

final dashboardActiveJobsProvider =
    FutureProvider.autoDispose<Paginated<TransportJob>>((ref) async {
  final page = await ref.watch(jobRepositoryProvider).list(page: 1);
  return resolveFilteredPage(
    live: page,
    samples: sampleJobs(),
    page: 1,
    matches: (item) =>
        item.status == 'pending_dispatch' || item.status == 'in_progress',
  );
});

final dashboardTransitTripsProvider =
    FutureProvider.autoDispose<Paginated<Trip>>((ref) async {
  final page = await ref
      .watch(tripRepositoryProvider)
      .list(status: 'in_transit', page: 1, perPage: 5);
  return resolveFilteredPage(
    live: page,
    samples: sampleTransitTripsList(),
    page: 1,
    perPage: 5,
    matches: (item) => matchesStatus(item.status, 'in_transit'),
  );
});

class DashboardQueueGrid extends StatelessWidget {
  const DashboardQueueGrid({
    super.key,
    required this.showShipments,
    required this.showJobs,
    required this.showTrips,
  });

  final bool showShipments;
  final bool showJobs;
  final bool showTrips;

  @override
  Widget build(BuildContext context) {
    final panels = <Widget>[
      if (showShipments) const _ShipmentQueue(),
      if (showJobs) const _JobQueue(),
      if (showTrips) const _TripQueue(),
    ];
    if (panels.isEmpty) {
      return const SizedBox.shrink();
    }
    final phone = isPhoneLayout(context);
    return EqualGrid(
      minItemWidth: phone ? 280 : 320,
      maxColumns: phone ? 1 : 3,
      gap: phone ? 10 : 16,
      children: panels,
    );
  }
}

class _ShipmentQueue extends ConsumerWidget {
  const _ShipmentQueue();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(dashboardOpenShipmentsProvider);
    return _QueueCard(
      title: context.tr('dashboard.openQueue'),
      icon: Icons.local_shipping_outlined,
      tone: IconTone.teal,
      onViewAll: () => context.go('/shipments'),
      onRetry: () => ref.invalidate(dashboardOpenShipmentsProvider),
      value: value,
      items: (data) {
        return data.items.take(5).map((item) {
          return _QueueRowData(
            title: _reference(item.reference),
            icon: Icons.local_shipping_outlined,
            meta: _queueMeta(
              context,
              null,
              item.pickupCity,
              item.deliveryCity,
            ),
            status: item.status,
            onTap: () => _openOrSampleSnack(
              context,
              id: item.id,
              path: '/shipments/${item.id}',
            ),
          );
        }).toList();
      },
    );
  }
}

class _JobQueue extends ConsumerWidget {
  const _JobQueue();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(dashboardActiveJobsProvider);
    return _QueueCard(
      title: context.tr('dashboard.activeJobsQueue'),
      icon: Icons.work_outline_rounded,
      tone: IconTone.warning,
      onViewAll: () => context.go('/jobs'),
      onRetry: () => ref.invalidate(dashboardActiveJobsProvider),
      value: value,
      items: (data) {
        return data.items
            .where(
              (job) =>
                  job.status == 'pending_dispatch' ||
                  job.status == 'in_progress',
            )
            .take(5)
            .map((job) {
              return _QueueRowData(
                title: _reference(job.reference),
                icon: Icons.work_outline_rounded,
                meta: _queueMeta(
                  context,
                  null,
                  job.shipment?.pickupCity,
                  job.shipment?.deliveryCity,
                ),
                status: job.status,
                onTap: () => _openOrSampleSnack(
                  context,
                  id: job.id,
                  path: '/jobs/${job.id}',
                ),
              );
            })
            .toList();
      },
    );
  }
}

class _TripQueue extends ConsumerWidget {
  const _TripQueue();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(dashboardTransitTripsProvider);
    return _QueueCard(
      title: context.tr('dashboard.transitQueue'),
      icon: Icons.route_outlined,
      tone: IconTone.success,
      onViewAll: () => context.go('/trips'),
      onRetry: () => ref.invalidate(dashboardTransitTripsProvider),
      value: value,
      items: (data) {
        return data.items.take(5).map((trip) {
          return _QueueRowData(
            title: _reference(trip.reference),
            icon: Icons.route_outlined,
            meta: _queueMeta(
              context,
              trip.driver?.name,
              trip.pickupCity,
              trip.deliveryCity,
            ),
            status: trip.status,
            onTap: () => _openOrSampleSnack(
              context,
              id: trip.id,
              path: '/trips/${trip.id}',
            ),
          );
        }).toList();
      },
    );
  }
}

class _QueueRowData {
  const _QueueRowData({
    required this.title,
    required this.icon,
    required this.meta,
    required this.status,
    required this.onTap,
  });

  final String title;
  final IconData icon;
  final String meta;
  final String? status;
  final VoidCallback onTap;
}

class _QueueCard<T> extends StatelessWidget {
  const _QueueCard({
    required this.title,
    required this.icon,
    required this.tone,
    required this.onViewAll,
    required this.onRetry,
    required this.value,
    required this.items,
  });

  final String title;
  final IconData icon;
  final IconTone tone;
  final VoidCallback onViewAll;
  final VoidCallback onRetry;
  final AsyncValue<T> value;
  final List<_QueueRowData> Function(T data) items;

  @override
  Widget build(BuildContext context) {
    final viewAll = context.tr('dashboard.viewAll');
    final theme = Theme.of(context);
    return DecoratedBox(
      decoration: dashboardSurfaceDecoration,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconWell(
                  icon: icon,
                  tone: IconTone.muted,
                  size: IconWellSize.sm,
                  quiet: true,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onViewAll,
                  style: TextButton.styleFrom(minimumSize: const Size(48, 48)),
                  child: Text(viewAll, semanticsLabel: '$viewAll, $title'),
                ),
              ],
            ),
            value.when(
              skipLoadingOnReload: true,
              loading: () => Semantics(
                label: context.tr('common.loading'),
                child: const _QueuePlaceholder(),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
                child: Column(
                  children: [
                    Text(
                      context.tr('common.error'),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: onRetry,
                      child: Text(context.tr('common.retry')),
                    ),
                  ],
                ),
              ),
              data: (data) {
                final rows = items(data);
                if (rows.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.fromLTRB(0, 20, 8, 20),
                    child: Text(
                      context.tr('dashboard.queueEmpty'),
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                        height: 1.4,
                      ),
                    ),
                  );
                }
                return Column(
                  children: [
                    for (var index = 0; index < rows.length; index++)
                      DecoratedBox(
                        decoration: BoxDecoration(
                          border: index == rows.length - 1
                              ? null
                              : const Border(
                                  bottom: BorderSide(color: AppColors.border),
                                ),
                        ),
                        child: _QueueRow(row: rows[index]),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _QueuePlaceholder extends StatelessWidget {
  const _QueuePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 8, 8, 8),
      child: Column(
        children: [
          for (var index = 0; index < 3; index++)
            Container(
              height: 14,
              margin: const EdgeInsets.symmetric(vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}

class _QueueRow extends StatelessWidget {
  const _QueueRow({required this.row});

  final _QueueRowData row;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final phone = isPhoneLayout(context);
    return InkWell(
      onTap: row.onTap,
      mouseCursor: SystemMouseCursors.click,
      hoverColor: AppColors.rowHover,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: phone ? 56 : 48),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(4, phone ? 12 : 10, 4, phone ? 12 : 10),
          child: Row(
            children: [
              if (phone || MediaQuery.sizeOf(context).width < 760) ...[
                Icon(row.icon, size: phone ? 20 : 18, color: AppColors.teal800),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      row.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: phone ? 15 : null,
                        height: 1.25,
                      ),
                    ),
                    if (row.meta.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        row.meta,
                        maxLines: phone ? 1 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                          fontSize: phone ? 12 : null,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              StatusBadge(status: row.status),
              if (phone) ...[
                const SizedBox(width: 2),
                Icon(
                  phoneChevronOf(context),
                  size: 22,
                  color: AppColors.muted.withValues(alpha: 0.85),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

void _openOrSampleSnack(
  BuildContext context, {
  required int id,
  required String path,
}) {
  if (isSampleEntityId(id)) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isArabic
              ? 'بيانات تجريبية للمعاينة فقط'
              : 'Sample preview data only',
        ),
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
      ),
    );
    return;
  }
  context.go(path);
}

String _reference(String? value) {
  final trimmed = value?.trim();
  if (trimmed == null || trimmed.isEmpty) {
    return '—';
  }
  return trimmed;
}

String _queueMeta(
  BuildContext context,
  String? party,
  String? pickup,
  String? delivery,
) {
  final name = party?.trim();
  final from = pickup?.trim();
  final to = delivery?.trim();
  final hasRoute =
      (from != null && from.isNotEmpty) || (to != null && to.isNotEmpty);
  final lines = <String>[
    if (name != null && name.isNotEmpty) name,
    if (hasRoute) directionalRouteOf(context, from, to),
  ];
  return lines.join('\n');
}

