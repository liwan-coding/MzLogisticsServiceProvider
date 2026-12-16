import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/api/paginated.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/equipment.dart';
import '../../../shared/models/truck.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import '../../../shared/widgets/info_grid.dart';
import '../../../shared/widgets/phone_sheet.dart';
import '../../../shared/widgets/record_details_dialog.dart';
import '../../fleet/presentation/fleet_screen.dart';
import '../../fleet/presentation/import_fleet_sheet.dart';
import '../../trucks/presentation/trucks_screen.dart';

final equipmentPageProvider = StateProvider<int>((ref) => 1);
final equipmentSearchProvider = StateProvider<String>((ref) => '');
final equipmentStatusProvider = StateProvider<String?>((ref) => null);
final equipmentPlacementProvider = StateProvider<String?>((ref) => null);
final equipmentListProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(equipmentPageProvider);
  final search = ref.watch(equipmentSearchProvider);
  final status = ref.watch(equipmentStatusProvider);
  final placement = ref.watch(equipmentPlacementProvider);
  final page = await ref.watch(fleetRepositoryProvider).equipment(
        page: pageNumber,
        search: search,
        status: status,
        placement: placement,
      );
  return resolveFilteredPage(
    live: page,
    page: pageNumber,
    matches: (item) {
      final placementOk = placement == null ||
          placement.isEmpty ||
          (placement == 'company' && item.isCompanyEquipment) ||
          (placement == 'truck' && !item.isCompanyEquipment);
      return matchesStatus(item.status, status) &&
          matchesAnyNeedle([item.name, item.type, item.truckPlate], search) &&
          placementOk;
    },
  );
});

class EquipmentScreen extends ConsumerWidget {
  const EquipmentScreen({super.key});

  void _clearFilters(WidgetRef ref) {
    ref.read(equipmentStatusProvider.notifier).state = null;
    ref.read(equipmentPlacementProvider.notifier).state = null;
    ref.read(equipmentSearchProvider.notifier).state = '';
    ref.read(equipmentPageProvider.notifier).state = 1;
  }

