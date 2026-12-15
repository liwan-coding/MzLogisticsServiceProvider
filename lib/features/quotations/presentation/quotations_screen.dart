import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/quotation.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';

final quotationStatusProvider = StateProvider<String?>((ref) => null);
final quotationSearchProvider = StateProvider<String>((ref) => '');
final quotationDateFromProvider = StateProvider<String?>((ref) => null);
final quotationDateToProvider = StateProvider<String?>((ref) => null);
final quotationPageProvider = StateProvider<int>((ref) => 1);

final quotationsProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(quotationPageProvider);
  final status = ref.watch(quotationStatusProvider);
  final search = ref.watch(quotationSearchProvider);
  final dateFrom = ref.watch(quotationDateFromProvider);
  final dateTo = ref.watch(quotationDateToProvider);
  final page = await ref.watch(quotationRepositoryProvider).list(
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
          [item.reference, item.shipment?.reference, item.truckTypeLabel],
          search,
        ) &&
        matchesDateRange(
          item.createdAt ?? item.transportStartDate ?? item.validUntil,
          from: dateFrom,
          to: dateTo,
        ),
  );
});

class QuotationsScreen extends ConsumerWidget {
  const QuotationsScreen({super.key});

  void _clearFilters(WidgetRef ref) {
    ref.read(quotationStatusProvider.notifier).state = null;
    ref.read(quotationSearchProvider.notifier).state = '';
    ref.read(quotationDateFromProvider.notifier).state = null;
    ref.read(quotationDateToProvider.notifier).state = null;
    ref.read(quotationPageProvider.notifier).state = 1;
  }

  bool _hasFilters(WidgetRef ref) {
    return ref.watch(quotationStatusProvider) != null ||
        ref.watch(quotationSearchProvider).trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.quotationsView)) {
      return const NoPermissionState();
    }

    final statusFilter = ref.watch(quotationStatusProvider);
    final asyncQuotes = ref.watch(quotationsProvider);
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
    final canWithdraw =
        session.permissions.can(AppPermissions.quotationsManage);

    return RefreshIndicator(
      color: HomeV2Tokens.brand,
      onRefresh: () async {
        ref.invalidate(quotationsProvider);
        await ref.read(quotationsProvider.future);
      },
      child: asyncQuotes.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('quotations.titleShort'),
              countLabel: context.tr(
                'quotations.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('quotations.listDescription'),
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
              title: context.tr('quotations.titleShort'),
              countLabel: context.tr('quotations.titleShort'),
              description: context.tr('quotations.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(quotationsProvider),
              ),
            ),
          ],
        ),
        data: (page) {
          final loaded = page.items;
          int countOf(String? status) =>
              loaded.where((q) => q.status == status).length;

          final chips = [
            FilterChipSpec(
              id: 'all',
              label: context.tr('quotations.filterAll'),
              count: loaded.length,
              selected: statusFilter == null,
              onTap: () {
                ref.read(quotationStatusProvider.notifier).state = null;
                ref.read(quotationPageProvider.notifier).state = 1;
              },
            ),
            for (final status in const [
              'submitted',
              'withdrawn',
              'accepted',
              'rejected',
              'expired',
            ])
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                count: countOf(status),
                selected: statusFilter == status,
                onTap: () {
                  ref.read(quotationStatusProvider.notifier).state = status;
                  ref.read(quotationPageProvider.notifier).state = 1;
                },
              ),
          ];

          final filteredEmpty = loaded.isEmpty && _hasFilters(ref);
          final countLabel = context.tr(
            page.total == 1
                ? 'quotations.resultCountOne'
                : 'quotations.resultCountOther',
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
                    title: context.tr('quotations.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('quotations.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.searchReference'),
                      onChanged: (value) {
                        ref.read(quotationSearchProvider.notifier).state =
                            value;
                        ref.read(quotationPageProvider.notifier).state = 1;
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
                          message: context.tr('quotations.empty'),
                          icon: Icons.request_quote_outlined,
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
                        child: _QuotationTicketGrid(
                          items: loaded,
                          columns: cols,
                          canWithdraw: canWithdraw,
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
                              ref.read(quotationPageProvider.notifier).state =
                                  p,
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

class _QuotationTicketGrid extends StatelessWidget {
  const _QuotationTicketGrid({
    required this.items,
    required this.columns,
    required this.canWithdraw,
  });

  final List<Quotation> items;
  final int columns;
  final bool canWithdraw;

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
            wrap(
              _QuotationTicket(
                quotation: items[i],
                canWithdraw: canWithdraw,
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
            for (final item in items)
              SizedBox(
                width: w,
                child: wrap(
                  _QuotationTicket(
                    quotation: item,
                    canWithdraw: canWithdraw,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuotationTicket extends ConsumerWidget {
  const _QuotationTicket({
    required this.quotation,
    required this.canWithdraw,
  });

  final Quotation quotation;
  final bool canWithdraw;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).languageCode;
    final shipment = quotation.shipment;
    final origin = (shipment?.pickupCity?.trim().isNotEmpty ?? false)
        ? shipment!.pickupCity!.trim()
        : '—';
    final destination = (shipment?.deliveryCity?.trim().isNotEmpty ?? false)
        ? shipment!.deliveryCity!.trim()
        : '—';
    final showWithdraw = canWithdraw && quotation.canWithdraw;

    return TicketCard(
      onTap: () => context.go('/quotations/${quotation.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  quotation.reference ?? '',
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
              StatusPill(status: quotation.status),
            ],
          ),
          const SizedBox(height: 10),
          TicketRouteRow(
            origin: origin,
            destination: destination,
            status: quotation.status == 'accepted' ? 'completed' : 'assigned',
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
                        quotation.totalPrice,
                        currency: quotation.currency,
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
                        context.l10n.truckType(
                          quotation.truckType,
                          label: quotation.truckTypeLabel,
                        ),
                        if (quotation.tripCount != null)
                          '${quotation.tripCount} ${context.tr('nav.trips').toLowerCase()}',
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
              if (showWithdraw)
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () async {
                      final ok = await showConfirmDialog(
                        context,
                        message: context.tr('quotations.withdrawConfirm'),
                      );
                      if (!ok) return;
                      try {
                        await ref
                            .read(quotationRepositoryProvider)
                            .withdraw(quotation.id);
                        ref.invalidate(quotationsProvider);
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          showAppSnack(context, error.message);
                        }
                      }
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 7,
                      ),
                      child: Text(
                        context.tr('common.withdraw'),
                        style: TextStyle(
                          color: HomeV2Tokens.crimson,
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                        ),
                      ),
                    ),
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
          Icons.request_quote_outlined,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('quotations.emptyFiltered'),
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
            context.tr('quotations.clearFilters'),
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
