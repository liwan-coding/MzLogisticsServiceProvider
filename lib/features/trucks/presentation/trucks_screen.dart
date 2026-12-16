import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/truck.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import '../../../shared/widgets/info_grid.dart';
import '../../../shared/widgets/record_details_dialog.dart';
import '../../documents/presentation/required_documents_section.dart';
import '../../fleet/presentation/fleet_screen.dart';
import '../../fleet/presentation/import_fleet_sheet.dart';

final truckStatusProvider = StateProvider<String?>((ref) => null);
final truckSearchProvider = StateProvider<String>((ref) => '');
final truckPageProvider = StateProvider<int>((ref) => 1);

final trucksProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(truckPageProvider);
  final status = ref.watch(truckStatusProvider);
  final search = ref.watch(truckSearchProvider);
  final page = await ref.watch(fleetRepositoryProvider).trucks(
        page: pageNumber,
        status: status,
        search: search,
      );
  return resolveFilteredPage(
    live: page,
    page: pageNumber,
    matches: (item) =>
        matchesStatus(item.status, status) &&
        matchesAnyNeedle(
          [item.plateNumber, item.make, item.model, item.typeLabel, item.type],
          search,
        ),
  );
});

class TrucksScreen extends ConsumerWidget {
  const TrucksScreen({super.key});

  void _clearFilters(WidgetRef ref) {
    ref.read(truckStatusProvider.notifier).state = null;
    ref.read(truckSearchProvider.notifier).state = '';
    ref.read(truckPageProvider.notifier).state = 1;
  }

