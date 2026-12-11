import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_exception.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/quotation.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../core/theme/page_visuals.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/entity_card.dart';
import '../../../shared/widgets/filter_bar.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/responsive_data_view.dart';
import '../../../shared/widgets/status_badge.dart';
import '../../../shared/samples/sample_data.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/sample_preview_banner.dart';

final quotationStatusProvider = StateProvider<String?>((ref) => null);
final quotationSearchProvider = StateProvider<String>((ref) => '');
final quotationDateFromProvider = StateProvider<String?>((ref) => null);
final quotationDateToProvider = StateProvider<String?>((ref) => null);
final quotationPageProvider = StateProvider<int>((ref) => 1);

final quotationsProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(quotationPageProvider);
  final status = ref.watch(quotationStatusProvider);
  final search = ref.watch(quotationSearchProvider);
  final dateFrom = ref.watch(quotationDateFromProvider);
  final dateTo = ref.watch(quotationDateToProvider);
  final page = await ref.watch(quotationRepositoryProvider).list(
        page: pageNumber,
        status: status,
        search: search,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
  return resolveFilteredPage(
    live: page,
    samples: sampleQuotations(),
    page: pageNumber,
    matches: (item) =>
        matchesStatus(item.status, status) &&
        matchesAnyNeedle(
          [item.reference, item.shipment?.reference, item.truckTypeLabel],
          search,
        ) &&
        matchesDateRange(
          item.createdAt ?? item.transportStartDate ?? item.validUntil,
          from: dateFrom,
          to: dateTo,
        ),
  );
});

