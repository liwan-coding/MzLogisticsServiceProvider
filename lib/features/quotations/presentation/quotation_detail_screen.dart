import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/directional_text.dart';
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
import '../../../shared/widgets/design/ticket_card.dart';
import 'quotations_screen.dart';
import 'widgets/quotation_billing_preview.dart';

final quotationDetailProvider =
    FutureProvider.autoDispose.family((ref, int id) async {
  return await ref.watch(quotationRepositoryProvider).show(id);
});

class QuotationDetailScreen extends ConsumerWidget {
  const QuotationDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    final canManage = ref
        .watch(sessionProvider)
        .permissions
        .can(AppPermissions.quotationsManage);
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);

    return AsyncBody(
      value: ref.watch(quotationDetailProvider(id)),
      onRetry: () => ref.invalidate(quotationDetailProvider(id)),
      builder: (item) {
        final shipment = item.shipment;
        final origin = (shipment?.pickupCity?.trim().isNotEmpty ?? false)
            ? shipment!.pickupCity!.trim()
            : '—';
        final destination =
            (shipment?.deliveryCity?.trim().isNotEmpty ?? false)
                ? shipment!.deliveryCity!.trim()
                : '—';
        final routeLabel = routeLabelOf(
          context,
          shipment?.pickupCity,
          shipment?.deliveryCity,
        );
        final showWithdraw = canManage && item.canWithdraw;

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
                        title: item.reference ??
                            context.tr('quotations.detailTitle'),
                        subtitle: Formatters.money(
                          item.totalPrice,
                          currency: item.currency,
                          locale: locale,
                        ),
                        status: item.status,
                        backLabel: context.tr('quotations.backToList'),
                        backPath: '/quotations',
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        showWithdraw ? bottomPad + 72 : bottomPad,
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
                                  status: item.status == 'accepted'
                                      ? 'completed'
                                      : 'assigned',
                                ),
                                const TicketDashedDivider(),
                                MoveInfoRow(
                                  label: context.tr('quotations.totalPrice'),
                                  value: Formatters.money(
                                    item.totalPrice,
                                    currency: item.currency,
                                    locale: locale,
                                  ),
                                  icon: Icons.payments_outlined,
                                ),
                                if (shipment != null)
                                  MoveInfoRow(
                                    label: context.tr('nav.shipments'),
                                    value: shipment.reference ?? '—',
                                    icon: Icons.local_shipping_outlined,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('quotations.offerSection'),
                            child: Column(
                              children: [
                                if (item.pricePerTon != null)
                                  MoveInfoRow(
                                    label: context.tr('quotations.pricePerTon'),
                                    value: Formatters.money(
                                      item.pricePerTon,
                                      currency: item.currency,
                                      locale: locale,
                                    ),
                                    icon: Icons.scale_outlined,
                                  )
                                else if (item.pricePerTrip != null)
                                  MoveInfoRow(
                                    label:
                                        context.tr('quotations.pricePerTrip'),
                                    value: Formatters.money(
                                      item.pricePerTrip,
                                      currency: item.currency,
                                      locale: locale,
                                    ),
                                    icon: Icons.route_outlined,
                                  ),
                                if (_showsTransportPrice(
                                  item.transportPrice,
                                  item.totalPrice,
                                ))
                                  MoveInfoRow(
                                    label:
                                        context.tr('quotations.transportPrice'),
                                    value: Formatters.money(
                                      item.transportPrice,
                                      currency: item.currency,
                                      locale: locale,
                                    ),
                                    icon: Icons.local_shipping_outlined,
                                  ),
                                MoveInfoRow(
                                  label: context.tr('quotations.totalPrice'),
                                  value: Formatters.money(
                                    item.totalPrice,
                                    currency: item.currency,
                                    locale: locale,
                                  ),
                                  icon: Icons.payments_outlined,
                                ),
                                MoveInfoRow(
                                  label:
                                      context.tr('quotations.additionalCosts'),
                                  value: Formatters.money(
                                    item.additionalCosts,
                                    currency: item.currency,
                                    locale: locale,
                                  ),
                                  icon: Icons.receipt_long_outlined,
                                ),
                                if (shipment != null) ...[
                                  const SizedBox(height: 8),
                                  QuotationBillingPreview(
                                    shipment: shipment,
                                    totalPrice: item.totalPrice ?? 0,
                                    tripCount: item.plannedTripRecords,
                                    currency: item.currency,
                                    pricingBasis: item.pricingBasis ??
                                        (item.pricePerTon != null
                                            ? 'ton'
                                            : item.pricePerTrip != null
                                                ? 'trip'
                                                : null),
                                    unitPrice:
                                        item.pricePerTon ?? item.pricePerTrip,
                                    weightTons: shipment.weightTons,
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('quotations.executionSection'),
                            child: Column(
                              children: [
                                MoveInfoRow(
                                  label: context.tr('quotations.truckCount'),
                                  value: '${item.truckCount ?? 0}',
                                  icon: Icons.fire_truck_outlined,
                                ),
                                MoveInfoRow(
                                  label: context.tr('quotations.truckType'),
                                  value: context.l10n.truckType(
                                    item.truckType,
                                    label: item.truckTypeLabel,
                                  ),
                                  icon: Icons.category_outlined,
                                ),
                                MoveInfoRow(
                                  label:
                                      context.tr('quotations.truckCapacity'),
                                  value: Formatters.number(
                                    item.truckCapacityTons,
                                    locale: locale,
                                  ),
                                  icon: Icons.scale_outlined,
                                ),
                                MoveInfoRow(
                                  label: context.tr('quotations.tripCount'),
                                  value: '${item.tripCount ?? 0}',
                                  icon: Icons.route_outlined,
                                ),
                                MoveInfoRow(
                                  label:
                                      context.tr('quotations.quantityPerTrip'),
                                  value: Formatters.number(
                                    item.quantityPerTrip,
                                    locale: locale,
                                  ),
                                  icon: Icons.inventory_2_outlined,
                                ),
                                MoveInfoRow(
                                  label:
                                      context.tr('quotations.durationDays'),
                                  value: '${item.durationDays ?? 0}',
                                  icon: Icons.schedule_outlined,
                                ),
                                MoveInfoRow(
                                  label: context
                                      .tr('quotations.transportStartDate'),
                                  value: Formatters.date(
                                    item.transportStartDate,
                                    locale: locale,
                                  ),
                                  icon: Icons.event_outlined,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('quotations.validitySection'),
                            child: MoveInfoRow(
                              label: context.tr('quotations.validUntil'),
                              value: Formatters.date(
                                item.validUntil,
                                locale: locale,
                              ),
                              icon: Icons.event_available_outlined,
                            ),
                          ),
                          if (item.conditions != null &&
                              item.conditions!.trim().isNotEmpty) ...[
                            const SizedBox(height: 12),
                            MoveSectionCard(
                              title: context.tr('quotations.conditions'),
                              child: Text(
                                item.conditions!,
                                style: TextStyle(
                                  color: Theme.of(context).brightness ==
                                          Brightness.dark
                                      ? AppColors.cream
                                      : AppColors.ink,
                                  height: 1.5,
                                ),
                              ),
                            ),
                          ],
                          if (shipment != null) ...[
                            const SizedBox(height: 12),
                            MoveSectionCard(
                              title: context.tr('quotations.shipmentSection'),
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.stretch,
                                children: [
                                  MoveInfoRow(
                                    label: context.tr('common.reference'),
                                    value: shipment.reference ?? '—',
                                    icon: Icons.tag_outlined,
                                  ),
                                  MoveInfoRow(
                                    label: context.tr('shipments.cargo'),
                                    value: shipment.cargoType ?? '—',
                                    icon: Icons.inventory_2_outlined,
                                  ),
                                  MoveInfoRow(
                                    label: context.tr('common.requiredDate'),
                                    value: Formatters.date(
                                      shipment.requiredDate,
                                      locale: locale,
                                    ),
                                    icon: Icons.event_outlined,
                                  ),
                                  if (routeLabel != null)
                                    MoveInfoRow(
                                      label: context.tr('shipments.route'),
                                      value: routeLabel,
                                      icon: Icons.route_outlined,
                                    ),
                                  const SizedBox(height: 8),
                                  OutlinedButton.icon(
                                    onPressed: () =>
                                        context.go('/shipments/${shipment.id}'),
                                    icon: const Icon(
                                      Icons.open_in_new,
                                      size: 18,
                                    ),
                                    label: Text(
                                      shipment.reference ??
                                          context.tr('nav.shipments'),
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      foregroundColor: HomeV2Tokens.brand,
                                      side: const BorderSide(
                                        color: HomeV2Tokens.brand,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius:
                                            BorderRadius.circular(12),
                                      ),
                                    ),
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
            if (showWithdraw)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: PrimaryActionBar(
                  child: PrimaryActionButton(
                    label: context.tr('common.withdraw'),
                    icon: Icons.undo_rounded,
                    onPressed: () async {
                      final ok = await showConfirmDialog(
                        context,
                        message: context.tr('quotations.withdrawConfirm'),
                      );
                      if (!ok) return;
                      try {
                        await ref
                            .read(quotationRepositoryProvider)
                            .withdraw(id);
                        ref.invalidate(quotationDetailProvider(id));
                        ref.invalidate(quotationsProvider);
                      } on ApiException catch (error) {
                        if (context.mounted) {
                          showAppSnack(context, error.message);
                        }
                      }
                    },
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

bool _showsTransportPrice(double? transport, double? total) {
  if (transport == null || total == null) {
    return false;
  }
  return (transport - total).abs() > 0.0005;
}