  bool _hasFilters(WidgetRef ref) {
    return ref.watch(equipmentStatusProvider) != null ||
        ref.watch(equipmentPlacementProvider) != null ||
        ref.watch(equipmentSearchProvider).trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.fleetView)) {
      return const NoPermissionState();
    }
    final canManage = session.permissions.can(AppPermissions.fleetManage);
    final statusFilter = ref.watch(equipmentStatusProvider);
    final placementFilter = ref.watch(equipmentPlacementProvider);
    final asyncItems = ref.watch(equipmentListProvider);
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
        ref.invalidate(equipmentListProvider);
        await ref.read(equipmentListProvider.future);
      },
      child: asyncItems.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('equipment.titleShort'),
              countLabel: context.tr(
                'equipment.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('equipment.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.search'),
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
              title: context.tr('equipment.titleShort'),
              countLabel: context.tr('equipment.titleShort'),
              description: context.tr('equipment.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.search'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(equipmentListProvider),
              ),
            ),
          ],
        ),
        data: (page) {
          final loaded = page.items;
          int countOf(String? status) =>
              loaded.where((e) => e.status == status).length;
          final chips = [
            FilterChipSpec(
              id: 'all',
              label: context.tr('equipment.filterAll'),
              count: loaded.length,
              selected: statusFilter == null,
              onTap: () {
                ref.read(equipmentStatusProvider.notifier).state = null;
                ref.read(equipmentPageProvider.notifier).state = 1;
              },
            ),
            for (final status in AppConfig.equipmentStatuses)
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                count: countOf(status),
                selected: statusFilter == status,
                onTap: () {
                  ref.read(equipmentStatusProvider.notifier).state = status;
                  ref.read(equipmentPageProvider.notifier).state = 1;
                },
              ),
            FilterChipSpec(
              id: 'company',
              label: context.tr('equipment.placementCompany'),
              selected: placementFilter == 'company',
              onTap: () {
                ref.read(equipmentPlacementProvider.notifier).state =
                    placementFilter == 'company' ? null : 'company';
                ref.read(equipmentPageProvider.notifier).state = 1;
              },
            ),
            FilterChipSpec(
              id: 'truck',
              label: context.tr('equipment.placementTruck'),
              selected: placementFilter == 'truck',
              onTap: () {
                ref.read(equipmentPlacementProvider.notifier).state =
                    placementFilter == 'truck' ? null : 'truck';
                ref.read(equipmentPageProvider.notifier).state = 1;
              },
            ),
          ];
          final filteredEmpty = loaded.isEmpty && _hasFilters(ref);
          final countLabel = context.tr(
            page.total == 1
                ? 'equipment.resultCountOne'
                : 'equipment.resultCountOther',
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
                    title: context.tr('equipment.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('equipment.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.search'),
                      onChanged: (value) {
                        ref.read(equipmentSearchProvider.notifier).state =
                            value;
                        ref.read(equipmentPageProvider.notifier).state = 1;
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
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: [
                            FilledButton.icon(
                              onPressed: () => _openForm(context, ref),
                              icon: const Icon(Icons.add, size: 18),
                              label: Text(
                                context.tr('equipment.add'),
                                style: const TextStyle(fontWeight: FontWeight.w800),
                              ),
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
                              onPressed: () => showFleetImportSheet(
                                context,
                                ref,
                                FleetImportRequest(
                                  namespace: 'equipment',
                                  templateFilename:
                                      'equipment-import-template.xlsx',
                                  downloadTemplate: () => ref
                                      .read(fleetRepositoryProvider)
                                      .downloadEquipmentImportTemplate(),
                                  importFile: (
                                          {required bytes, required filename}) =>
                                      ref
                                          .read(fleetRepositoryProvider)
                                          .importEquipment(
                                            bytes: bytes,
                                            filename: filename,
                                          ),
                                  onImported: (ref) {
                                    ref.invalidate(equipmentListProvider);
                                    ref.invalidate(fleetEquipmentProvider);
                                    ref.invalidate(trucksProvider);
                                  },
                                ),
                              ),
                              icon: const Icon(Icons.table_view_outlined, size: 18),
                              label: Text(
                                context.tr('equipment.import'),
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
                        ),
                      ),
                    ),
                  if (filteredEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad, 24, sidePad, bottomPad,
                        ),
                        child: _EquipmentEmptyFiltered(
                          onClear: () => _clearFilters(ref),
                        ),
                      ),
                    )
                  else if (loaded.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad, 24, sidePad, bottomPad,
                        ),
                        child: EmptyState(
                          message: context.tr('equipment.empty'),
                          icon: Icons.handyman_outlined,
                        ),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        sidePad, 16, sidePad, bottomPad,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _EquipmentTicketGrid(
                          items: loaded,
                          columns: cols,
                          canManage: canManage,
                          onOpen: (item) => _showEquipmentDetails(
                            context,
                            item,
                            onEdit: canManage
                                ? () => _openForm(context, ref, item)
                                : null,
                          ),
                          onEdit: canManage
                              ? (item) => _openForm(context, ref, item)
                              : null,
                        ),
                      ),
                    ),
                    if (page.lastPage > 1)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(
                            sidePad, 0, sidePad, bottomPad,
                          ),
                          child: _EquipmentPager(
                            current: page.currentPage,
                            last: page.lastPage,
                            onPage: (p) => ref
                                .read(equipmentPageProvider.notifier)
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

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, [
    EquipmentItem? existing,
  ]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final type = TextEditingController(text: existing?.type ?? '');
    final quantity = TextEditingController(text: '${existing?.quantity ?? 1}');
    var status = existing?.status ?? 'available';
    var truckValue = existing?.truckId?.toString() ?? '';
    final formKey = GlobalKey<FormState>();
    final trucksFuture = ref.read(fleetRepositoryProvider).trucks(perPage: 100);
    await showAdaptiveFormSurface<void>(
      context: context,
      title: context.tr(existing == null ? 'equipment.add' : 'equipment.edit'),
      body: (context, setState) {
        return Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppTextField(
                label: context.tr('equipment.name'),
                controller: name,
                required: true,
                validator: (value) => AppValidators.required(
                  value,
                  context.tr('validation.required'),
                ),
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: context.tr('common.type'),
                controller: type,
              ),
              const SizedBox(height: 12),
              AppTextField(
                label: context.tr('equipment.quantity'),
                controller: quantity,
                required: true,
                keyboardType: TextInputType.number,
                validator: (value) => AppValidators.positiveInt(
                  value,
                  context.tr('validation.positive'),
                ),
              ),
              const SizedBox(height: 12),
              AppDropdown<String>(
                label: context.tr('common.status'),
                value: status,
                items: [
                  for (final item in AppConfig.equipmentStatuses)
                    DropdownMenuItem(
                      value: item,
                      child: Text(context.l10n.status(item)),
                    ),
                ],
                onChanged: (value) => setState(() => status = value ?? status),
              ),
              const SizedBox(height: 12),
              FutureBuilder<Paginated<Truck>>(
                future: trucksFuture,
                builder: (context, snapshot) {
                  final trucks = [
                    ...snapshot.data?.items ?? const <Truck>[],
                  ];
                  final selectedId = int.tryParse(truckValue);
                  if (selectedId != null &&
                      !trucks.any((truck) => truck.id == selectedId)) {
                    trucks.insert(
                      0,
                      Truck(
                        id: selectedId,
                        plateNumber: existing?.truckPlate,
                      ),
                    );
                  }
                  return AppDropdown<String>(
                    label: context.tr('equipment.assignment'),
                    value: truckValue,
                    items: [
                      DropdownMenuItem(
                        value: '',
                        child: Text(context.tr('equipment.companyPool')),
                      ),
                      for (final truck in trucks)
                        DropdownMenuItem(
                          value: '${truck.id}',
                          child: Text(truck.plateNumber ?? '${truck.id}'),
                        ),
                    ],
                    onChanged: (value) =>
                        setState(() => truckValue = value ?? ''),
                  );
                },
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('equipment.assignmentHint'),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
        );
      },
      actions: (context, setState) => [
        OutlinedButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('common.cancel')),
        ),
        FilledButton(
          onPressed: () async {
            if (!formKey.currentState!.validate()) {
              return;
            }
            final payload = {
              'name': name.text.trim(),
              'type': type.text.trim(),
              'quantity': int.parse(quantity.text),
              'status': status,
              'truck_id': truckValue.isEmpty ? null : int.parse(truckValue),
            };
            try {
              final repository = ref.read(fleetRepositoryProvider);
              if (existing == null) {
                await repository.createEquipment(payload);
              } else {
                await repository.updateEquipment(existing.id, payload);
              }
              ref.invalidate(equipmentListProvider);
              ref.invalidate(fleetEquipmentProvider);
              ref.invalidate(trucksProvider);
              if (context.mounted) {
                Navigator.pop(context);
                showAppSnack(
                  context,
                  context.tr(
                    existing == null ? 'equipment.saved' : 'equipment.updated',
                  ),
                );
              }
            } on ApiException catch (error) {
              if (context.mounted) {
                showAppSnack(context, error.message);
              }
            }
          },
          child: Text(context.tr('common.save')),
        ),
      ],
    );
    name.dispose();
    type.dispose();
    quantity.dispose();
  }
}

