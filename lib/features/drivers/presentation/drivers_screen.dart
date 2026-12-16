import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/validators.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/document.dart';
import '../../../shared/models/driver_invite.dart';
import '../../../shared/models/user.dart';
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
import '../../../shared/widgets/phone_list.dart';
import '../../../shared/widgets/record_details_dialog.dart';
import '../../documents/presentation/required_documents_section.dart';
import '../../fleet/presentation/fleet_screen.dart';
import 'import_drivers_sheet.dart';

final driverPageProvider = StateProvider<int>((ref) => 1);
final driverSearchProvider = StateProvider<String>((ref) => '');
final driverStatusProvider = StateProvider<String?>((ref) => null);
final driversListProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(driverPageProvider);
  final search = ref.watch(driverSearchProvider);
  final status = ref.watch(driverStatusProvider);
  final page = await ref.watch(fleetRepositoryProvider).drivers(
        page: pageNumber,
        search: search,
        status: status,
      );
  return resolveFilteredPage(
    live: page,
    page: pageNumber,
    matches: (item) =>
        matchesStatus(item.displayStatus, status) &&
        matchesAnyNeedle(
          [item.name, item.phone, item.driverProfile?.licenseNumber],
          search,
        ),
  );
});

class DriversScreen extends ConsumerWidget {
  const DriversScreen({super.key});

  void _clearFilters(WidgetRef ref) {
    ref.read(driverStatusProvider.notifier).state = null;
    ref.read(driverSearchProvider.notifier).state = '';
    ref.read(driverPageProvider.notifier).state = 1;
  }

