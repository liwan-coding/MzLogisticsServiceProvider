import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/utils/directional_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/job.dart';
import '../../../shared/models/trip.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../core/theme/page_visuals.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/entity_card.dart';
import '../../../shared/widgets/filter_bar.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/responsive_data_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/samples/sample_data.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/sample_preview_banner.dart';

final tripStatusProvider = StateProvider<String?>((ref) => null);
final tripSearchProvider = StateProvider<String>((ref) => '');
final tripCityProvider = StateProvider<String>((ref) => '');
final tripJobIdProvider = StateProvider<int?>((ref) => null);
final tripJobLabelProvider = StateProvider<String?>((ref) => null);
final tripJobSearchProvider = StateProvider<String>((ref) => '');
final tripDateFromProvider = StateProvider<String?>((ref) => null);
final tripDateToProvider = StateProvider<String?>((ref) => null);
final tripPageProvider = StateProvider<int>((ref) => 1);

final tripJobOptionsProvider = FutureProvider.autoDispose((ref) async {
  if (!ref.watch(sessionProvider).permissions.can(AppPermissions.jobsView)) {
    return const <TransportJob>[];
  }
  final search = ref.watch(tripJobSearchProvider);
  final page = await ref.watch(jobRepositoryProvider).list(
        page: 1,
        perPage: 30,
        search: search,
      );
  final source = page.items.isEmpty ? sampleJobs() : page.items;
  return source
      .where(
        (item) => matchesAnyNeedle(
          [item.reference, item.shipment?.reference],
          search,
        ),
      )
      .toList(growable: false);
});

final tripsProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(tripPageProvider);
  final status = ref.watch(tripStatusProvider);
  final search = ref.watch(tripSearchProvider);
  final city = ref.watch(tripCityProvider);
  final jobId = ref.watch(tripJobIdProvider);
  final dateFrom = ref.watch(tripDateFromProvider);
  final dateTo = ref.watch(tripDateToProvider);
  final page = await ref.watch(tripRepositoryProvider).list(
        page: pageNumber,
        status: status,
        search: search,
        city: city,
        jobId: jobId,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
  return resolveFilteredPage(
    live: page,
    samples: sampleAllTrips(),
    page: pageNumber,
    matches: (item) {
      final cityOk = city.trim().isEmpty ||
          matchesNeedle(item.pickupCity, city) ||
          matchesNeedle(item.deliveryCity, city);
      final jobOk = jobId == null || item.job?.id == jobId;
      return matchesStatus(item.status, status) &&
          matchesAnyNeedle(
            [
              item.reference,
              item.job?.reference,
              item.pickupCity,
              item.deliveryCity,
            ],
            search,
          ) &&
          cityOk &&
          jobOk &&
          matchesDateRange(
            item.scheduledDepartureAt ?? item.etaAt ?? item.createdAt,
            from: dateFrom,
            to: dateTo,
          );
    },
  );
});

final unassignedTripsProvider = FutureProvider.autoDispose((ref) async {
  final page = await ref
      .watch(tripRepositoryProvider)
      .list(status: 'unassigned', page: 1, perPage: 50);
  return resolveFilteredPage(
    live: page,
    samples: sampleUnassignedTrips(),
    page: 1,
    perPage: 50,
    matches: (item) => matchesStatus(item.status, 'unassigned'),
  );
});

