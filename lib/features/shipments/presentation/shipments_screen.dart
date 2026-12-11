import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/utils/directional_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/shipment.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/page_visuals.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/entity_card.dart';
import '../../../shared/widgets/filter_bar.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/phone_list.dart';
import '../../../shared/widgets/responsive_data_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/samples/sample_data.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/sample_preview_banner.dart';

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
    samples: sampleShipments(),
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

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.shipmentsView)) {
      return const NoPermissionState();
    }
    final locale = Localizations.localeOf(context).languageCode;
    final orgId = session.user?.organizationId;

    return AppPage(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: context.tr('shipments.title'),
            subtitle: context.tr('shipments.subtitle'),
          ),
          if (ref.watch(shipmentsProvider).maybeWhen(data: (page) => page.items.isNotEmpty && isSampleEntityId(page.items.first.id), orElse: () => false)) ...[
            const SizedBox(height: 12),
            const SamplePreviewBanner(),
          ],
          const SizedBox(height: 12),
          FilterBar(
            children: [
              FilterSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (value) {
                  ref.read(shipmentSearchProvider.notifier).state = value;
                  ref.read(shipmentPageProvider.notifier).state = 1;
                },
              ),
              FilterSearchField(
                hint: context.tr('common.cityPlaceholder'),
                onChanged: (value) {
                  ref.read(shipmentCityProvider.notifier).state = value;
                  ref.read(shipmentPageProvider.notifier).state = 1;
                },
              ),
              FilterSelect(
                options: const [
                  'published',
                  'quoted',
                  'awarded',
                  'cancelled',
                  'expired',
                ],
                value: ref.watch(shipmentStatusProvider),
                onChanged: (value) {
                  ref.read(shipmentStatusProvider.notifier).state = value;
                  ref.read(shipmentPageProvider.notifier).state = 1;
                },
                labelOf: context.l10n.status,
              ),
              FilterDateRange(
                from: ref.watch(shipmentDateFromProvider),
                to: ref.watch(shipmentDateToProvider),
                onChanged: (from, to) {
                  ref.read(shipmentDateFromProvider.notifier).state = from;
                  ref.read(shipmentDateToProvider.notifier).state = to;
                  ref.read(shipmentPageProvider.notifier).state = 1;
                },
              ),
            ],
          ),
          AsyncBody(
            value: ref.watch(shipmentsProvider),
            onRetry: () => ref.invalidate(shipmentsProvider),
            isEmpty: (data) => data.isEmpty,
            empty: EmptyState(
              message: context.tr('shipments.empty'),
              icon: Icons.local_shipping_outlined,
            ),
            builder: (data) {
              return ResponsiveDataView<Shipment>(
                items: data.items,
                columns: [
                  DataColumnSpec(context.tr('common.reference')),
                  DataColumnSpec(context.tr('shipments.cargo')),
                  DataColumnSpec(context.tr('shipments.pickup')),
                  DataColumnSpec(context.tr('shipments.delivery')),
                  DataColumnSpec(context.tr('common.quantity')),
                  DataColumnSpec(context.tr('shipments.weight')),
                  DataColumnSpec(context.tr('common.requiredDate')),
                  DataColumnSpec(context.tr('common.status')),
                  DataColumnSpec(context.tr('common.actions')),
                ],
                onRowTap: (item) => context.go('/shipments/${item.id}'),
                rowCells: (item) => [
                  Text(item.reference ?? ''),
                  Text(item.cargoType ?? ''),
                  Text(item.pickupCity ?? ''),
                  Text(item.deliveryCity ?? ''),
                  Text(
                    '${Formatters.number(item.quantity, locale: locale)} ${item.quantityUnit ?? ''}',
                  ),
                  Text(
                    '${Formatters.number(item.weightTons, locale: locale)} ${context.tr('common.tons')}',
                  ),
                  Text(Formatters.date(item.requiredDate, locale: locale)),
                  StatusBadge(status: item.status),
                  _quoteAction(context, session, item, orgId) ?? const SizedBox.shrink(),
                ],
                cardBuilder: (item) => EntityCard(
                  title: item.reference ?? '',
                  icon: Icons.local_shipping_outlined,
                  tone: IconTone.teal,
                  trailing: StatusBadge(status: item.status),
                  facts: [
                    EntityFact(
                      icon: Icons.inventory_2_outlined,
                      label: context.tr('shipments.cargo'),
                      value: item.cargoType ?? '',
                    ),
                    EntityFact(
                      icon: Icons.alt_route,
                      label: context.tr('shipments.route'),
                      value: routeLabelOf(context, item.pickupCity, item.deliveryCity) ?? '',
                    ),
                    EntityFact(
                      icon: Icons.numbers_outlined,
                      label: context.tr('common.quantity'),
                      value: '${Formatters.number(item.quantity, locale: locale)} ${item.quantityUnit ?? ''}'.trim(),
                    ),
                    EntityFact(
                      icon: Icons.scale_outlined,
                      label: context.tr('shipments.weight'),
                      value: '${Formatters.number(item.weightTons, locale: locale)} ${context.tr('common.tons')}',
                    ),
                    EntityFact(
                      icon: Icons.event_outlined,
                      label: context.tr('common.requiredDate'),
                      value: Formatters.date(item.requiredDate, locale: locale),
                    ),
                  ],
                  footer: _quoteAction(context, session, item, orgId),
                  onTap: () => context.go('/shipments/${item.id}'),
                ),
                pagination: TablePagination(
                  currentPage: data.currentPage,
                  lastPage: data.lastPage,
                  total: data.total,
                  onPage: (page) =>
                      ref.read(shipmentPageProvider.notifier).state = page,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget? _quoteAction(
    BuildContext context,
    SessionState session,
    Shipment item,
    int? orgId,
  ) {
    if (!session.permissions.can(AppPermissions.quotationsCreate)) {
      return null;
    }
    if (item.quotedBy(orgId)) {
      return Text(
        context.tr('shipments.alreadyQuoted'),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: isPhoneLayout(context) ? 12 : 13,
          color: AppColors.success,
          fontWeight: FontWeight.w600,
        ),
      );
    }
    if (isPhoneLayout(context)) {
      return TextButton(
        onPressed: () => context.go('/shipments/${item.id}/quote'),
        child: Text(context.tr('shipments.quote')),
      );
    }
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: TextButton.icon(
        onPressed: () => context.go('/shipments/${item.id}/quote'),
        icon: const Icon(Icons.request_quote_outlined, size: 18),
        label: Text(context.tr('shipments.quote')),
      ),
    );
  }
}