void _showEquipmentDetails(
  BuildContext context,
  EquipmentItem item, {
  VoidCallback? onEdit,
}) {
  String text(String? value) {
    if (value == null || value.trim().isEmpty) {
      return '—';
    }
    return value;
  }

  showRecordDetails(
    context,
    title: context.tr('equipment.details'),
    onEdit: onEdit,
    fields: [
      InfoField(label: context.tr('equipment.name'), value: text(item.name)),
      InfoField(label: context.tr('common.type'), value: text(item.type)),
      InfoField(
        label: context.tr('equipment.quantity'),
        value: '${item.quantity ?? 0}',
      ),
      InfoField(
        label: context.tr('common.status'),
        value: context.l10n.status(item.status),
      ),
      InfoField(
        label: context.tr('equipment.assignment'),
        value: _assignmentLabel(context, item),
        wide: true,
      ),
    ],
  );
}

String _assignmentLabel(BuildContext context, EquipmentItem item) {
  final plate = item.truckPlate;
  if (item.truckId == null) {
    return context.tr('equipment.companyPool');
  }
  if (plate == null || plate.isEmpty) {
    return context.tr('equipment.placementTruck');
  }
  return context.tr('equipment.attachedTo', {'plate': plate});
}

class _EquipmentTicketGrid extends StatelessWidget {
  const _EquipmentTicketGrid({
    required this.items,
    required this.columns,
    required this.canManage,
    required this.onOpen,
    this.onEdit,
  });

  final List<EquipmentItem> items;
  final int columns;
  final bool canManage;
  final void Function(EquipmentItem) onOpen;
  final void Function(EquipmentItem)? onEdit;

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
              _EquipmentTicket(
                item: items[i],
                onOpen: () => onOpen(items[i]),
                onEdit: onEdit == null ? null : () => onEdit!(items[i]),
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
                  _EquipmentTicket(
                    item: item,
                    onOpen: () => onOpen(item),
                    onEdit: onEdit == null ? null : () => onEdit!(item),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _EquipmentTicket extends StatelessWidget {
  const _EquipmentTicket({
    required this.item,
    required this.onOpen,
    this.onEdit,
  });

  final EquipmentItem item;
  final VoidCallback onOpen;
  final VoidCallback? onEdit;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return TicketCard(
      onTap: onOpen,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              StatusPill(status: item.status),
            ],
          ),
          const TicketDashedDivider(),
          Text(
            [
              if ((item.type ?? '').isNotEmpty) item.type!,
              '${item.quantity ?? 0}',
              _assignmentLabel(context, item),
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          if (onEdit != null) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                onPressed: onEdit,
                child: Text(
                  context.tr('common.edit'),
                  style: const TextStyle(
                    color: HomeV2Tokens.brand,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _EquipmentEmptyFiltered extends StatelessWidget {
  const _EquipmentEmptyFiltered({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(
          Icons.handyman_outlined,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('equipment.emptyFiltered'),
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
            context.tr('equipment.clearFilters'),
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

class _EquipmentPager extends StatelessWidget {
  const _EquipmentPager({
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