final tripDetailProvider = FutureProvider.autoDispose.family((ref, int id) async {
  if (isSampleEntityId(id)) {
    final sample = sampleTripById(id);
    if (sample != null) return sample;
  }
  try {
    return await ref.watch(tripRepositoryProvider).show(id);
  } catch (_) {
    final sample = sampleTripById(id);
    if (sample != null) return sample;
    rethrow;
  }
});

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(sessionProvider).permissions.can(AppPermissions.tripsView)) {
      return const NoPermissionState();
    }
    final locale = Localizations.localeOf(context).languageCode;
    final canFilterByJob = ref.watch(sessionProvider).permissions.can(AppPermissions.jobsView);
    final jobOptions = ref.watch(tripJobOptionsProvider);
    final selectedJobId = ref.watch(tripJobIdProvider);
    final selectedJobLabel = ref.watch(tripJobLabelProvider);
    return AppPage(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: context.tr('trips.title'),
            subtitle: context.tr('trips.subtitle'),
          ),
          if (ref.watch(tripsProvider).maybeWhen(data: (page) => page.items.isNotEmpty && isSampleEntityId(page.items.first.id), orElse: () => false)) ...[
            const SizedBox(height: 12),
            const SamplePreviewBanner(),
          ],
          const SizedBox(height: 12),
          FilterBar(
            children: [
              FilterSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (value) {
                  ref.read(tripSearchProvider.notifier).state = value;
                  ref.read(tripPageProvider.notifier).state = 1;
                },
              ),
              FilterSearchField(
                hint: context.tr('common.cityPlaceholder'),
                onChanged: (value) {
                  ref.read(tripCityProvider.notifier).state = value;
                  ref.read(tripPageProvider.notifier).state = 1;
                },
              ),
              if (canFilterByJob)
                FilterLookup(
                  value: selectedJobId?.toString(),
                  selectedLabel: selectedJobLabel,
                  loading: jobOptions.isLoading,
                  emptyLabel: jobOptions.hasError
                      ? context.tr('common.error')
                      : context.tr('common.noResults'),
                  options: [
                    for (final job in jobOptions.value ?? const <TransportJob>[])
                      FilterOption(
                        value: '${job.id}',
                        label: job.reference ?? '',
                      ),
                  ],
                  onQuery: (value) {
                    ref.read(tripJobSearchProvider.notifier).state = value;
                  },
                  onChanged: (option) {
                    ref.read(tripJobIdProvider.notifier).state =
                        option == null ? null : int.tryParse(option.value);
                    ref.read(tripJobLabelProvider.notifier).state = option?.label;
                    ref.read(tripPageProvider.notifier).state = 1;
                  },
                ),
              FilterSelect(
                options: AppConfig.tripStatuses,
                value: ref.watch(tripStatusProvider),
                onChanged: (value) {
                  ref.read(tripStatusProvider.notifier).state = value;
                  ref.read(tripPageProvider.notifier).state = 1;
                },
                labelOf: context.l10n.status,
              ),
              FilterDateRange(
                from: ref.watch(tripDateFromProvider),
                to: ref.watch(tripDateToProvider),
                onChanged: (from, to) {
                  ref.read(tripDateFromProvider.notifier).state = from;
                  ref.read(tripDateToProvider.notifier).state = to;
                  ref.read(tripPageProvider.notifier).state = 1;
                },
              ),
            ],
          ),
          AsyncBody(
            value: ref.watch(tripsProvider),
            onRetry: () => ref.invalidate(tripsProvider),
            isEmpty: (data) => data.isEmpty,
            empty: EmptyState(
              message: context.tr('trips.empty'),
              icon: Icons.route_outlined,
            ),
            builder: (data) {
              return ResponsiveDataView<Trip>(
                items: data.items,
                columns: [
                  DataColumnSpec(context.tr('common.reference')),
                  DataColumnSpec(context.tr('common.job')),
                  DataColumnSpec(context.tr('trips.sequence')),
                  DataColumnSpec(context.tr('shipments.route')),
                  DataColumnSpec(context.tr('common.truck')),
                  DataColumnSpec(context.tr('common.driver')),
                  DataColumnSpec(context.tr('trips.planned')),
                  DataColumnSpec(context.tr('jobs.delivered')),
                  DataColumnSpec(context.tr('trips.scheduledDeparture')),
                  DataColumnSpec(context.tr('trips.eta')),
                  DataColumnSpec(context.tr('common.status')),
                ],
                onRowTap: (item) => context.go('/trips/${item.id}'),
                rowCells: (item) => [
                  Text(item.reference ?? ''),
                  Text(item.job?.reference ?? ''),
                  Text('${item.sequence ?? ''}'),
                  Text(
                    directionalRouteOf(context, item.pickupCity, item.deliveryCity),
                  ),
                  Text(item.truck?.plateNumber ?? '—'),
                  Text(item.driver?.name ?? '—'),
                  Text(Formatters.number(item.plannedQuantity, locale: locale)),
                  Text(
                    Formatters.number(item.deliveredQuantity, locale: locale),
                  ),
                  Text(Formatters.dateTime(item.scheduledDepartureAt, locale: locale)),
                  Text(Formatters.dateTime(item.etaAt, locale: locale)),
                  StatusBadge(status: item.status),
                ],
                cardBuilder: (item) => EntityCard(
                  title: item.reference ?? '',
                  icon: Icons.route_outlined,
                  tone: IconTone.success,
                  trailing: StatusBadge(status: item.status),
                  facts: [
                    EntityFact(
                      icon: Icons.work_outline_rounded,
                      label: context.tr('common.job'),
                      value: item.job?.reference ?? '',
                    ),
                    EntityFact(
                      icon: Icons.alt_route,
                      label: context.tr('shipments.route'),
                      value: routeLabelOf(context, item.pickupCity, item.deliveryCity) ?? '',
                    ),
                    EntityFact(
                      icon: Icons.fire_truck_outlined,
                      label: context.tr('common.truck'),
                      value: item.truck?.plateNumber ?? '',
                    ),
                    EntityFact(
                      icon: Icons.person_outline,
                      label: context.tr('common.driver'),
                      value: item.driver?.name ?? '',
                    ),
                    EntityFact(
                      icon: Icons.schedule_outlined,
                      label: context.tr('trips.scheduledDeparture'),
                      value: Formatters.dateTime(item.scheduledDepartureAt, locale: locale),
                    ),
                  ],
                  onTap: () => context.go('/trips/${item.id}'),
                ),
                pagination: TablePagination(
                  currentPage: data.currentPage,
                  lastPage: data.lastPage,
                  total: data.total,
                  onPage: (page) =>
                      ref.read(tripPageProvider.notifier).state = page,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
