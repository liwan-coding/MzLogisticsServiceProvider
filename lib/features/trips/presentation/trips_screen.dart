import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/job.dart';
import '../../../shared/models/trip.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import '../../dispatch/presentation/assign_sheet.dart';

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
  return page.items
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
        perPage: 50,
      );
  return resolveFilteredPage(
    live: page,
    page: pageNumber,
    perPage: 50,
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
              item.driver?.name,
              item.truck?.plateNumber,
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
    page: 1,
    perPage: 50,
    matches: (item) => matchesStatus(item.status, 'unassigned'),
  );
});

final tripDetailProvider =
    FutureProvider.autoDispose.family((ref, int id) async {
  return await ref.watch(tripRepositoryProvider).show(id);
});

bool _isCompleted(String? status) => status == 'completed';

int _activeRank(String? status) {
  switch (status) {
    case 'unassigned':
      return 0;
    case 'assigned':
      return 1;
    case 'arrived_at_pickup':
    case 'loaded':
    case 'in_transit':
    case 'arrived':
    case 'delivered':
      return 2;
    default:
      return 3;
  }
}

List<Trip> _sortedTrips(List<Trip> items) {
  final copy = [...items];
  copy.sort((a, b) {
    final aDone = _isCompleted(a.status);
    final bDone = _isCompleted(b.status);
    if (aDone != bDone) return aDone ? 1 : -1;
    final rank = _activeRank(a.status).compareTo(_activeRank(b.status));
    if (rank != 0) return rank;
    return (a.reference ?? '').compareTo(b.reference ?? '');
  });
  return copy;
}

class TripsScreen extends ConsumerWidget {
  const TripsScreen({super.key});

  void _clearFilters(WidgetRef ref) {
    ref.read(tripStatusProvider.notifier).state = null;
    ref.read(tripSearchProvider.notifier).state = '';
    ref.read(tripCityProvider.notifier).state = '';
    ref.read(tripJobIdProvider.notifier).state = null;
    ref.read(tripJobLabelProvider.notifier).state = null;
    ref.read(tripJobSearchProvider.notifier).state = '';
    ref.read(tripDateFromProvider.notifier).state = null;
    ref.read(tripDateToProvider.notifier).state = null;
    ref.read(tripPageProvider.notifier).state = 1;
  }

  bool _hasFilters(WidgetRef ref) {
    return ref.watch(tripStatusProvider) != null ||
        ref.watch(tripSearchProvider).trim().isNotEmpty ||
        ref.watch(tripCityProvider).trim().isNotEmpty ||
        ref.watch(tripJobIdProvider) != null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(sessionProvider).permissions.can(AppPermissions.tripsView)) {
      return const NoPermissionState();
    }

