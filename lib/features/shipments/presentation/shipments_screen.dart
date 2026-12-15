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
import '../../../shared/models/shipment.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';

final shipmentSearchProvider = StateProvider<String>((ref) => '');
final shipmentCityProvider = StateProvider<String>((ref) => '');
final shipmentStatusProvider = StateProvider<String?>((ref) => null);
final shipmentDateFromProvider = StateProvider<String?>((ref) => null);
final shipmentDateToProvider = StateProvider<String?>((ref) => null);
final shipmentPageProvider = StateProvider<int>((ref) => 1);

final shipmentsProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(shipmentPageProvider);
  final search = ref.watch(shipmentSearchProvider);
  final city = ref.watch(shipmentCityProvider);
  final status = ref.watch(shipmentStatusProvider);
  final dateFrom = ref.watch(shipmentDateFromProvider);
  final dateTo = ref.watch(shipmentDateToProvider);
  final page = await ref.watch(shipmentRepositoryProvider).list(
        page: pageNumber,
        search: search,
        city: city,
        status: status,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
  return resolveFilteredPage(
    live: page,
    page: pageNumber,
    matches: (item) {
      final cityOk = city.trim().isEmpty ||
          matchesNeedle(item.pickupCity, city) ||
          matchesNeedle(item.deliveryCity, city);
      return matchesStatus(item.status, status) &&
          matchesAnyNeedle(
            [item.reference, item.cargoType, item.pickupCity, item.deliveryCity],
            search,
          ) &&
          cityOk &&
          matchesDateRange(
            item.requiredDate ?? item.publishedAt ?? item.createdAt,
            from: dateFrom,
            to: dateTo,
          );
    },
  );
});

class ShipmentsScreen extends ConsumerWidget {
  const ShipmentsScreen({super.key});

  void _clearFilters(WidgetRef ref) {
    ref.read(shipmentStatusProvider.notifier).state = null;
    ref.read(shipmentSearchProvider.notifier).state = '';
    ref.read(shipmentCityProvider.notifier).state = '';
    ref.read(shipmentDateFromProvider.notifier).state = null;
    ref.read(shipmentDateToProvider.notifier).state = null;
    ref.read(shipmentPageProvider.notifier).state = 1;
  }

