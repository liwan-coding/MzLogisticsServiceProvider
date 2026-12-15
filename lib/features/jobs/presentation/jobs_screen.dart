import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/job.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';

final jobStatusProvider = StateProvider<String?>((ref) => null);
final jobSearchProvider = StateProvider<String>((ref) => '');
final jobDateFromProvider = StateProvider<String?>((ref) => null);
final jobDateToProvider = StateProvider<String?>((ref) => null);
final jobPageProvider = StateProvider<int>((ref) => 1);

final jobsProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(jobPageProvider);
  final status = ref.watch(jobStatusProvider);
  final search = ref.watch(jobSearchProvider);
  final dateFrom = ref.watch(jobDateFromProvider);
  final dateTo = ref.watch(jobDateToProvider);
  final page = await ref.watch(jobRepositoryProvider).list(
        page: pageNumber,
        status: status,
        search: search,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
  return resolveFilteredPage(
    live: page,
    page: pageNumber,
    matches: (item) =>
        matchesStatus(item.status, status) &&
        matchesAnyNeedle(
          [item.reference, item.shipment?.reference, item.shipment?.pickupCity],
          search,
        ) &&
        matchesDateRange(
          item.shipment?.requiredDate ?? item.shipment?.createdAt,
          from: dateFrom,
          to: dateTo,
        ),
  );
});

final jobDetailProvider =
    FutureProvider.autoDispose.family((ref, int id) async {
  return await ref.watch(jobRepositoryProvider).show(id);
});

class JobsScreen extends ConsumerWidget {
  const JobsScreen({super.key});

  void _clearFilters(WidgetRef ref) {
    ref.read(jobStatusProvider.notifier).state = null;
    ref.read(jobSearchProvider.notifier).state = '';
    ref.read(jobDateFromProvider.notifier).state = null;
    ref.read(jobDateToProvider.notifier).state = null;
    ref.read(jobPageProvider.notifier).state = 1;
  }

  bool _hasFilters(WidgetRef ref) {
    return ref.watch(jobStatusProvider) != null ||
        ref.watch(jobSearchProvider).trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(sessionProvider).permissions.can(AppPermissions.jobsView)) {
      return const NoPermissionState();
    }

    final statusFilter = ref.watch(jobStatusProvider);
    final asyncJobs = ref.watch(jobsProvider);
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
      onRefresh: () async {
        ref.invalidate(jobsProvider);
        await ref.read(jobsProvider.future);
      },
      child: asyncJobs.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('jobs.titleShort'),
              countLabel: context.tr(
                'jobs.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('jobs.listDescription'),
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
              title: context.tr('jobs.titleShort'),
              countLabel: context.tr('jobs.titleShort'),
              description: context.tr('jobs.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(jobsProvider),
              ),
            ),
          ],
        ),
        data: (page) {
          final loaded = page.items;
          int countOf(String? status) =>
              loaded.where((j) => j.status == status).length;

          final chips = [
            FilterChipSpec(
              id: 'all',
              label: context.tr('jobs.filterAll'),
              count: loaded.length,
              selected: statusFilter == null,
              onTap: () {
                ref.read(jobStatusProvider.notifier).state = null;
                ref.read(jobPageProvider.notifier).state = 1;
              },
            ),
            for (final status in const [
              'pending_dispatch',
              'in_progress',
              'completed',
              'cancelled',
            ])
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                count: countOf(status),
                selected: statusFilter == status,
                onTap: () {
                  ref.read(jobStatusProvider.notifier).state = status;
                  ref.read(jobPageProvider.notifier).state = 1;
                },
              ),
          ];

          final filteredEmpty = loaded.isEmpty && _hasFilters(ref);
          final countLabel = context.tr(
            page.total == 1
                ? 'jobs.resultCountOne'
                : 'jobs.resultCountOther',
            {'count': '${page.total}'},
          );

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
                    title: context.tr('jobs.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('jobs.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.searchReference'),
                      onChanged: (value) {
                        ref.read(jobSearchProvider.notifier).state = value;
                        ref.read(jobPageProvider.notifier).state = 1;
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: FilterChipBar(chips: chips),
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
                  else if (loaded.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          24,
                          sidePad,
                          bottomPad,
                        ),
                        child: EmptyState(
                          message: context.tr('jobs.empty'),
                          icon: Icons.work_outline,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        sidePad,
                        16,
                        sidePad,
                        bottomPad,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _JobTicketGrid(
                          items: loaded,
                          columns: cols,
                        ),
                      ),
                    ),
                  if (page.lastPage > 1 && loaded.isNotEmpty)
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
                              ref.read(jobPageProvider.notifier).state = p,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _JobTicketGrid extends StatelessWidget {
  const _JobTicketGrid({
    required this.items,
    required this.columns,
  });

  final List<TransportJob> items;
  final int columns;

  @override
  Widget build(BuildContext context) {
    var stagger = 0;
    Widget wrap(Widget child) =>
        HomeSectionStagger(index: stagger++, child: child);

    if (columns <= 1) {
      return Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            wrap(_JobTicket(job: items[i])),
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
            for (final item in items)
              SizedBox(
                width: w,
                child: wrap(_JobTicket(job: item)),
              ),
          ],
        );
      },
    );
  }
}

class _JobTicket extends StatelessWidget {
  const _JobTicket({required this.job});

  final TransportJob job;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).languageCode;
    final shipment = job.shipment;
    final origin = (shipment?.pickupCity?.trim().isNotEmpty ?? false)
        ? shipment!.pickupCity!.trim()
        : '—';
    final destination = (shipment?.deliveryCity?.trim().isNotEmpty ?? false)
        ? shipment!.deliveryCity!.trim()
        : '—';

    return TicketCard(
      onTap: () => context.go('/jobs/${job.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job.reference ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color:
                        isDark ? AppColors.onSidebarMuted : AppColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              StatusPill(status: job.status),
            ],
          ),
          const SizedBox(height: 10),
          TicketRouteRow(
            origin: origin,
            destination: destination,
            status: job.status == 'completed'
                ? 'completed'
                : (job.status == 'in_progress' ? 'in_transit' : 'assigned'),
          ),
          const TicketDashedDivider(),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      Formatters.money(
                        job.totalPrice,
                        currency: job.currency,
                        locale: locale,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? AppColors.cream : AppColors.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      [
                        if ((shipment?.reference ?? '').isNotEmpty)
                          shipment!.reference!,
                        Formatters.percent(job.progressPercent),
                        '${job.trips.length} ${context.tr('nav.trips').toLowerCase()}',
                      ].where((e) => e.trim().isNotEmpty).join(' · '),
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
            ],
          ),
        ],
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
          Icons.work_outline,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('jobs.emptyFiltered'),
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
            context.tr('jobs.clearFilters'),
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