    final canAssign =
        ref.watch(sessionProvider).permissions.can(AppPermissions.tripsAssign);
    final canFilterByJob =
        ref.watch(sessionProvider).permissions.can(AppPermissions.jobsView);
    final statusFilter = ref.watch(tripStatusProvider);
    final cityFilter = ref.watch(tripCityProvider);
    final jobId = ref.watch(tripJobIdProvider);
    final jobLabel = ref.watch(tripJobLabelProvider);
    final asyncTrips = ref.watch(tripsProvider);

    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final cols = desktop
        ? (width >= 1400 ? 3 : 2)
        : (band == HomeBand.tablet ? 2 : 1);
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);

    return RefreshIndicator(
      color: HomeV2Tokens.brand,
      displacement: 80,
      onRefresh: () async {
        ref.invalidate(tripsProvider);
        await ref.read(tripsProvider.future);
      },
      child: asyncTrips.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('trips.title'),
              countLabel: context.tr('trips.resultCountOther', {'count': '…'}),
              description: context.tr('trips.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (_) {},
              ),
            ),
            const SliverFillRemaining(child: LoadingState()),
          ],
        ),
        error: (error, _) => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('trips.title'),
              countLabel: context.tr('trips.title'),
              description: context.tr('trips.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(tripsProvider),
              ),
            ),
          ],
        ),
        data: (page) {
          final loaded = page.items;
          final sorted = _sortedTrips(loaded);
          final active =
              sorted.where((t) => !_isCompleted(t.status)).toList();
          final completed =
              sorted.where((t) => _isCompleted(t.status)).toList();

          int countOf(bool Function(Trip) test) => loaded.where(test).length;

          final allCount = loaded.length;
          final unassignedCount = countOf((t) => t.status == 'unassigned');
          final assignedCount = countOf((t) => t.status == 'assigned');
          final inTransitCount = countOf(
            (t) =>
                t.status == 'in_transit' ||
                t.status == 'arrived_at_pickup' ||
                t.status == 'loaded' ||
                t.status == 'arrived' ||
                t.status == 'delivered',
          );
          final completedCount = countOf((t) => _isCompleted(t.status));
          final filteredEmpty = sorted.isEmpty && _hasFilters(ref);
          final countLabel = context.tr(
            page.total == 1
                ? 'trips.resultCountOne'
                : 'trips.resultCountOther',
            {'count': '${page.total}'},
          );

          final chips = [
            FilterChipSpec(
              id: 'all',
              label: context.tr('trips.filterAll'),
              count: allCount,
              selected: statusFilter == null,
              onTap: () {
                ref.read(tripStatusProvider.notifier).state = null;
                ref.read(tripPageProvider.notifier).state = 1;
              },
            ),
            FilterChipSpec(
              id: 'unassigned',
              label: context.l10n.status('unassigned'),
              count: unassignedCount,
              selected: statusFilter == 'unassigned',
              onTap: () {
                ref.read(tripStatusProvider.notifier).state = 'unassigned';
                ref.read(tripPageProvider.notifier).state = 1;
              },
            ),
            FilterChipSpec(
              id: 'assigned',
              label: context.l10n.status('assigned'),
              count: assignedCount,
              selected: statusFilter == 'assigned',
              onTap: () {
                ref.read(tripStatusProvider.notifier).state = 'assigned';
                ref.read(tripPageProvider.notifier).state = 1;
              },
            ),
            FilterChipSpec(
              id: 'in_transit',
              label: context.l10n.status('in_transit'),
              count: inTransitCount,
              selected: statusFilter == 'in_transit',
              onTap: () {
                ref.read(tripStatusProvider.notifier).state = 'in_transit';
                ref.read(tripPageProvider.notifier).state = 1;
              },
            ),
            FilterChipSpec(
              id: 'completed',
              label: context.l10n.status('completed'),
              count: completedCount,
              selected: statusFilter == 'completed',
              onTap: () {
                ref.read(tripStatusProvider.notifier).state = 'completed';
                ref.read(tripPageProvider.notifier).state = 1;
              },
            ),
            FilterChipSpec(
              id: 'city',
              label: cityFilter.trim().isEmpty
                  ? context.tr('common.city')
                  : cityFilter.trim(),
              selected: cityFilter.trim().isNotEmpty,
              leading: Icon(
                Icons.place_outlined,
                size: 16,
                color: cityFilter.trim().isNotEmpty
                    ? AppColors.white
                    : HomeV2Tokens.brand,
              ),
              onTap: () => _pickCity(context, ref),
            ),
            if (canFilterByJob)
              FilterChipSpec(
                id: 'job',
                label: jobLabel?.trim().isNotEmpty == true
                    ? jobLabel!
                    : context.tr('common.job'),
                selected: jobId != null,
                leading: Icon(
                  Icons.work_outline_rounded,
                  size: 16,
                  color:
                      jobId != null ? AppColors.white : HomeV2Tokens.brand,
                ),
                onTap: () => _pickJob(context, ref),
              ),
          ];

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
                    title: context.tr('trips.title'),
                    countLabel: countLabel,
                    description: context.tr('trips.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.searchReference'),
                      onChanged: (value) {
                        ref.read(tripSearchProvider.notifier).state = value;
                        ref.read(tripPageProvider.notifier).state = 1;
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: FilterChipBar(
                        padding: const EdgeInsetsDirectional.only(
                          start: 16,
                          end: 8,
                        ),
                        chips: chips,
                      ),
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
                          onClear: () => _clearFilters(ref),
                        ),
                      ),
                    )
                  else if (sorted.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          24,
                          sidePad,
                          bottomPad,
                        ),
                        child: EmptyState(
                          message: context.tr('trips.empty'),
                          icon: Icons.route_outlined,
                        ),
                      ),
                    )
                  else ...[
                    // Shell already injects float clearance into MediaQuery.padding;
                    // use viewPadding-based inset so Completed + last ticket clear nav.
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        sidePad,
                        16,
                        sidePad,
                        page.lastPage > 1 ? 16 : bottomPad,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _TripTicketGrid(
                          active: active,
                          completed: completed,
                          columns: cols,
                          canAssign: canAssign,
                          onAssign: (trip) =>
                              showAssignSheet(context, ref, trip: trip),
                        ),
                      ),
                    ),
                    if (page.lastPage > 1)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            sidePad,
                            0,
                            sidePad,
                            bottomPad,
                          ),
                          child: _Pager(
                            current: page.currentPage,
                            last: page.lastPage,
                            onPage: (p) =>
                                ref.read(tripPageProvider.notifier).state = p,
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

  Future<void> _pickCity(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController(text: ref.read(tripCityProvider));
    final value = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? HomeV2Tokens.cardDarkElevated
          : AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            16,
            20,
            16 + MediaQuery.viewInsetsOf(ctx).bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                context.tr('common.city'),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 17,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: InputDecoration(
                  hintText: context.tr('common.cityPlaceholder'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onSubmitted: (v) => Navigator.pop(ctx, v),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, ''),
                    child: Text(context.tr('trips.clearFilters')),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx, controller.text),
                    style: FilledButton.styleFrom(
                      backgroundColor: HomeV2Tokens.brand,
                    ),
                    child: Text(context.tr('common.done')),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
    controller.dispose();
    if (value == null) return;
    ref.read(tripCityProvider.notifier).state = value.trim();
    ref.read(tripPageProvider.notifier).state = 1;
  }

  Future<void> _pickJob(BuildContext context, WidgetRef ref) async {
    ref.read(tripJobSearchProvider.notifier).state = '';
    final selected = await showModalBottomSheet<(int?, String?)>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? HomeV2Tokens.cardDarkElevated
          : AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return Consumer(
          builder: (context, sheetRef, _) {
            final jobs = sheetRef.watch(tripJobOptionsProvider);
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                16 + MediaQuery.viewInsetsOf(ctx).bottom,
              ),
              child: SizedBox(
                height: MediaQuery.sizeOf(ctx).height * 0.55,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      context.tr('common.job'),
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      decoration: InputDecoration(
                        hintText: context.tr('common.searchReference'),
                        prefixIcon: const Icon(Icons.search_rounded),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onChanged: (v) => sheetRef
                          .read(tripJobSearchProvider.notifier)
                          .state = v,
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: TextButton(
                        onPressed: () => Navigator.pop(ctx, (null, null)),
                        child: Text(context.tr('trips.clearFilters')),
                      ),
                    ),
                    Expanded(
                      child: jobs.when(
                        loading: () =>
                            const Center(child: CircularProgressIndicator()),
                        error: (_, __) =>
                            Center(child: Text(context.tr('common.error'))),
                        data: (items) {
                          if (items.isEmpty) {
                            return Center(
                              child: Text(context.tr('common.noResults')),
                            );
                          }
                          return ListView.builder(
                            itemCount: items.length,
                            itemBuilder: (_, i) {
                              final job = items[i];
                              return ListTile(
                                title: Text(job.reference ?? ''),
                                onTap: () => Navigator.pop(
                                  ctx,
                                  (job.id, job.reference),
                                ),
                              );
                            },
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (selected == null) return;
    ref.read(tripJobIdProvider.notifier).state = selected.$1;
    ref.read(tripJobLabelProvider.notifier).state = selected.$2;
    ref.read(tripPageProvider.notifier).state = 1;
  }
}

class _TripTicketGrid extends StatelessWidget {
  const _TripTicketGrid({
    required this.active,
    required this.completed,
    required this.columns,
    required this.canAssign,
    required this.onAssign,
  });

  final List<Trip> active;
  final List<Trip> completed;
  final int columns;
  final bool canAssign;
  final ValueChanged<Trip> onAssign;

  @override
  Widget build(BuildContext context) {
    var stagger = 0;
    Widget wrap(Widget child) => HomeSectionStagger(
          index: stagger++,
          child: child,
        );

    final children = <Widget>[
      if (active.isNotEmpty) _buildGrid(context, active, wrap),
      if (completed.isNotEmpty) ...[
        if (active.isNotEmpty) const SizedBox(height: 20),
        wrap(
          Row(
            children: [
              Expanded(
                child: Divider(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0x33FFFFFF)
                      : AppColors.border,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Text(
                  context.tr('trips.completedSection'),
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.onSidebarMuted
                        : AppColors.inkGray,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
              Expanded(
                child: Divider(
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0x33FFFFFF)
                      : AppColors.border,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _buildGrid(context, completed, wrap),
      ],
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
  }

  Widget _buildGrid(
    BuildContext context,
    List<Trip> trips,
    Widget Function(Widget) wrap,
  ) {
    if (columns <= 1) {
      return Column(
        children: [
          for (var i = 0; i < trips.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            wrap(
              TripListTicket(
                trip: trips[i],
                canAssign: canAssign,
                onAssign: onAssign,
              ),
            ),
          ],
        ],
      );
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 16.0;
        final w = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final trip in trips)
              SizedBox(
                width: w,
                child: wrap(
                  TripListTicket(
                    trip: trip,
                    canAssign: canAssign,
                    onAssign: onAssign,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class TripListTicket extends StatelessWidget {
  const TripListTicket({
    super.key,
    required this.trip,
    required this.canAssign,
    required this.onAssign,
  });

  final Trip trip;
  final bool canAssign;
  final ValueChanged<Trip> onAssign;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final origin = (trip.pickupCity?.trim().isNotEmpty ?? false)
        ? trip.pickupCity!.trim()
        : '—';
    final destination = (trip.deliveryCity?.trim().isNotEmpty ?? false)
        ? trip.deliveryCity!.trim()
        : '—';
    final driver = trip.driver?.name?.trim();
    final hasDriver = driver != null && driver.isNotEmpty;
    final showAssign = canAssign && trip.status == 'unassigned';
    final truck = trip.truck?.plateNumber?.trim();
    final subtitle = [
      if (hasDriver) driver,
      if (truck != null && truck.isNotEmpty) truck,
    ].join(' · ');

    return TicketCard(
      onTap: () => context.go('/trips/${trip.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  trip.reference ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              StatusPill(status: trip.status),
            ],
          ),
          const SizedBox(height: 10),
          TicketRouteRow(
            origin: origin,
            destination: destination,
            status: trip.status,
          ),
          const TicketDashedDivider(),
          Row(
            children: [
              if (hasDriver)
                CircleAvatar(
                  radius: 16,
                  backgroundColor:
                      HomeV2Tokens.crimson.withValues(alpha: 0.12),
                  child: Text(
                    _initials(driver),
                    style: const TextStyle(
                      color: HomeV2Tokens.crimsonDeep,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                )
              else
                const _NoDriverAvatar(),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hasDriver
                          ? (subtitle.isEmpty ? driver : subtitle)
                          : context.tr('trips.noDriverYet'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: hasDriver
                            ? (isDark ? AppColors.cream : AppColors.ink)
                            : (isDark
                                ? AppColors.onSidebarMuted
                                : AppColors.muted),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    if (trip.job?.reference != null &&
                        trip.job!.reference!.trim().isNotEmpty)
                      Text(
                        trip.job!.reference!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.onSidebarMuted
                              : AppColors.inkGray,
                          fontWeight: FontWeight.w600,
                          fontSize: 11.5,
                        ),
                      ),
                  ],
                ),
              ),
              if (showAssign) ...[
                const SizedBox(width: 8),
                Material(
                  color: HomeV2Tokens.brand,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () => onAssign(trip),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Text(
                        context.tr('common.assign'),
                        style: const TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  String _initials(String? name) {
    final parts =
        (name ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    if (parts.isEmpty) return '?';
    final list = parts.toList();
    if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
    return '${list.first.substring(0, 1)}${list.last.substring(0, 1)}'
        .toUpperCase();
  }
}

class _NoDriverAvatar extends StatelessWidget {
  const _NoDriverAvatar();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = isDark ? AppColors.onSidebarMuted : AppColors.muted;
    return SizedBox(
      width: 32,
      height: 32,
      child: CustomPaint(
        painter: _DashedCirclePainter(color: muted.withValues(alpha: 0.7)),
        child: Icon(
          Icons.person_outline_rounded,
          size: 18,
          color: muted,
        ),
      ),
    );
  }
}

class _DashedCirclePainter extends CustomPainter {
  _DashedCirclePainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.shortestSide / 2 - 0.7;
    const dash = 2.8;
    const gap = 2.2;
    final circ = 2 * 3.1415926535 * radius;
    final n = (circ / (dash + gap)).floor();
    final sweep = (dash / circ) * 2 * 3.1415926535;
    final step = 2 * 3.1415926535 / n;
    for (var i = 0; i < n; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        i * step,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedCirclePainter oldDelegate) =>
      oldDelegate.color != color;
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
          Icons.route_outlined,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('trips.emptyFiltered'),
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
            context.tr('trips.clearFilters'),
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

class _Pager extends StatelessWidget {
  const _Pager({
    required this.current,
    required this.last,
    required this.onPage,
  });

  final int current;
  final int last;
  final ValueChanged<int> onPage;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          onPressed: current > 1 ? () => onPage(current - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          context.tr('common.pageOf', {
            'current': '$current',
            'last': '$last',
          }),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        IconButton(
          onPressed: current < last ? () => onPage(current + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
