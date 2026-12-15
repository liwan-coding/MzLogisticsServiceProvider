import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/quotation.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/utils/quantity_units.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/detail_gradient_header.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/move_section_card.dart';
import '../../../shared/widgets/design/primary_action_bar.dart';
import '../../../shared/widgets/design/route_timeline.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import '../../../shared/widgets/page_header.dart';

final shipmentDetailProvider =
    FutureProvider.autoDispose.family((ref, int id) async {
  return await ref.watch(shipmentRepositoryProvider).show(id);
});

class ShipmentDetailScreen extends ConsumerWidget {
  const ShipmentDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);

    return AsyncBody(
      value: ref.watch(shipmentDetailProvider(id)),
      onRetry: () => ref.invalidate(shipmentDetailProvider(id)),
      builder: (item) {
        final alreadyQuoted = item.quotedBy(session.user?.organizationId);
        final canQuote = session.canOperate &&
            session.permissions.can(AppPermissions.quotationsCreate) &&
            !alreadyQuoted;
        final cargoType = item.cargoType?.trim();
        final origin = (item.pickupCity?.trim().isNotEmpty ?? false)
            ? item.pickupCity!.trim()
            : '—';
        final destination = (item.deliveryCity?.trim().isNotEmpty ?? false)
            ? item.deliveryCity!.trim()
            : '—';
        final hasQty = item.quantity != null || item.weightTons != null;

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
                            context.tr('shipments.detailTitle'),
                        subtitle: cargoType,
                        status: item.status,
                        backLabel: context.tr('shipments.backToList'),
                        backPath: '/shipments',
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        canQuote ? bottomPad + 72 : bottomPad,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          if (session.isAccountRestricted) ...[
                            const PendingReviewBanner(),
                            const SizedBox(height: 12),
                          ],
                          if (alreadyQuoted) ...[
                            const _QuotedBanner(),
                            const SizedBox(height: 12),
                          ],
                          TicketCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TicketRouteRow(
                                  origin: origin,
                                  destination: destination,
                                  status: item.status == 'awarded'
                                      ? 'completed'
                                      : 'assigned',
                                ),
                                if (cargoType != null &&
                                    cargoType.isNotEmpty) ...[
                                  const TicketDashedDivider(),
                                  Text(
                                    cargoType,
                                    style: TextStyle(
                                      color: Theme.of(context).brightness ==
                                              Brightness.dark
                                          ? AppColors.cream
                                          : AppColors.ink,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('shipments.route'),
                            child: RouteTimeline(
                              pickupLabel: context.tr('shipments.pickup'),
                              deliveryLabel: context.tr('shipments.delivery'),
                              pickupCity: item.pickupCity,
                              pickupAddress: item.pickupAddress,
                              pickupLat: item.pickupLat,
                              pickupLng: item.pickupLng,
                              deliveryCity: item.deliveryCity,
                              deliveryAddress: item.deliveryAddress,
                              deliveryLat: item.deliveryLat,
                              deliveryLng: item.deliveryLng,
                            ),
                          ),
                          if (hasQty) ...[
                            const SizedBox(height: 12),
                            MoveSectionCard(
                              title: context.tr('shipments.cargo'),
                              child: Column(
                                children: [
                                  MoveInfoRow(
                                    label: context.tr('common.type'),
                                    value: item.cargoType ?? '—',
                                    icon: Icons.category_outlined,
                                  ),
                                  if ((item.truckTypeLabel ?? item.truckType)
                                          ?.isNotEmpty ??
                                      false)
                                    MoveInfoRow(
                                      label: context.tr('shipments.vehicleType'),
                                      value: item.truckTypeLabel ??
                                          item.truckType ??
                                          '—',
                                      icon: Icons.local_shipping_outlined,
                                    ),
                                  MoveInfoRow(
                                    label: context.tr('shipments.weight'),
                                    value:
                                        '${Formatters.number(item.weightTons, locale: locale)} ${context.tr('common.tons')}',
                                    icon: Icons.scale_outlined,
                                  ),
                                  if (!QuantityUnits.isTons(item.quantityUnit))
                                    MoveInfoRow(
                                      label: context.tr('common.quantity'),
                                      value:
                                          '${Formatters.number(item.quantity, locale: locale)} ${QuantityUnits.label(context, item.quantityUnit)}',
                                      icon: Icons.inventory_2_outlined,
                                    ),
                                  if (item.volumeCbm != null)
                                    MoveInfoRow(
                                      label: context.tr('shipments.volume'),
                                      value:
                                          '${Formatters.number(item.volumeCbm, locale: locale)} ${context.tr('common.cbm')}',
                                      icon: Icons.square_foot_outlined,
                                    ),
                                  if ((item.cargoDescription ?? '')
                                      .trim()
                                      .isNotEmpty)
                                    MoveInfoRow(
                                      label: context
                                          .tr('shipments.cargoDescription'),
                                      value: item.cargoDescription!.trim(),
                                      icon: Icons.notes_outlined,
                                    ),
                                ],
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('shipments.schedule'),
                            child: Column(
                              children: [
                                MoveInfoRow(
                                  label: context.tr('common.requiredDate'),
                                  value: Formatters.date(
                                    item.requiredDate,
                                    locale: locale,
                                  ),
                                  icon: Icons.event_outlined,
                                ),
                                if (item.publishedAt != null)
                                  MoveInfoRow(
                                    label: context.tr('shipments.publishedAt'),
                                    value: Formatters.dateTime(
                                      item.publishedAt,
                                      locale: locale,
                                    ),
                                    icon: Icons.publish_outlined,
                                  ),
                                if ((item.notes ?? '').trim().isNotEmpty)
                                  MoveInfoRow(
                                    label: context.tr('common.notes'),
                                    value: item.notes!.trim(),
                                    icon: Icons.sticky_note_2_outlined,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('shipments.quotesOnRequest'),
                            child: item.quotations.isEmpty
                                ? Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                    ),
                                    child: Text(
                                      context.tr('shipments.noQuotations'),
                                      style: TextStyle(
                                        color: Theme.of(context).brightness ==
                                                Brightness.dark
                                            ? AppColors.onSidebarMuted
                                            : AppColors.muted,
                                        height: 1.4,
                                      ),
                                    ),
                                  )
                                : Column(
                                    children: [
                                      for (var i = 0;
                                          i < item.quotations.length;
                                          i++) ...[
                                        if (i > 0) const Divider(height: 1),
                                        _QuotationTile(
                                          quote: item.quotations[i],
                                          locale: locale,
                                          ownQuote: item.quotations[i].provider
                                                  ?.id ==
                                              session.user?.organizationId,
                                        ),
                                      ],
                                    ],
                                  ),
                          ),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (canQuote)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: PrimaryActionBar(
                  child: PrimaryActionButton(
                    label: context.tr('shipments.quote'),
                    icon: Icons.request_quote_outlined,
                    amber: true,
                    onPressed: () => context.push('/shipments/$id/quote'),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _QuotedBanner extends StatelessWidget {
  const _QuotedBanner();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: HomeV2Tokens.success.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: HomeV2Tokens.success.withValues(alpha: 0.35),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            const Icon(
              Icons.check_circle_outline,
              color: HomeV2Tokens.success,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.tr('shipments.alreadyQuoted'),
                style: const TextStyle(
                  height: 1.45,
                  color: HomeV2Tokens.success,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuotationTile extends StatelessWidget {
  const _QuotationTile({
    required this.quote,
    required this.locale,
    required this.ownQuote,
  });

  final Quotation quote;
  final String locale;
  final bool ownQuote;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final plan = [
      if (quote.truckCount != null)
        '${quote.truckCount} ${context.tr('common.trucks')}',
      if (quote.tripCount != null)
        '${quote.tripCount} ${context.tr('common.trips')}',
      if (quote.truckType != null || quote.truckTypeLabel != null)
        context.l10n.truckType(quote.truckType, label: quote.truckTypeLabel),
    ].join(' · ');

    return InkWell(
      onTap: ownQuote ? () => context.go('/quotations/${quote.id}') : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quote.reference ?? context.tr('quotations.detailTitle'),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: isDark ? AppColors.cream : AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    Formatters.money(
                      quote.totalPrice,
                      currency: quote.currency,
                      locale: locale,
                    ),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                    textDirection: TextDirection.ltr,
                  ),
                  if (plan.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      plan,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.onSidebarMuted
                            : AppColors.muted,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                  if (ownQuote) ...[
                    const SizedBox(height: 6),
                    Text(
                      context.tr('shipments.openQuote'),
                      style: const TextStyle(
                        color: HomeV2Tokens.brand,
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            StatusPill(status: quote.status),
          ],
        ),
      ),
    );
  }
}