  bool _hasFilters(WidgetRef ref) {
    return ref.watch(truckStatusProvider) != null ||
        ref.watch(truckSearchProvider).trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.fleetView)) {
      return const NoPermissionState();
    }
    final locale = Localizations.localeOf(context).languageCode;
    final canManage = session.permissions.can(AppPermissions.fleetManage);
    final statusFilter = ref.watch(truckStatusProvider);
    final asyncTrucks = ref.watch(trucksProvider);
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
        ref.invalidate(trucksProvider);
        await ref.read(trucksProvider.future);
      },
      child: asyncTrucks.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('trucks.titleShort'),
              countLabel: context.tr(
                'trucks.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('trucks.listDescription'),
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
              title: context.tr('trucks.titleShort'),
              countLabel: context.tr('trucks.titleShort'),
              description: context.tr('trucks.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(trucksProvider),
              ),
            ),
          ],
        ),
        data: (page) {
          final loaded = page.items;
          int countOf(String? status) =>
              loaded.where((t) => t.status == status).length;
          final chips = [
            FilterChipSpec(
              id: 'all',
              label: context.tr('trucks.filterAll'),
              count: loaded.length,
              selected: statusFilter == null,
              onTap: () {
                ref.read(truckStatusProvider.notifier).state = null;
                ref.read(truckPageProvider.notifier).state = 1;
              },
            ),
            for (final status in AppConfig.truckStatuses)
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                count: countOf(status),
                selected: statusFilter == status,
                onTap: () {
                  ref.read(truckStatusProvider.notifier).state = status;
                  ref.read(truckPageProvider.notifier).state = 1;
                },
              ),
          ];
          final filteredEmpty = loaded.isEmpty && _hasFilters(ref);
          final countLabel = context.tr(
            page.total == 1
                ? 'trucks.resultCountOne'
                : 'trucks.resultCountOther',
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
                    title: context.tr('trucks.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('trucks.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.searchReference'),
                      onChanged: (value) {
                        ref.read(truckSearchProvider.notifier).state = value;
                        ref.read(truckPageProvider.notifier).state = 1;
                      },
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: FilterChipBar(chips: chips),
                    ),
                  ),
                  if (canManage)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(sidePad, 12, sidePad, 0),
                        child: _ManageActions(
                          onAdd: () => context.go('/trucks/new'),
                          onImport: () => showFleetImportSheet(
                            context,
                            ref,
                            FleetImportRequest(
                              namespace: 'trucks',
                              templateFilename: 'trucks-import-template.xlsx',
                              downloadTemplate: () => ref
                                  .read(fleetRepositoryProvider)
                                  .downloadTruckImportTemplate(),
                              importFile: ({required bytes, required filename}) =>
                                  ref.read(fleetRepositoryProvider).importTrucks(
                                        bytes: bytes,
                                        filename: filename,
                                      ),
                              onImported: (ref) {
                                ref.invalidate(trucksProvider);
                                ref.invalidate(fleetTrucksProvider);
                              },
                            ),
                          ),
                          addLabel: context.tr('trucks.add'),
                          importLabel: context.tr('trucks.import'),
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
                          messageKey: 'trucks.emptyFiltered',
                          clearKey: 'trucks.clearFilters',
                          icon: Icons.fire_truck_outlined,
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
                          message: context.tr('trucks.empty'),
                          icon: Icons.fire_truck_outlined,
                        ),
                      ),
                    )
                  else
                    ...[
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          16,
                          sidePad,
                          bottomPad,
                        ),
                        sliver: SliverToBoxAdapter(
                          child: _TruckTicketGrid(
                            items: loaded,
                            columns: cols,
                            locale: locale,
                            canManage: canManage,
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
                              onPage: (p) => ref
                                  .read(truckPageProvider.notifier)
                                  .state = p,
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

class _ManageActions extends StatelessWidget {
  const _ManageActions({
    required this.onAdd,
    required this.onImport,
    required this.addLabel,
    required this.importLabel,
  });

  final VoidCallback onAdd;
  final VoidCallback onImport;
  final String addLabel;
  final String importLabel;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        FilledButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add, size: 18),
          label: Text(addLabel, style: const TextStyle(fontWeight: FontWeight.w800)),
          style: FilledButton.styleFrom(
            backgroundColor: HomeV2Tokens.brand,
            foregroundColor: AppColors.white,
            minimumSize: const Size(0, 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
        OutlinedButton.icon(
          onPressed: onImport,
          icon: const Icon(Icons.table_view_outlined, size: 18),
          label: Text(
            importLabel,
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: HomeV2Tokens.brand,
            side: const BorderSide(color: HomeV2Tokens.brand),
            minimumSize: const Size(0, 40),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

class _TruckTicketGrid extends StatelessWidget {
  const _TruckTicketGrid({
    required this.items,
    required this.columns,
    required this.locale,
    required this.canManage,
  });

  final List<Truck> items;
  final int columns;
  final String locale;
  final bool canManage;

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
              _TruckTicket(
                truck: items[i],
                locale: locale,
                canManage: canManage,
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
                  _TruckTicket(
                    truck: item,
                    locale: locale,
                    canManage: canManage,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TruckTicket extends StatelessWidget {
  const _TruckTicket({
    required this.truck,
    required this.locale,
    required this.canManage,
  });

  final Truck truck;
  final String locale;
  final bool canManage;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final type = context.l10n.truckType(truck.type, label: truck.typeLabel);
    final makeModel = [truck.make, truck.model]
        .whereType<String>()
        .where((v) => v.trim().isNotEmpty)
        .join(' ');
    final capacity =
        '${Formatters.number(truck.capacityTons, locale: locale)} ${context.tr('common.tons')}';

    return TicketCard(
      onTap: () => _showTruckDetails(
        context,
        truck,
        locale: locale,
        onEdit: canManage ? () => context.go('/trucks/${truck.id}/edit') : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  truck.plateNumber ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              StatusPill(status: truck.status),
            ],
          ),
          const TicketDashedDivider(),
          Text(
            type,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? AppColors.cream : AppColors.ink,
              fontWeight: FontWeight.w700,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            [
              if (makeModel.isNotEmpty) makeModel,
              capacity,
              if ((truck.assignedDriver?.name ?? '').isNotEmpty)
                truck.assignedDriver!.name!,
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyFiltered extends StatelessWidget {
  const _EmptyFiltered({
    required this.messageKey,
    required this.clearKey,
    required this.icon,
    required this.onClear,
  });

  final String messageKey;
  final String clearKey;
  final IconData icon;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(
          icon,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr(messageKey),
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
            context.tr(clearKey),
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

void _showTruckDetails(
  BuildContext context,
  Truck truck, {
  required String locale,
  VoidCallback? onEdit,
}) {
  String text(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '—';
    }
    return value;
  }

  String measure(num? value, String unit) {
    if (value == null) {
      return '—';
    }
    return '${Formatters.number(value, locale: locale)} $unit';
  }

  final equipment = truck.equipment
      .map((item) {
        final name = item.name ?? '';
        if (name.isEmpty) {
          return '';
        }
        if (item.quantity == null) {
          return name;
        }
        return '$name · ${item.quantity}';
      })
      .where((line) => line.isNotEmpty)
      .join('\n');

  showRecordDetails(
    context,
    title: context.tr('trucks.details'),
    onEdit: onEdit,
    fields: [
      InfoField(
        label: context.tr('trucks.plate'),
        value: text(truck.plateNumber),
      ),
      InfoField(
        label: context.tr('common.type'),
        value: context.l10n.truckType(truck.type, label: truck.typeLabel),
      ),
      InfoField(
        label: context.tr('common.status'),
        value: context.l10n.status(truck.status),
      ),
      InfoField(label: context.tr('trucks.make'), value: text(truck.make)),
      InfoField(label: context.tr('trucks.model'), value: text(truck.model)),
      InfoField(
        label: context.tr('trucks.year'),
        value: truck.year?.toString() ?? '—',
      ),
      InfoField(
        label: context.tr('trucks.capacityTons'),
        value: measure(truck.capacityTons, context.tr('common.tons')),
      ),
      InfoField(
        label: context.tr('trucks.tripLoadLimit'),
        value: measure(
          truck.tripLoadLimitTons ?? truck.tripLoadTons,
          context.tr('common.tons'),
        ),
      ),
      InfoField(
        label: context.tr('trucks.volume'),
        value: measure(truck.volumeCbm, context.tr('common.cbm')),
      ),
      InfoField(
        label: context.tr('trucks.length'),
        value: truck.cargoLengthM == null
            ? '—'
            : Formatters.number(truck.cargoLengthM, locale: locale),
      ),
      InfoField(
        label: context.tr('trucks.width'),
        value: truck.cargoWidthM == null
            ? '—'
            : Formatters.number(truck.cargoWidthM, locale: locale),
      ),
      InfoField(
        label: context.tr('trucks.height'),
        value: truck.cargoHeightM == null
            ? '—'
            : Formatters.number(truck.cargoHeightM, locale: locale),
      ),
      InfoField(
        label: context.tr('trucks.axles'),
        value: truck.axleCount?.toString() ?? '—',
      ),
      InfoField(
        label: context.tr('trucks.assignedDriver'),
        value: text(truck.assignedDriver?.name),
      ),
      InfoField(
        label: context.tr('trucks.insurance'),
        value: Formatters.expiryDate(
          truck.insuranceExpiresAt,
          locale: locale,
          expiredLabel: context.tr('status.expired'),
        ),
      ),
      InfoField(
        label: context.tr('trucks.equipmentSection'),
        value: equipment.isEmpty
            ? context.tr('trucks.equipmentEmpty')
            : equipment,
        wide: true,
      ),
    ],
    extra: RequiredDocumentsSection(
      types: const ['insurance', 'vehicle_registration'],
      documents: truck.documents,
    ),
  );
}
