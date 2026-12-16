import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/validators.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/truck_type.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_text_field.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import 'truck_type_providers.dart';
import 'truck_type_thumbnail.dart';

final truckTypeSearchProvider = StateProvider<String>((ref) => '');
final truckTypeStatusProvider = StateProvider<String?>((ref) => null);
final truckTypeSourceProvider = StateProvider<String?>((ref) => null);

class TruckTypesScreen extends ConsumerWidget {
  const TruckTypesScreen({super.key});

  void _clearFilters(WidgetRef ref) {
    ref.read(truckTypeStatusProvider.notifier).state = null;
    ref.read(truckTypeSourceProvider.notifier).state = null;
    ref.read(truckTypeSearchProvider.notifier).state = '';
  }

  bool _hasFilters(WidgetRef ref) {
    return ref.watch(truckTypeStatusProvider) != null ||
        ref.watch(truckTypeSourceProvider) != null ||
        ref.watch(truckTypeSearchProvider).trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.fleetManage)) {
      return const NoPermissionState();
    }

    final statusFilter = ref.watch(truckTypeStatusProvider);
    final sourceFilter = ref.watch(truckTypeSourceProvider);
    final asyncTypes = ref.watch(managedTruckTypesProvider);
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
        ref.invalidate(managedTruckTypesProvider);
        await ref.read(managedTruckTypesProvider.future);
      },
      child: asyncTypes.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('truckTypes.titleShort'),
              countLabel: context.tr(
                'truckTypes.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('truckTypes.listDescription'),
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
              title: context.tr('truckTypes.titleShort'),
              countLabel: context.tr('truckTypes.titleShort'),
              description: context.tr('truckTypes.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.search'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(managedTruckTypesProvider),
              ),
            ),
          ],
        ),
        data: (data) {
          final search =
              ref.watch(truckTypeSearchProvider).trim().toLowerCase();
          final status = statusFilter;
          final source = sourceFilter;
          final items = data.where((item) {
            if (search.isNotEmpty) {
              final haystack = '${item.name} ${item.nameAr} ${item.code}'
                  .toLowerCase();
              if (!haystack.contains(search)) return false;
            }
            if (status == 'active' && !item.isActive) return false;
            if (status == 'inactive' && item.isActive) return false;
            if (source == 'platform' && !item.isPlatform) return false;
            if (source == 'company' && item.isPlatform) return false;
            return true;
          }).toList();

          int countActive() => data.where((i) => i.isActive).length;
          int countInactive() => data.where((i) => !i.isActive).length;

          final chips = [
            FilterChipSpec(
              id: 'all',
              label: context.tr('truckTypes.filterAll'),
              count: data.length,
              selected: statusFilter == null,
              onTap: () =>
                  ref.read(truckTypeStatusProvider.notifier).state = null,
            ),
            FilterChipSpec(
              id: 'active',
              label: context.l10n.status('active'),
              count: countActive(),
              selected: statusFilter == 'active',
              onTap: () =>
                  ref.read(truckTypeStatusProvider.notifier).state = 'active',
            ),
            FilterChipSpec(
              id: 'inactive',
              label: context.l10n.status('inactive'),
              count: countInactive(),
              selected: statusFilter == 'inactive',
              onTap: () =>
                  ref.read(truckTypeStatusProvider.notifier).state = 'inactive',
            ),
            FilterChipSpec(
              id: 'platform',
              label: context.tr('truckTypes.platform'),
              selected: sourceFilter == 'platform',
              onTap: () => ref.read(truckTypeSourceProvider.notifier).state =
                  sourceFilter == 'platform' ? null : 'platform',
            ),
            FilterChipSpec(
              id: 'company',
              label: context.tr('truckTypes.company'),
              selected: sourceFilter == 'company',
              onTap: () => ref.read(truckTypeSourceProvider.notifier).state =
                  sourceFilter == 'company' ? null : 'company',
            ),
          ];

          final filteredEmpty = items.isEmpty && _hasFilters(ref);
          final countLabel = context.tr(
            items.length == 1
                ? 'truckTypes.resultCountOne'
                : 'truckTypes.resultCountOther',
            {'count': '${items.length}'},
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
                    title: context.tr('truckTypes.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('truckTypes.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.search'),
                      onChanged: (value) => ref
                          .read(truckTypeSearchProvider.notifier)
                          .state = value,
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: FilterChipBar(chips: chips),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(sidePad, 12, sidePad, 0),
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: FilledButton.icon(
                          onPressed: () => _openForm(context, ref),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(
                            context.tr('truckTypes.add'),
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
                      ),
                    ),
                  ),
                  if (filteredEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad, 24, sidePad, bottomPad,
                        ),
                        child: _TruckTypesEmptyFiltered(
                          onClear: () => _clearFilters(ref),
                        ),
                      ),
                    )
                  else if (items.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad, 24, sidePad, bottomPad,
                        ),
                        child: EmptyState(
                          message: context.tr('truckTypes.empty'),
                          icon: Icons.category_outlined,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        sidePad, 16, sidePad, bottomPad,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _TruckTypeTicketGrid(
                          items: items,
                          columns: cols,
                          onEdit: (item) =>
                              _openForm(context, ref, item: item),
                          onToggle: (item) => _toggle(context, ref, item),
                          onDelete: (item) => _delete(context, ref, item),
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

  Future<void> _toggle(
    BuildContext context,
    WidgetRef ref,
    TruckTypeOption item,
  ) async {
    if (item.id == null) {
      return;
    }
    try {
      await ref.read(truckTypeRepositoryProvider).update(item.id!, {
        'is_active': !item.isActive,
      });
      _refresh(ref);
      if (context.mounted) {
        showAppSnack(context, context.tr('truckTypes.saved'));
      }
    } on ApiException catch (error) {
      if (context.mounted) {
        showAppSnack(context, error.message);
      }
    }
  }

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    TruckTypeOption item,
  ) async {
    if (item.id == null) {
      return;
    }
    final confirmed = await showConfirmDialog(
      context,
      message: context.tr('truckTypes.deleteBody'),
      confirmLabel: context.tr('truckTypes.delete'),
    );
    if (!confirmed) {
      return;
    }
    try {
      await ref.read(truckTypeRepositoryProvider).delete(item.id!);
      _refresh(ref);
      if (context.mounted) {
        showAppSnack(context, context.tr('truckTypes.deleted'));
      }
    } on ApiException catch (error) {
      if (context.mounted) {
        showAppSnack(context, error.message);
      }
    }
  }

  Future<void> _openForm(
    BuildContext context,
    WidgetRef ref, {
    TruckTypeOption? item,
  }) async {
    final code = TextEditingController(text: item?.code ?? '');
    final name = TextEditingController(text: item?.name ?? '');
    final nameAr = TextEditingController(text: item?.nameAr ?? '');
    var isActive = item?.isActive ?? true;
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: Text(
            item == null
                ? context.tr('truckTypes.add')
                : context.tr('truckTypes.edit'),
          ),
          content: Form(
            key: formKey,
            child: SizedBox(
              width: 420,
              child: StatefulBuilder(
                builder: (context, setState) {
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppTextField(
                        label: context.tr('truckTypes.code'),
                        controller: code,
                        required: true,
                        enabled: item == null,
                        validator: (value) => AppValidators.required(
                          value,
                          context.tr('validation.required'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: context.tr('truckTypes.nameEn'),
                        controller: name,
                        required: true,
                        validator: (value) => AppValidators.required(
                          value,
                          context.tr('validation.required'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      AppTextField(
                        label: context.tr('truckTypes.nameAr'),
                        controller: nameAr,
                        required: true,
                        validator: (value) => AppValidators.required(
                          value,
                          context.tr('validation.required'),
                        ),
                      ),
                      const SizedBox(height: 12),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(context.tr('truckTypes.active')),
                        value: isActive,
                        onChanged: (value) => setState(() => isActive = value),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(context.tr('common.cancel')),
            ),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) {
                  return;
                }
                try {
                  final payload = {
                    'name': name.text.trim(),
                    'name_ar': nameAr.text.trim(),
                    'is_active': isActive,
                    if (item == null) 'code': code.text.trim(),
                  };
                  if (item == null) {
                    await ref.read(truckTypeRepositoryProvider).create(payload);
                  } else if (item.id != null) {
                    await ref
                        .read(truckTypeRepositoryProvider)
                        .update(item.id!, payload);
                  }
                  _refresh(ref);
                  if (context.mounted) {
                    Navigator.pop(context);
                    showAppSnack(context, context.tr('truckTypes.saved'));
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
      },
    );
    code.dispose();
    name.dispose();
    nameAr.dispose();
  }

  void _refresh(WidgetRef ref) {
    ref.invalidate(managedTruckTypesProvider);
    ref.invalidate(catalogTruckTypesProvider);
  }
}

class _TruckTypeTicketGrid extends StatelessWidget {
  const _TruckTypeTicketGrid({
    required this.items,
    required this.columns,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final List<TruckTypeOption> items;
  final int columns;
  final void Function(TruckTypeOption) onEdit;
  final void Function(TruckTypeOption) onToggle;
  final void Function(TruckTypeOption) onDelete;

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
              _TruckTypeTicket(
                item: items[i],
                onEdit: () => onEdit(items[i]),
                onToggle: () => onToggle(items[i]),
                onDelete: () => onDelete(items[i]),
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
                  _TruckTypeTicket(
                    item: item,
                    onEdit: () => onEdit(item),
                    onToggle: () => onToggle(item),
                    onDelete: () => onDelete(item),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TruckTypeTicket extends StatelessWidget {
  const _TruckTypeTicket({
    required this.item,
    required this.onEdit,
    required this.onToggle,
    required this.onDelete,
  });

  final TruckTypeOption item;
  final VoidCallback onEdit;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final arabic = context.l10n.isRtl;
    return TicketCard(
      onTap: item.canManage ? onEdit : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              TruckTypeThumbnail(url: item.imageUrl),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  item.displayName(arabic),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              StatusPill(status: item.isActive ? 'active' : 'inactive'),
            ],
          ),
          const TicketDashedDivider(),
          Text(
            [
              item.code,
              item.isPlatform
                  ? context.tr('truckTypes.platform')
                  : context.tr('truckTypes.company'),
            ].join(' · '),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          if (item.canManage) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: [
                TextButton(
                  onPressed: onEdit,
                  child: Text(
                    context.tr('common.edit'),
                    style: const TextStyle(
                      color: HomeV2Tokens.brand,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: onToggle,
                  child: Text(
                    item.isActive
                        ? context.tr('truckTypes.disable')
                        : context.tr('truckTypes.enable'),
                    style: TextStyle(
                      color: HomeV2Tokens.amber,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (!item.isSystem)
                  TextButton(
                    onPressed: onDelete,
                    child: Text(
                      context.tr('truckTypes.delete'),
                      style: const TextStyle(
                        color: HomeV2Tokens.crimson,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ] else
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context.tr('truckTypes.readOnly'),
                style: TextStyle(
                  color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _TruckTypesEmptyFiltered extends StatelessWidget {
  const _TruckTypesEmptyFiltered({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(
          Icons.category_outlined,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('truckTypes.emptyFiltered'),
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
            context.tr('truckTypes.clearFilters'),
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