  bool _hasFilters(WidgetRef ref) {
    return ref.watch(driverStatusProvider) != null ||
        ref.watch(driverSearchProvider).trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.driversView)) {
      return const NoPermissionState();
    }
    final locale = Localizations.localeOf(context).languageCode;
    final canManage = session.permissions.can(AppPermissions.driversManage);
    final statusFilter = ref.watch(driverStatusProvider);
    final asyncDrivers = ref.watch(driversListProvider);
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
        ref.invalidate(driversListProvider);
        await ref.read(driversListProvider.future);
      },
      child: asyncDrivers.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('drivers.titleShort'),
              countLabel: context.tr(
                'drivers.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('drivers.listDescription'),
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
              title: context.tr('drivers.titleShort'),
              countLabel: context.tr('drivers.titleShort'),
              description: context.tr('drivers.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('common.search'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(driversListProvider),
              ),
            ),
          ],
        ),
        data: (page) {
          final loaded = page.items;
          int countOf(String? status) =>
              loaded.where((d) => d.displayStatus == status).length;
          final chips = [
            FilterChipSpec(
              id: 'all',
              label: context.tr('drivers.filterAll'),
              count: loaded.length,
              selected: statusFilter == null,
              onTap: () {
                ref.read(driverStatusProvider.notifier).state = null;
                ref.read(driverPageProvider.notifier).state = 1;
              },
            ),
            for (final status in AppConfig.driverStatuses)
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                count: countOf(status),
                selected: statusFilter == status,
                onTap: () {
                  ref.read(driverStatusProvider.notifier).state = status;
                  ref.read(driverPageProvider.notifier).state = 1;
                },
              ),
          ];
          final filteredEmpty = loaded.isEmpty && _hasFilters(ref);
          final countLabel = context.tr(
            page.total == 1
                ? 'drivers.resultCountOne'
                : 'drivers.resultCountOther',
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
                    title: context.tr('drivers.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('drivers.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('common.search'),
                      onChanged: (value) {
                        ref.read(driverSearchProvider.notifier).state = value;
                        ref.read(driverPageProvider.notifier).state = 1;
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
                                context.tr('drivers.add'),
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
                              onPressed: () =>
                                  showImportDriversSheet(context, ref),
                              icon: const Icon(Icons.table_view_outlined, size: 18),
                              label: Text(
                                context.tr('drivers.import'),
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
                        child: _DriversEmptyFiltered(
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
                          message: context.tr('drivers.empty'),
                          icon: Icons.badge_outlined,
                        ),
                      ),
                    )
                  else ...[
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        sidePad, 16, sidePad, bottomPad,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _DriverTicketGrid(
                          items: loaded,
                          columns: cols,
                          locale: locale,
                          canManage: canManage,
                          onOpen: (item) => _showDriverDetails(
                            context,
                            item,
                            locale: locale,
                            onEdit: canManage
                                ? () => _openForm(context, ref, item)
                                : null,
                          ),
                          onEdit: canManage
                              ? (item) => _openForm(context, ref, item)
                              : null,
                          onResend: canManage
                              ? (item) => _resendInvite(context, ref, item)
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
                          child: _DriversPager(
                            current: page.currentPage,
                            last: page.lastPage,
                            onPage: (p) =>
                                ref.read(driverPageProvider.notifier).state = p,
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
    AppUser? existing,
  ]) async {
    final name = TextEditingController(text: existing?.name ?? '');
    final phone = TextEditingController(text: existing?.phone ?? '');
    final email = TextEditingController(text: existing?.email ?? '');
    final license = TextEditingController(
      text: existing?.driverProfile?.licenseNumber ?? '',
    );
    final expiry = TextEditingController(
      text: _dateInput(existing?.driverProfile?.licenseExpiresAt),
    );
    var status = existing?.driverProfile?.status ?? 'available';
    final formKey = GlobalKey<FormState>();
    var saving = false;
    var documents = List<CompanyDocument>.from(existing?.documents ?? const []);
    final pendingDocuments = <String, PendingUpload>{};
    DriverInviteResult? createdInvite;
    var saved = false;
    var closing = false;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setState) {
            final isPhone = isPhoneLayout(dialogContext);
            final formBody = Form(
                key: formKey,
                child: SizedBox(
                  width: isPhone ? null : 420,
                  child: SingleChildScrollView(
                    padding: isPhone ? const EdgeInsets.fromLTRB(16, 8, 16, 24) : null,
                    child: Column(
                      children: [
                        AppTextField(
                          label: context.tr('auth.name'),
                          controller: name,
                          required: true,
                          validator: (value) => AppValidators.required(
                            value,
                            context.tr('validation.required'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: context.tr('auth.phone'),
                          controller: phone,
                          required: true,
                          validator: (value) => AppValidators.required(
                            value,
                            context.tr('validation.required'),
                          ),
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: context.tr('drivers.emailOptional'),
                          controller: email,
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return null;
                            }
                            return AppValidators.email(
                              value,
                              context.tr('validation.email'),
                            );
                          },
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: context.tr('drivers.license'),
                          controller: license,
                        ),
                        const SizedBox(height: 12),
                        AppTextField(
                          label: context.tr('drivers.licenseExpiry'),
                          controller: expiry,
                          hint: 'YYYY-MM-DD',
                          validator: (value) => AppValidators.optionalCalendarDate(
                            value,
                            context.tr('validation.calendarDate'),
                          ),
                        ),
                        if (existing != null) ...[
                          const SizedBox(height: 12),
                          AppDropdown<String>(
                            label: context.tr('common.status'),
                            value: status,
                            items: [
                              for (final item in AppConfig.driverStatuses)
                                DropdownMenuItem(
                                  value: item,
                                  child: Text(context.l10n.status(item)),
                                ),
                            ],
                            onChanged: (value) =>
                                setState(() => status = value ?? status),
                          ),
                        ],
                        const SizedBox(height: 16),
                        RequiredDocumentsSection(
                          types: const ['driver_license', 'identity'],
                          documents: documents,
                          pending: pendingDocuments,
                          canUpload: !saving,
                          onUpload: (type, bytes, filename) async {
                            final driver = existing;
                            if (driver == null) {
                              setState(() {
                                pendingDocuments[type] = PendingUpload(
                                  bytes: bytes,
                                  filename: filename,
                                );
                              });
                              return;
                            }
                            final saved = await ref
                                .read(fleetRepositoryProvider)
                                .uploadDriverDocument(
                                  driverId: driver.id,
                                  type: type,
                                  bytes: bytes,
                                  filename: filename,
                                );
                            setState(() {
                              documents = [
                                for (final item in documents)
                                  if (item.type != type) item,
                                saved,
                              ];
                            });
                            if (context.mounted) {
                              showAppSnack(context, context.tr('documents.uploaded'));
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              );
            final cancelBtn = TextButton(
              onPressed: saving ? null : () => Navigator.pop(context),
              child: Text(context.tr('common.cancel')),
            );
            final saveBtn = FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) {
                        return;
                      }
                      setState(() => saving = true);
                      try {
                        final repository = ref.read(
                          fleetRepositoryProvider,
                        );
                        if (existing == null) {
                          createdInvite ??= await repository.createDriver({
                            'name': name.text.trim(),
                            'phone': phone.text.trim(),
                            if (email.text.trim().isNotEmpty)
                              'email': email.text.trim(),
                            if (license.text.isNotEmpty)
                              'license_number': license.text.trim(),
                            if (expiry.text.isNotEmpty)
                              'license_expires_at': expiry.text.trim(),
                          });
                          final result = createdInvite!;
                          for (final entry in pendingDocuments.entries) {
                            await repository.uploadDriverDocument(
                              driverId: result.driver.id,
                              type: entry.key,
                              bytes: entry.value.bytes,
                              filename: entry.value.filename,
                            );
                          }
                          pendingDocuments.clear();
                          saved = true;
                          closing = true;
                          if (context.mounted) {
                            Navigator.pop(context);
                          }
                        } else {
                          await repository.updateDriver(existing.id, {
                            'name': name.text.trim(),
                            'phone': phone.text.trim(),
                            'email': email.text.trim(),
                            'license_number': license.text.trim(),
                            'license_expires_at': expiry.text.trim(),
                            'status': status,
                          });
                          saved = true;
                          closing = true;
                          if (context.mounted) {
                            Navigator.pop(context);
                          }
                        }
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          showAppSnack(
                            context,
                            error.firstFieldError('phone') ??
                                error.firstFieldError('email') ??
                                error.message,
                          );
                        }
                      } finally {
                        if (!closing && context.mounted) {
                          setState(() => saving = false);
                        }
                      }
                    },
              child: Text(context.tr('common.save')),
            );
            if (isPhone) {
              return Dialog.fullscreen(
                child: Scaffold(
                  backgroundColor: AppColors.white,
                  appBar: AppBar(
                    title: Text(
                      dialogContext.tr(
                        existing == null ? 'drivers.add' : 'drivers.edit',
                      ),
                    ),
                    leading: IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: saving ? null : () => Navigator.pop(context),
                    ),
                  ),
                  body: formBody,
                  bottomNavigationBar: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: Row(
                        children: [
                          Expanded(child: cancelBtn),
                          const SizedBox(width: 8),
                          Expanded(child: saveBtn),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }
            return AlertDialog(
              title: Text(
                dialogContext.tr(existing == null ? 'drivers.add' : 'drivers.edit'),
              ),
              content: formBody,
              actions: [cancelBtn, saveBtn],
            );
          },
        );
      },
    );
    name.dispose();
    phone.dispose();
    email.dispose();
    license.dispose();
    expiry.dispose();
    if (!saved || !context.mounted) {
      return;
    }
    ref.invalidate(driversListProvider);
    ref.invalidate(fleetDriversProvider);
    final invite = createdInvite;
    if (invite != null) {
      await _showInviteResult(context, invite);
      return;
    }
    showAppSnack(context, context.tr('drivers.updated'));
  }
}

void _showDriverDetails(
  BuildContext context,
  AppUser driver, {
  required String locale,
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
    title: context.tr('drivers.details'),
    onEdit: onEdit,
    fields: [
      InfoField(label: context.tr('auth.name'), value: text(driver.name)),
      InfoField(label: context.tr('auth.phone'), value: text(driver.phone)),
      InfoField(label: context.tr('auth.email'), value: text(driver.email)),
      InfoField(
        label: context.tr('drivers.license'),
        value: text(driver.driverProfile?.licenseNumber),
      ),
      InfoField(
        label: context.tr('drivers.licenseExpiry'),
        value: Formatters.expiryDate(
          driver.driverProfile?.licenseExpiresAt,
          locale: locale,
          expiredLabel: context.tr('status.expired'),
        ),
      ),
      InfoField(
        label: context.tr('common.status'),
        value: context.l10n.status(driver.displayStatus),
      ),
      InfoField(
        label: context.tr('drivers.lastLogin'),
        value: Formatters.dateTime(driver.lastLoginAt, locale: locale),
      ),
    ],
    extra: RequiredDocumentsSection(
      types: const ['driver_license', 'identity'],
      documents: driver.documents,
    ),
  );
}

String _dateInput(String? raw) {
  if (raw == null || raw.isEmpty) {
    return '';
  }
  final match = RegExp(r'^(\d{4}-\d{2}-\d{2})').firstMatch(raw);
  if (match != null) {
    return match.group(1)!;
  }
  return raw;
}

Future<void> _resendInvite(
  BuildContext context,
  WidgetRef ref,
  AppUser driver,
) async {
  try {
    final result = await ref
        .read(fleetRepositoryProvider)
        .resendDriverInvite(driver.id);
    ref.invalidate(driversListProvider);
    if (context.mounted) {
      await _showInviteResult(context, result, resent: true);
    }
  } on ApiException catch (error) {
    if (context.mounted) {
      showAppSnack(context, error.firstFieldError('driver') ?? error.message);
    }
  }
}

Future<void> _showInviteResult(
  BuildContext context,
  DriverInviteResult result, {
  bool resent = false,
}) async {
  final code = formatActivationCode(result.activationCode);
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      return AlertDialog(
        title: Text(
          resent
              ? context.tr('drivers.inviteResent')
              : context.tr('drivers.inviteTitle'),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(context.tr('drivers.inviteReady')),
            if (result.whatsappSent) ...[
              const SizedBox(height: 8),
              Text(context.tr('drivers.whatsappSent')),
            ],
            const SizedBox(height: 16),
            SelectableText(
              code,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: 4,
                  ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: code));
              if (context.mounted) {
                showAppSnack(context, context.tr('drivers.inviteCopied'));
              }
            },
            child: Text(context.tr('drivers.copyInvite')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(context.tr('common.close')),
          ),
        ],
      );
    },
  );
}