  bool _hasFilters(WidgetRef ref) {
    return ref.watch(shipmentStatusProvider) != null ||
        ref.watch(shipmentSearchProvider).trim().isNotEmpty ||
        ref.watch(shipmentCityProvider).trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.shipmentsView)) {
      return const NoPermissionState();
    }

    final statusFilter = ref.watch(shipmentStatusProvider);
    final cityFilter = ref.watch(shipmentCityProvider);
    final asyncShipments = ref.watch(shipmentsProvider);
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
    final orgId = session.user?.organizationId;
    final canQuote =
        session.permissions.can(AppPermissions.quotationsCreate);

    return RefreshIndicator(
      color: HomeV2Tokens.brand,
      onRefresh: () async {
        ref.invalidate(shipmentsProvider);
        await ref.read(shipmentsProvider.future);
      },
      child: asyncShipments.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('shipments.titleShort'),
              countLabel: context.tr(
                'shipments.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('shipments.listDescription'),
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
              title: context.tr('shipments.titleShort'),
              countLabel: context.tr('shipments.titleShort'),
              description: context.tr('shipments.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(shipmentsProvider),
              ),
            ),
          ],
        ),
        data: (page) {
          final loaded = page.items;
          int countOf(String? status) =>
              loaded.where((s) => s.status == status).length;

          final chips = [
            FilterChipSpec(
              id: 'all',
              label: context.tr('shipments.filterAll'),
              count: loaded.length,
              selected: statusFilter == null,
              onTap: () {
                ref.read(shipmentStatusProvider.notifier).state = null;
                ref.read(shipmentPageProvider.notifier).state = 1;
              },
            ),
            for (final status in const [
              'published',
              'quoted',
              'awarded',
              'cancelled',
              'expired',
            ])
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                count: countOf(status),
                selected: statusFilter == status,
                onTap: () {
                  ref.read(shipmentStatusProvider.notifier).state = status;
                  ref.read(shipmentPageProvider.notifier).state = 1;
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
          ];

          final filteredEmpty = loaded.isEmpty && _hasFilters(ref);
          final countLabel = context.tr(
            page.total == 1
                ? 'shipments.resultCountOne'
                : 'shipments.resultCountOther',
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
                    title: context.tr('shipments.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('shipments.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.searchReference'),
                      onChanged: (value) {
                        ref.read(shipmentSearchProvider.notifier).state =
                            value;
                        ref.read(shipmentPageProvider.notifier).state = 1;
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
                          message: context.tr('shipments.empty'),
                          icon: Icons.local_shipping_outlined,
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
                        child: _ShipmentTicketGrid(
                          items: loaded,
                          columns: cols,
                          canQuote: canQuote,
                          orgId: orgId,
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
                              ref.read(shipmentPageProvider.notifier).state =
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

  Future<void> _pickCity(BuildContext context, WidgetRef ref) async {
    final controller =
        TextEditingController(text: ref.read(shipmentCityProvider));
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
                    child: Text(context.tr('shipments.clearFilters')),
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
    ref.read(shipmentCityProvider.notifier).state = value.trim();
    ref.read(shipmentPageProvider.notifier).state = 1;
  }
}

class _ShipmentTicketGrid extends StatelessWidget {
  const _ShipmentTicketGrid({
    required this.items,
    required this.columns,
    required this.canQuote,
    required this.orgId,
  });

  final List<Shipment> items;
  final int columns;
  final bool canQuote;
  final int? orgId;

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
              _ShipmentTicket(
                shipment: items[i],
                canQuote: canQuote,
                orgId: orgId,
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
                  _ShipmentTicket(
                    shipment: item,
                    canQuote: canQuote,
                    orgId: orgId,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _ShipmentTicket extends StatelessWidget {
  const _ShipmentTicket({
    required this.shipment,
    required this.canQuote,
    required this.orgId,
  });

  final Shipment shipment;
  final bool canQuote;
  final int? orgId;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).languageCode;
    final origin = (shipment.pickupCity?.trim().isNotEmpty ?? false)
        ? shipment.pickupCity!.trim()
        : '—';
    final destination = (shipment.deliveryCity?.trim().isNotEmpty ?? false)
        ? shipment.deliveryCity!.trim()
        : '—';
    final quoted = shipment.quotedBy(orgId);
    final showQuote = canQuote && !quoted;

    return TicketCard(
      onTap: () => context.go('/shipments/${shipment.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  shipment.reference ?? '',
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
              StatusPill(status: shipment.status),
            ],
          ),
          const SizedBox(height: 10),
          TicketRouteRow(
            origin: origin,
            destination: destination,
            status: shipment.status == 'awarded' ? 'completed' : 'assigned',
          ),
          const TicketDashedDivider(),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      shipment.cargoType ?? '—',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark ? AppColors.cream : AppColors.ink,
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                      ),
                    ),
                    Text(
                      [
                        if (shipment.quantity != null)
                          '${Formatters.number(shipment.quantity, locale: locale)} ${shipment.quantityUnit ?? ''}'
                              .trim(),
                        if (shipment.requiredDate != null)
                          Formatters.date(
                            shipment.requiredDate,
                            locale: locale,
                          ),
                      ].where((e) => e.isNotEmpty).join(' · '),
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
              if (quoted)
                Text(
                  context.tr('shipments.quotedShort'),
                  style: const TextStyle(
                    color: HomeV2Tokens.success,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                )
              else if (showQuote)
                Material(
                  color: HomeV2Tokens.amber,
                  borderRadius: BorderRadius.circular(999),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: () =>
                        context.go('/shipments/${shipment.id}/quote'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 7,
                      ),
                      child: Text(
                        context.tr('shipments.quoteShort'),
                        style: const TextStyle(
                          color: AppColors.ink,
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
          Icons.local_shipping_outlined,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('shipments.emptyFiltered'),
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
            context.tr('shipments.clearFilters'),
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
