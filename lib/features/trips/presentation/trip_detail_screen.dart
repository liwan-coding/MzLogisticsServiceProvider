import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/detail_gradient_header.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/move_section_card.dart';
import '../../../shared/widgets/design/primary_action_bar.dart';
import '../../../shared/widgets/design/route_timeline.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import '../../dispatch/presentation/assign_sheet.dart';
import 'trips_screen.dart';

class TripDetailScreen extends ConsumerWidget {
  const TripDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);

    return AsyncBody(
      value: ref.watch(tripDetailProvider(id)),
      onRetry: () => ref.invalidate(tripDetailProvider(id)),
      builder: (trip) {
        final canAssign = session.permissions.can(AppPermissions.tripsAssign) &&
            trip.canAssign;
        final canAdvance = session.permissions.can(AppPermissions.tripsUpdate) &&
            trip.nextStatus != null;
        final showBar = canAssign || canAdvance;
        final origin = (trip.pickupCity?.trim().isNotEmpty ?? false)
            ? trip.pickupCity!.trim()
            : '—';
        final destination = (trip.deliveryCity?.trim().isNotEmpty ?? false)
            ? trip.deliveryCity!.trim()
            : '—';
        final hasQty = trip.plannedQuantity != null ||
            trip.deliveredQuantity != null;

        return Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: HomeLayout.contentMax),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: DetailGradientHeader(
                        title: trip.reference ??
                            context.tr('trips.detailTitle'),
                        subtitle: context.tr('trips.notAJob'),
                        status: trip.status,
                        backLabel: context.tr('trips.backToList'),
                        backPath: '/trips',
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        showBar ? bottomPad + 72 : bottomPad,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          TicketCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TicketRouteRow(
                                  origin: origin,
                                  destination: destination,
                                  status: trip.status,
                                ),
                                const TicketDashedDivider(),
                                if (trip.sequence != null)
                                  MoveInfoRow(
                                    label: context.tr('trips.sequence'),
                                    value: '${trip.sequence}',
                                    icon: Icons.format_list_numbered_rounded,
                                  ),
                                if (trip.scheduledDepartureAt != null)
                                  MoveInfoRow(
                                    label: context.tr('trips.scheduledDeparture'),
                                    value: Formatters.dateTime(
                                      trip.scheduledDepartureAt,
                                      locale: locale,
                                    ),
                                    icon: Icons.schedule_outlined,
                                  ),
                                if (trip.etaAt != null)
                                  MoveInfoRow(
                                    label: context.tr('trips.eta'),
                                    value: Formatters.dateTime(
                                      trip.etaAt,
                                      locale: locale,
                                    ),
                                    icon: Icons.schedule_outlined,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('shipments.route'),
                            child: RouteTimeline(
                              pickupLabel: context.tr('shipments.pickup'),
                              deliveryLabel: context.tr('shipments.delivery'),
                              pickupCity: trip.pickupCity,
                              pickupAddress: trip.pickupAddress,
                              pickupLat: trip.pickupLat,
                              pickupLng: trip.pickupLng,
                              deliveryCity: trip.deliveryCity,
                              deliveryAddress: trip.deliveryAddress,
                              deliveryLat: trip.deliveryLat,
                              deliveryLng: trip.deliveryLng,
                            ),
                          ),
                          if (hasQty) ...[
                            const SizedBox(height: 12),
                            MoveSectionCard(
                              title: context.tr('common.quantity'),
                              child: Column(
                                children: [
                                  MoveInfoRow(
                                    label: context.tr('trips.planned'),
                                    value: Formatters.number(
                                      trip.plannedQuantity,
                                      locale: locale,
                                    ),
                                    icon: Icons.inventory_2_outlined,
                                  ),
                                  MoveInfoRow(
                                    label: context.tr('jobs.delivered'),
                                    value: Formatters.number(
                                      trip.deliveredQuantity,
                                      locale: locale,
                                    ),
                                    icon: Icons.done_all_rounded,
                                  ),
                                  if (trip.otpRequired)
                                    MoveInfoRow(
                                      label: context.tr('trips.otp'),
                                      value: context.tr('trips.otpReceiverHolds'),
                                      icon: Icons.pin_outlined,
                                    ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('trips.assignedTo'),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                MoveInfoRow(
                                  label: context.tr('common.truck'),
                                  value: trip.truck?.plateNumber ?? '—',
                                  icon: Icons.local_shipping_outlined,
                                ),
                                MoveInfoRow(
                                  label: context.tr('common.driver'),
                                  value: trip.driver?.name ??
                                      context.tr('trips.noDriverYet'),
                                  icon: Icons.person_outline_rounded,
                                ),
                                if (trip.job != null) ...[
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        context.go('/jobs/${trip.job!.id}'),
                                    icon: const Icon(
                                      Icons.work_outline_rounded,
                                      size: 18,
                                    ),
                                    label: Text(context.tr('trips.openJob')),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: HomeV2Tokens.brand,
                                      side: const BorderSide(
                                        color: HomeV2Tokens.brand,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          if (trip.proofOfDelivery != null) ...[
                            const SizedBox(height: 12),
                            MoveSectionCard(
                              title: context.tr('trips.pod'),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  MoveInfoRow(
                                    label: context.tr('auth.name'),
                                    value: trip.proofOfDelivery!.receiverName ??
                                        '—',
                                    icon: Icons.person_outline_rounded,
                                  ),
                                  MoveInfoRow(
                                    label: context.tr('common.quantity'),
                                    value: Formatters.number(
                                      trip.proofOfDelivery!.receivedQuantity,
                                      locale: locale,
                                    ),
                                    icon: Icons.inventory_2_outlined,
                                  ),
                                  if (trip.proofOfDelivery!.invoicePath != null)
                                    _PodDocumentBlock(
                                      label: context.tr('trips.invoice'),
                                      path: ApiEndpoints.tripPodInvoice(id),
                                    ),
                                  if (trip.proofOfDelivery!.weightTicketPath !=
                                      null)
                                    _PodDocumentBlock(
                                      label: context.tr('trips.weightTicket'),
                                      path:
                                          ApiEndpoints.tripPodWeightTicket(id),
                                    ),
                                ],
                              ),
                            ),
                          ],
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (showBar)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: PrimaryActionBar(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canAssign)
                        PrimaryActionButton(
                          label: context.tr('common.assign'),
                          icon: Icons.assignment_ind_outlined,
                          amber: true,
                          onPressed: () =>
                              showAssignSheet(context, ref, trip: trip),
                        ),
                      if (canAssign && canAdvance) const SizedBox(height: 8),
                      if (canAdvance)
                        PrimaryActionButton(
                          label:
                              '${context.tr('trips.nextStatus')}: ${context.l10n.status(trip.nextStatus)}',
                          icon: Icons.fast_forward_rounded,
                          onPressed: () async {
                            try {
                              await ref
                                  .read(tripRepositoryProvider)
                                  .updateStatus(id, trip.nextStatus!);
                              ref.invalidate(tripDetailProvider(id));
                              ref.invalidate(tripsProvider);
                              if (context.mounted) {
                                showAppSnack(
                                  context,
                                  context.tr('trips.statusUpdated'),
                                );
                              }
                            } on ApiException catch (error) {
                              if (context.mounted) {
                                showAppSnack(context, error.message);
                              }
                            }
                          },
                        ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

final _podDocumentProvider =
    FutureProvider.autoDispose.family<Uint8List, String>((ref, path) async {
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
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: isDark ? AppColors.cream : AppColors.ink,
            ),
          ),
          const SizedBox(height: 8),
          image.when(
            data: (bytes) => DecoratedBox(
              decoration: BoxDecoration(
                color: isDark ? HomeV2Tokens.cardDark : AppColors.surface,
                border: Border.all(
                  color: isDark
                      ? const Color(0x33FFFFFF)
                      : AppColors.border,
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(12),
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
            error: (_, __) => Text(
              context.tr('common.error'),
              style: const TextStyle(color: AppColors.danger),
            ),
          ),
        ],
      ),
    );
  }
}