class _DriverTicketGrid extends StatelessWidget {
  const _DriverTicketGrid({
    required this.items,
    required this.columns,
    required this.locale,
    required this.canManage,
    required this.onOpen,
    this.onEdit,
    this.onResend,
  });

  final List<AppUser> items;
  final int columns;
  final String locale;
  final bool canManage;
  final void Function(AppUser) onOpen;
  final void Function(AppUser)? onEdit;
  final void Function(AppUser)? onResend;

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
              _DriverTicket(
                driver: items[i],
                locale: locale,
                canManage: canManage,
                onOpen: () => onOpen(items[i]),
                onEdit: onEdit == null ? null : () => onEdit!(items[i]),
                onResend: onResend == null || !items[i].mustSetPassword
                    ? null
                    : () => onResend!(items[i]),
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
                  _DriverTicket(
                    driver: item,
                    locale: locale,
                    canManage: canManage,
                    onOpen: () => onOpen(item),
                    onEdit: onEdit == null ? null : () => onEdit!(item),
                    onResend: onResend == null || !item.mustSetPassword
                        ? null
                        : () => onResend!(item),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _DriverTicket extends StatelessWidget {
  const _DriverTicket({
    required this.driver,
    required this.locale,
    required this.canManage,
    required this.onOpen,
    this.onEdit,
    this.onResend,
  });

  final AppUser driver;
  final String locale;
  final bool canManage;
  final VoidCallback onOpen;
  final VoidCallback? onEdit;
  final VoidCallback? onResend;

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
                  driver.name ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
              ),
              StatusPill(status: driver.displayStatus),
            ],
          ),
          const TicketDashedDivider(),
          Text(
            [
              if ((driver.phone ?? '').isNotEmpty) driver.phone!,
              if ((driver.driverProfile?.licenseNumber ?? '').isNotEmpty)
                driver.driverProfile!.licenseNumber!,
              Formatters.expiryDate(
                driver.driverProfile?.licenseExpiresAt,
                locale: locale,
                expiredLabel: context.tr('status.expired'),
              ),
            ].where((e) => e.trim().isNotEmpty && e != '—').join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          if (onEdit != null || onResend != null) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                if (onEdit != null)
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
                if (onResend != null)
                  TextButton(
                    onPressed: onResend,
                    child: Text(
                      context.tr('drivers.resendInvite'),
                      style: const TextStyle(
                        color: HomeV2Tokens.amber,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _DriversEmptyFiltered extends StatelessWidget {
  const _DriversEmptyFiltered({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(
          Icons.badge_outlined,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('drivers.emptyFiltered'),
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
            context.tr('drivers.clearFilters'),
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

class _DriversPager extends StatelessWidget {
  const _DriversPager({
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
