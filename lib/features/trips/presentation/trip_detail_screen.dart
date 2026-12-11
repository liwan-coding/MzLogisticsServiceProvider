import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/page_visuals.dart';
import '../../../core/utils/directional_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/info_grid.dart';
import '../../../shared/widgets/location_preview.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/phone_list.dart';
import '../../../shared/widgets/section_card.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../dispatch/presentation/assign_sheet.dart';
import 'trips_screen.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final locale = Localizations.localeOf(context).languageCode;
    return AppPage(
      child: AsyncBody(
        value: ref.watch(tripDetailProvider(id)),
        onRetry: () => ref.invalidate(tripDetailProvider(id)),
        builder: (trip) {
          final routeLabel = routeLabelOf(context, trip.pickupCity, trip.deliveryCity);
          final phone = isPhoneLayout(context);
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              DetailBackLink(label: context.tr('trips.backToList'), path: '/trips'),
              const SizedBox(height: 4),
              PageHeader(
                title: trip.reference ?? context.tr('trips.detailTitle'),
                subtitle: context.tr('trips.notAJob'),
                phoneHideChrome: true,
                headerActions: phone
                    ? [
                        if (session.permissions.can(AppPermissions.tripsAssign) &&
                            trip.canAssign)
                          PageHeaderAction(
                            label: context.tr('common.assign'),
                            icon: Icons.assignment_ind_outlined,
                            primary: true,
                            onPressed: () =>
                                showAssignSheet(context, ref, trip: trip),
                          ),
                      ]
                    : const [],
                actions: phone
                    ? const []
                    : [
                        StatusBadge(status: trip.status),
                        if (session.permissions.can(AppPermissions.tripsAssign) &&
                            trip.canAssign)
                          AppButton(
                            label: context.tr('common.assign'),
                            amber: true,
                            icon: Icons.assignment_ind_outlined,
                            onPressed: () =>
                                showAssignSheet(context, ref, trip: trip),
                          ),
                      ],
              ),
              const SizedBox(height: 12),
              ResponsiveSplit(
                primary: SectionCard(
                  title: phone ? null : context.tr('trips.detailTitle'),
                  icon: phone ? null : Icons.route_outlined,
                  tone: IconTone.success,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      DetailHero(
                        title: routeLabel ??
                            (trip.reference ?? context.tr('trips.detailTitle')),
                        subtitle: phone
                            ? (trip.reference ?? context.tr('trips.notAJob'))
                            : routeLabel,
                        icon: Icons.route_outlined,
                        tone: IconTone.success,
                        compact: phone,
                        chips: [
                          StatusBadge(status: trip.status),
                          if (!phone && trip.sequence != null)
                            DetailChip(
                              label: '${context.tr('trips.sequence')} ${trip.sequence}',
                              icon: Icons.format_list_numbered_rounded,
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      InfoGrid(
                        fields: [
                          InfoField(
                            label: context.tr('trips.sequence'),
                            value: '${trip.sequence ?? ''}',
                            icon: Icons.format_list_numbered_rounded,
                          ),
                          InfoField(
                            label: context.tr('trips.planned'),
                            value: Formatters.number(trip.plannedQuantity, locale: locale),
                            icon: Icons.inventory_2_outlined,
                            tone: IconTone.info,
                          ),
                          InfoField(
                            label: context.tr('jobs.delivered'),
                            value: Formatters.number(trip.deliveredQuantity, locale: locale),
                            icon: Icons.done_all_rounded,
                            tone: IconTone.success,
                          ),
                          if (trip.otpRequired)
                            InfoField(
                              label: context.tr('trips.otp'),
                              value: context.tr('trips.otpReceiverHolds'),
                              icon: Icons.pin_outlined,
                              tone: IconTone.warning,
                            ),
                          if (trip.scheduledDepartureAt != null)
                            InfoField(
                              label: context.tr('trips.scheduledDeparture'),
                              value: Formatters.dateTime(trip.scheduledDepartureAt, locale: locale),
                              icon: Icons.schedule_outlined,
                              tone: IconTone.warning,
                            ),
                          if (trip.etaAt != null)
                            InfoField(
                              label: context.tr('trips.eta'),
                              value: Formatters.dateTime(trip.etaAt, locale: locale),
                              icon: Icons.schedule_outlined,
                              tone: IconTone.warning,
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      LocationPreview(
                        title: context.tr('shipments.pickup'),
                        address: trip.pickupAddress,
                        city: trip.pickupCity,
                        lat: trip.pickupLat,
                        lng: trip.pickupLng,
                      ),
                      LocationPreview(
                        title: context.tr('shipments.delivery'),
                        address: trip.deliveryAddress,
                        city: trip.deliveryCity,
                        lat: trip.deliveryLat,
                        lng: trip.deliveryLng,
                      ),
                    ],
                  ),
                ),
                secondary: Column(
                  children: [
                    SectionCard(
                      title: context.tr('trips.assignedTo'),
                      icon: Icons.badge_outlined,
                      tone: IconTone.teal,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InfoGrid(
                            fields: [
                              InfoField(
                                label: context.tr('common.truck'),
                                value: trip.truck?.plateNumber ?? '—',
                                icon: Icons.fire_truck_outlined,
                                tone: IconTone.teal,
                              ),
                              InfoField(
                                label: context.tr('common.driver'),
                                value: trip.driver?.name ?? '—',
                                icon: Icons.badge_outlined,
                                tone: IconTone.success,
                              ),
                            ],
                          ),
                          if (trip.job != null) ...[
                            const SizedBox(height: 12),
                            AppButton(
                              label: context.tr('trips.openJob'),
                              outlined: true,
                              icon: Icons.work_outline_rounded,
                              onPressed: () => context.go('/jobs/${trip.job!.id}'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (trip.proofOfDelivery != null) ...[
                      const SizedBox(height: 12),
                      SectionCard(
                        title: context.tr('trips.pod'),
                        icon: Icons.verified_outlined,
                        tone: IconTone.success,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            InfoGrid(
                              fields: [
                                InfoField(
                                  label: context.tr('auth.name'),
                                  value: trip.proofOfDelivery!.receiverName ?? '—',
                                  icon: Icons.person_outline_rounded,
                                ),
                                InfoField(
                                  label: context.tr('common.quantity'),
                                  value: Formatters.number(trip.proofOfDelivery!.receivedQuantity, locale: locale),
                                  icon: Icons.inventory_2_outlined,
                                  tone: IconTone.success,
                                ),
                              ],
                            ),
                            if (trip.proofOfDelivery!.invoicePath != null)
                              _PodDocumentBlock(
                                label: context.tr('trips.invoice'),
                                path: ApiEndpoints.tripPodInvoice(id),
                              ),
                            if (trip.proofOfDelivery!.weightTicketPath != null)
                              _PodDocumentBlock(
                                label: context.tr('trips.weightTicket'),
                                path: ApiEndpoints.tripPodWeightTicket(id),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (session.permissions.can(AppPermissions.tripsUpdate) && trip.nextStatus != null) ...[
                const SizedBox(height: 16),
                AppButton(
                  label: '${context.tr('trips.nextStatus')}: ${context.l10n.status(trip.nextStatus)}',
                  icon: Icons.fast_forward_rounded,
                  onPressed: () async {
                    try {
                      await ref.read(tripRepositoryProvider).updateStatus(id, trip.nextStatus!);
                      ref.invalidate(tripDetailProvider(id));
                      ref.invalidate(tripsProvider);
                      if (context.mounted) {
                        showAppSnack(context, context.tr('trips.statusUpdated'));
                      }
                    } on ApiException catch (error) {
                      if (context.mounted) {
                        showAppSnack(context, error.message);
                      }
                    }
                  },
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

final _podDocumentProvider = FutureProvider.autoDispose.family<Uint8List, String>((ref, path) async {
  final bytes = await ref.watch(apiClientProvider).getBytes(path);
  return Uint8List.fromList(bytes);
});

class _PodDocumentBlock extends ConsumerWidget {
  const _PodDocumentBlock({required this.label, required this.path});

  final String label;
  final String path;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final image = ref.watch(_podDocumentProvider(path));
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          image.when(
            data: (bytes) => DecoratedBox(
              decoration: BoxDecoration(
                color: AppColors.surface,
                border: Border.all(color: AppColors.border),
                borderRadius: BorderRadius.circular(8),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.memory(
                  bytes,
                  height: 180,
                  width: double.infinity,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            loading: () => const SizedBox(
              height: 120,
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (_, _) => Text(
              context.tr('common.error'),
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}