class QuotationsScreen extends ConsumerWidget {
  const QuotationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (!session.permissions.can(AppPermissions.quotationsView)) {
      return const NoPermissionState();
    }
    final locale = Localizations.localeOf(context).languageCode;
    return AppPage(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: context.tr('quotations.title'),
            subtitle: context.tr('quotations.subtitle'),
          ),
          if (ref.watch(quotationsProvider).maybeWhen(data: (page) => page.items.isNotEmpty && isSampleEntityId(page.items.first.id), orElse: () => false)) ...[
            const SizedBox(height: 12),
            const SamplePreviewBanner(),
          ],
          const SizedBox(height: 12),
          FilterBar(
            children: [
              FilterSearchField(
                hint: context.tr('common.searchReference'),
                onChanged: (value) {
                  ref.read(quotationSearchProvider.notifier).state = value;
                  ref.read(quotationPageProvider.notifier).state = 1;
                },
              ),
              FilterSelect(
                options: const [
                  'submitted',
                  'withdrawn',
                  'accepted',
                  'rejected',
                  'expired',
                ],
                value: ref.watch(quotationStatusProvider),
                onChanged: (value) {
                  ref.read(quotationStatusProvider.notifier).state = value;
                  ref.read(quotationPageProvider.notifier).state = 1;
                },
                labelOf: context.l10n.status,
              ),
              FilterDateRange(
                from: ref.watch(quotationDateFromProvider),
                to: ref.watch(quotationDateToProvider),
                onChanged: (from, to) {
                  ref.read(quotationDateFromProvider.notifier).state = from;
                  ref.read(quotationDateToProvider.notifier).state = to;
                  ref.read(quotationPageProvider.notifier).state = 1;
                },
              ),
            ],
          ),
          AsyncBody(
            value: ref.watch(quotationsProvider),
            onRetry: () => ref.invalidate(quotationsProvider),
            isEmpty: (data) => data.isEmpty,
            empty: EmptyState(message: context.tr('quotations.empty')),
            builder: (data) {
              return ResponsiveDataView<Quotation>(
                items: data.items,
                columns: [
                  DataColumnSpec(context.tr('common.reference')),
                  DataColumnSpec(context.tr('nav.shipments')),
                  DataColumnSpec(context.tr('quotations.totalPrice')),
                  DataColumnSpec(context.tr('quotations.truckType')),
                  DataColumnSpec(context.tr('quotations.truckCount')),
                  DataColumnSpec(context.tr('quotations.tripCount')),
                  DataColumnSpec(context.tr('quotations.validUntil')),
                  DataColumnSpec(context.tr('common.status')),
                  DataColumnSpec(context.tr('common.actions')),
                ],
                onRowTap: (item) => context.go('/quotations/${item.id}'),
                rowCells: (item) => [
                  Text(item.reference ?? ''),
                  Text(item.shipment?.reference ?? ''),
                  Text(
                    Formatters.money(
                      item.totalPrice,
                      currency: item.currency,
                      locale: locale,
                    ),
                  ),
                  Text(
                    context.l10n.truckType(
                      item.truckType,
                      label: item.truckTypeLabel,
                    ),
                  ),
                  Text('${item.truckCount ?? 0}'),
                  Text('${item.tripCount ?? 0}'),
                  Text(Formatters.date(item.validUntil, locale: locale)),
                  StatusBadge(status: item.status),
                  _WithdrawButton(quotation: item),
                ],
                cardBuilder: (item) => EntityCard(
                  title: item.reference ?? '',
                  icon: Icons.request_quote_outlined,
                  tone: IconTone.info,
                  trailing: StatusBadge(status: item.status),
                  facts: [
                    EntityFact(
                      icon: Icons.local_shipping_outlined,
                      label: context.tr('nav.shipments'),
                      value: item.shipment?.reference ?? '',
                    ),
                    EntityFact(
                      icon: Icons.payments_outlined,
                      label: context.tr('quotations.totalPrice'),
                      value: Formatters.money(
                        item.totalPrice,
                        currency: item.currency,
                        locale: locale,
                      ),
                    ),
                    EntityFact(
                      icon: Icons.category_outlined,
                      label: context.tr('quotations.truckType'),
                      value: context.l10n.truckType(item.truckType, label: item.truckTypeLabel),
                    ),
                    EntityFact(
                      icon: Icons.fire_truck_outlined,
                      label: context.tr('quotations.truckCount'),
                      value: '${item.truckCount ?? 0}',
                    ),
                    EntityFact(
                      icon: Icons.route_outlined,
                      label: context.tr('quotations.tripCount'),
                      value: '${item.tripCount ?? 0}',
                    ),
                    EntityFact(
                      icon: Icons.event_outlined,
                      label: context.tr('quotations.validUntil'),
                      value: Formatters.date(item.validUntil, locale: locale),
                    ),
                  ],
                  footer: session.permissions.can(AppPermissions.quotationsManage) && item.canWithdraw
                      ? _WithdrawButton(quotation: item)
                      : null,
                  onTap: () => context.go('/quotations/${item.id}'),
                ),
                pagination: TablePagination(
                  currentPage: data.currentPage,
                  lastPage: data.lastPage,
                  total: data.total,
                  onPage: (page) =>
                      ref.read(quotationPageProvider.notifier).state = page,
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _WithdrawButton extends ConsumerWidget {
  const _WithdrawButton({required this.quotation});

  final Quotation quotation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final can = ref
        .watch(sessionProvider)
        .permissions
        .can(AppPermissions.quotationsManage);
    if (!can || !quotation.canWithdraw) {
      return const SizedBox.shrink();
    }
    return TextButton.icon(
      onPressed: () async {
        final ok = await showConfirmDialog(
          context,
          message: context.tr('quotations.withdrawConfirm'),
        );
        if (!ok) {
          return;
        }
        try {
          await ref.read(quotationRepositoryProvider).withdraw(quotation.id);
          ref.invalidate(quotationsProvider);
        } on ApiException catch (error) {
          if (context.mounted) {
            showAppSnack(context, error.message);
          }
        }
      },
      icon: const Icon(Icons.undo, size: 18),
      label: Text(context.tr('common.withdraw')),
    );
  }
}
