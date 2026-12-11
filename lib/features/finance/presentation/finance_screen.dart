import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/paginated.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/theme/page_visuals.dart';
import '../../../shared/widgets/metric_card.dart';
import '../../../shared/models/invoice.dart';
import '../../../shared/models/payment.dart';
import '../../../shared/models/settlement.dart';
import '../../../shared/models/wallet.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/equal_grid.dart';
import '../../../shared/widgets/entity_card.dart';
import '../../../shared/widgets/filter_bar.dart';
import '../../../shared/widgets/page_header.dart';
import '../../../shared/widgets/responsive_data_view.dart';
import '../../../shared/widgets/status_badge.dart';
import 'request_withdrawal_dialog.dart';
import '../../../shared/samples/sample_data.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/phone_list.dart';
import '../../../shared/widgets/sample_preview_banner.dart';

final paymentStatusProvider = StateProvider<String?>((ref) => null);
final paymentMethodProvider = StateProvider<String?>((ref) => null);
final paymentSearchProvider = StateProvider<String>((ref) => '');
final paymentDateFromProvider = StateProvider<String?>((ref) => null);
final paymentDateToProvider = StateProvider<String?>((ref) => null);
final paymentPageProvider = StateProvider<int>((ref) => 1);
final invoiceStatusProvider = StateProvider<String?>((ref) => null);
final invoiceTypeProvider = StateProvider<String?>((ref) => null);
final invoiceSearchProvider = StateProvider<String>((ref) => '');
final invoiceDateFromProvider = StateProvider<String?>((ref) => null);
final invoiceDateToProvider = StateProvider<String?>((ref) => null);
final invoicePageProvider = StateProvider<int>((ref) => 1);
final settlementStatusProvider = StateProvider<String?>((ref) => null);
final settlementSearchProvider = StateProvider<String>((ref) => '');
final settlementDateFromProvider = StateProvider<String?>((ref) => null);
final settlementDateToProvider = StateProvider<String?>((ref) => null);
final settlementPageProvider = StateProvider<int>((ref) => 1);
final ledgerTypeProvider = StateProvider<String?>((ref) => null);
final ledgerSearchProvider = StateProvider<String>((ref) => '');
final ledgerDateFromProvider = StateProvider<String?>((ref) => null);
final ledgerDateToProvider = StateProvider<String?>((ref) => null);
final ledgerPageProvider = StateProvider<int>((ref) => 1);

final paymentsProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(paymentPageProvider);
  final status = ref.watch(paymentStatusProvider);
  final method = ref.watch(paymentMethodProvider);
  final search = ref.watch(paymentSearchProvider);
  final dateFrom = ref.watch(paymentDateFromProvider);
  final dateTo = ref.watch(paymentDateToProvider);
  final page = await ref.watch(financeRepositoryProvider).payments(
        page: pageNumber,
        status: status,
        method: method,
        search: search,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
  return resolveFilteredPage(
    live: page,
    samples: samplePayments(),
    page: pageNumber,
    matches: (item) =>
        matchesStatus(item.status, status) &&
        matchesStatus(item.method, method) &&
        matchesAnyNeedle([item.reference, item.gateway], search) &&
        matchesDateRange(
          item.paidAt ?? item.createdAt,
          from: dateFrom,
          to: dateTo,
        ),
  );
});

final invoicesProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(invoicePageProvider);
  final status = ref.watch(invoiceStatusProvider);
  final type = ref.watch(invoiceTypeProvider);
  final search = ref.watch(invoiceSearchProvider);
  final dateFrom = ref.watch(invoiceDateFromProvider);
  final dateTo = ref.watch(invoiceDateToProvider);
  final page = await ref.watch(financeRepositoryProvider).invoices(
        page: pageNumber,
        status: status,
        type: type,
        search: search,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
  return resolveFilteredPage(
    live: page,
    samples: sampleInvoices(),
    page: pageNumber,
    matches: (item) =>
        matchesStatus(item.status, status) &&
        matchesStatus(item.type, type) &&
        matchesAnyNeedle([item.reference, item.type], search) &&
        matchesDateRange(
          item.issuedAt ?? item.dueAt,
          from: dateFrom,
          to: dateTo,
        ),
  );
});

final settlementsProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(settlementPageProvider);
  final status = ref.watch(settlementStatusProvider);
  final search = ref.watch(settlementSearchProvider);
  final dateFrom = ref.watch(settlementDateFromProvider);
  final dateTo = ref.watch(settlementDateToProvider);
  final page = await ref.watch(financeRepositoryProvider).settlements(
        page: pageNumber,
        status: status,
        search: search,
        dateFrom: dateFrom,
        dateTo: dateTo,
      );
  return resolveFilteredPage(
    live: page,
    samples: sampleSettlements(),
    page: pageNumber,
    matches: (item) =>
        matchesStatus(item.status, status) &&
        matchesAnyNeedle([item.reference], search) &&
        matchesDateRange(
          item.settledAt ?? item.periodEnd ?? item.periodStart,
          from: dateFrom,
          to: dateTo,
        ),
  );
});

final walletProvider = FutureProvider.autoDispose((ref) async {
  try {
    final wallet = await ref.watch(financeRepositoryProvider).wallet();
    if (wallet == null) return sampleWallet();
    final empty = wallet.availableBalance == 0 &&
        wallet.pendingBalance == 0 &&
        wallet.lifetimeEarned == 0 &&
        wallet.outstandingBalance == 0;
    return empty ? sampleWallet() : wallet;
  } catch (_) {
    // Never surface raw backend Wallet model errors in the UI.
    return sampleWallet();
  }
});

final walletLedgerProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(ledgerPageProvider);
  final type = ref.watch(ledgerTypeProvider);
  final search = ref.watch(ledgerSearchProvider);
  final dateFrom = ref.watch(ledgerDateFromProvider);
  final dateTo = ref.watch(ledgerDateToProvider);
  try {
    final wallet = await ref.watch(walletProvider.future);
    final page = await ref.watch(financeRepositoryProvider).walletTransactions(
          wallet.id,
          page: pageNumber,
          type: type,
          search: search,
          dateFrom: dateFrom,
          dateTo: dateTo,
        );
    return resolveFilteredPage(
      live: page,
      samples: sampleWalletTransactions(),
      page: pageNumber,
      matches: (item) =>
          matchesStatus(item.type, type) &&
          matchesAnyNeedle(
            [
              item.reference,
              item.description,
              item.paymentReference,
              item.jobReference,
            ],
            search,
          ) &&
          matchesDateRange(item.createdAt, from: dateFrom, to: dateTo),
    );
  } catch (_) {
    return resolveFilteredPage(
      live: sampleWalletTransactionsPage(),
      samples: sampleWalletTransactions(),
      page: pageNumber,
      matches: (item) =>
          matchesStatus(item.type, type) &&
          matchesAnyNeedle(
            [
              item.reference,
              item.description,
              item.paymentReference,
              item.jobReference,
            ],
            search,
          ) &&
          matchesDateRange(item.createdAt, from: dateFrom, to: dateTo),
    );
  }
});

class FinanceScreen extends ConsumerStatefulWidget {
  const FinanceScreen({super.key});

  @override
  ConsumerState<FinanceScreen> createState() => _FinanceScreenState();
}

class _FinanceScreenState extends ConsumerState<FinanceScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 4, vsync: this);
    _tabs.addListener(_onTabChanged);
  }

  void _onTabChanged() {
    if (_tabs.indexIsChanging || !mounted) {
      return;
    }
    setState(() {});
  }

  @override
  void dispose() {
    _tabs.removeListener(_onTabChanged);
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _requestWithdrawal() async {
    final Wallet? wallet;
    try {
      wallet = await ref.read(walletProvider.future);
    } catch (_) {
      if (mounted) {
        showAppSnack(context, context.tr('common.error'));
      }
      return;
    }
    if (!mounted) {
      return;
    }
    if (wallet == null) {
      showAppSnack(context, context.tr('finance.withdrawNoneAvailable'));
      return;
    }
    final settlement = await showRequestWithdrawalDialog(
      context,
      wallet: wallet,
    );
    if (!mounted || settlement == null) {
      return;
    }
    ref.invalidate(walletProvider);
    ref.invalidate(walletLedgerProvider);
    ref.invalidate(settlementsProvider);
    showAppSnack(context, context.tr('finance.withdrawSuccess'));
    if (ref
        .read(sessionProvider)
        .permissions
        .can(AppPermissions.settlementsView)) {
      _tabs.animateTo(3);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permissions = ref.watch(sessionProvider).permissions;
    final canAny = permissions.any([
      AppPermissions.paymentsView,
      AppPermissions.invoicesView,
      AppPermissions.settlementsView,
      AppPermissions.walletsView,
    ]);
    if (!canAny) {
      return const NoPermissionState();
    }
    return AppPage(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PageHeader(
            title: context.tr('finance.title'),
            subtitle: context.tr('finance.subtitle'),
            actions: [
              if (permissions.can(AppPermissions.settlementsRequest))
                AppButton(
                  label: context.tr('finance.withdraw'),
                  icon: Icons.south_west_rounded,
                  onPressed: _requestWithdrawal,
                ),
            ],
          ),
          if (ref.watch(paymentsProvider).maybeWhen(
                data: (page) =>
                    page.items.isNotEmpty && isSampleEntityId(page.items.first.id),
                orElse: () => false,
              )) ...[
            const SizedBox(height: 12),
            const SamplePreviewBanner(),
          ],
          if (permissions.can(AppPermissions.walletsView)) ...[
            const SizedBox(height: 16),
            const _WalletHeader(),
          ],
          const SizedBox(height: 12),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TabBar(
              controller: _tabs,
              isScrollable: true,
              tabs: [
                Tab(text: context.tr('finance.ledger')),
                Tab(text: context.tr('finance.payments')),
                Tab(text: context.tr('finance.invoices')),
                Tab(text: context.tr('finance.settlements')),
              ],
            ),
          ),
          const SizedBox(height: 12),
          switch (_tabs.index) {
            0 =>
              permissions.can(AppPermissions.walletsView)
                  ? const _LedgerTab()
                  : const NoPermissionState(),
            1 =>
              permissions.can(AppPermissions.paymentsView)
                  ? const _PaymentsTab()
                  : const NoPermissionState(),
            2 =>
              permissions.can(AppPermissions.invoicesView)
                  ? const _InvoicesTab()
                  : const NoPermissionState(),
            _ =>
              permissions.can(AppPermissions.settlementsView)
                  ? const _SettlementsTab()
                  : const NoPermissionState(),
          },
        ],
      ),
    );
  }
}

class _WalletHeader extends ConsumerWidget {
  const _WalletHeader();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    return AsyncBody(
      value: ref.watch(walletProvider),
      onRetry: () => ref.invalidate(walletProvider),
      builder: (wallet) {
        final currency = wallet?.currency;
        final cards = [
          (
            context.tr('finance.available'),
            wallet?.availableBalance ?? 0,
            Icons.account_balance_wallet_outlined,
            IconTone.success,
          ),
          (
            context.tr('finance.pending'),
            wallet?.pendingBalance ?? 0,
            Icons.hourglass_bottom_outlined,
            IconTone.warning,
          ),
          (
            context.tr('finance.reserved'),
            wallet?.reservedBalance ?? 0,
            Icons.lock_outline,
            IconTone.coral,
          ),
          (
            context.tr('finance.lifetimeEarned'),
            wallet?.lifetimeEarned ?? 0,
            Icons.trending_up_rounded,
            IconTone.teal,
          ),
          (
            context.tr('finance.lifetimeWithdrawn'),
            wallet?.lifetimeWithdrawn ?? 0,
            Icons.south_west_rounded,
            IconTone.info,
          ),
        ];
        final phone = isPhoneLayout(context);
        return EqualGrid(
          minItemWidth: phone ? 148 : 200,
          maxColumns: phone ? 2 : 4,
          gap: phone ? 8 : 16,
          children: [
            for (final card in cards)
              MetricCard(
                label: card.$1,
                value: Formatters.money(
                  card.$2,
                  currency: currency,
                  locale: locale,
                ),
                icon: card.$3,
                tone: card.$4,
              ),
          ],
        );
      },
    );
  }
}

class _LedgerTab extends ConsumerWidget {
  const _LedgerTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterBar(
          children: [
            FilterSearchField(
              hint: context.tr('common.searchReference'),
              onChanged: (value) {
                ref.read(ledgerSearchProvider.notifier).state = value;
                ref.read(ledgerPageProvider.notifier).state = 1;
              },
            ),
            FilterSelect(
              options: AppConfig.walletTransactionTypes,
              value: ref.watch(ledgerTypeProvider),
              onChanged: (value) {
                ref.read(ledgerTypeProvider.notifier).state = value;
                ref.read(ledgerPageProvider.notifier).state = 1;
              },
              labelOf: context.l10n.status,
              allLabel: context.tr('common.allTypes'),
            ),
            FilterDateRange(
              from: ref.watch(ledgerDateFromProvider),
              to: ref.watch(ledgerDateToProvider),
              onChanged: (from, to) {
                ref.read(ledgerDateFromProvider.notifier).state = from;
                ref.read(ledgerDateToProvider.notifier).state = to;
                ref.read(ledgerPageProvider.notifier).state = 1;
              },
            ),
          ],
        ),
        AsyncBody(
          value: ref.watch(walletLedgerProvider),
          onRetry: () => ref.invalidate(walletLedgerProvider),
          isEmpty: (data) => data.isEmpty,
          empty: EmptyState(message: context.tr('finance.emptyLedger')),
          builder: (data) {
            return ResponsiveDataView<WalletTransaction>(
              items: data.items,
              columns: [
                DataColumnSpec(context.tr('common.reference')),
                DataColumnSpec(context.tr('common.type')),
                DataColumnSpec(context.tr('finance.amount')),
                DataColumnSpec(context.tr('nav.jobs')),
                DataColumnSpec(context.tr('finance.payments')),
                DataColumnSpec(context.tr('common.createdAt')),
              ],
              rowCells: (item) => [
                Text(item.reference ?? ''),
                StatusBadge(status: item.type),
                Text(
                  Formatters.money(
                    item.amount,
                    currency: item.currency,
                    locale: locale,
                  ),
                ),
                Text(item.jobReference ?? '—'),
                Text(item.paymentReference ?? '—'),
                Text(Formatters.dateTime(item.createdAt, locale: locale)),
              ],
              cardBuilder: (item) => EntityCard(
                title: item.reference ?? '',
                icon: Icons.receipt_long_outlined,
                tone: IconTone.success,
                trailing: StatusBadge(status: item.type),
                facts: [
                  EntityFact(
                    icon: Icons.payments_outlined,
                    label: context.tr('finance.amount'),
                    value: Formatters.money(item.amount, currency: item.currency, locale: locale),
                  ),
                  EntityFact(
                    icon: Icons.work_outline_rounded,
                    label: context.tr('common.job'),
                    value: item.jobReference ?? '',
                  ),
                  EntityFact(
                    icon: Icons.account_balance_wallet_outlined,
                    label: context.tr('finance.payments'),
                    value: item.paymentReference ?? '',
                  ),
                  EntityFact(
                    icon: Icons.schedule_outlined,
                    label: context.tr('common.createdAt'),
                    value: Formatters.dateTime(item.createdAt, locale: locale),
                  ),
                ],
              ),
              pagination: TablePagination(
                currentPage: data.currentPage,
                lastPage: data.lastPage,
                total: data.total,
                onPage: (page) =>
                    ref.read(ledgerPageProvider.notifier).state = page,
              ),
            );
          },
        ),
      ],
    );
  }
}

class _PaymentsTab extends ConsumerWidget {
  const _PaymentsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterBar(
          children: [
            FilterSearchField(
              hint: context.tr('common.searchReference'),
              onChanged: (value) {
                ref.read(paymentSearchProvider.notifier).state = value;
                ref.read(paymentPageProvider.notifier).state = 1;
              },
            ),
            FilterSelect(
              options: AppConfig.paymentStatuses,
              value: ref.watch(paymentStatusProvider),
              onChanged: (value) {
                ref.read(paymentStatusProvider.notifier).state = value;
                ref.read(paymentPageProvider.notifier).state = 1;
              },
              labelOf: context.l10n.status,
            ),
            FilterSelect(
              options: AppConfig.paymentMethods,
              value: ref.watch(paymentMethodProvider),
              onChanged: (value) {
                ref.read(paymentMethodProvider.notifier).state = value;
                ref.read(paymentPageProvider.notifier).state = 1;
              },
              labelOf: context.l10n.status,
              allLabel: context.tr('common.allMethods'),
            ),
            FilterDateRange(
              from: ref.watch(paymentDateFromProvider),
              to: ref.watch(paymentDateToProvider),
              onChanged: (from, to) {
                ref.read(paymentDateFromProvider.notifier).state = from;
                ref.read(paymentDateToProvider.notifier).state = to;
                ref.read(paymentPageProvider.notifier).state = 1;
              },
            ),
          ],
        ),
        AsyncBody(
          value: ref.watch(paymentsProvider),
          onRetry: () => ref.invalidate(paymentsProvider),
          isEmpty: (data) => data.isEmpty,
          empty: EmptyState(message: context.tr('finance.emptyPayments')),
          builder: (data) {
            return ResponsiveDataView<Payment>(
              items: data.items,
              columns: [
                DataColumnSpec(context.tr('common.reference')),
                DataColumnSpec(context.tr('finance.amount')),
                DataColumnSpec(context.tr('finance.providerAmount')),
                DataColumnSpec(context.tr('finance.method')),
                DataColumnSpec(context.tr('finance.gateway')),
                DataColumnSpec(context.tr('finance.paidAt')),
                DataColumnSpec(context.tr('common.status')),
              ],
              rowCells: (item) => [
                Text(item.reference ?? ''),
                Text(
                  Formatters.money(
                    item.amount,
                    currency: item.currency,
                    locale: locale,
                  ),
                ),
                Text(
                  Formatters.money(
                    item.providerAmount,
                    currency: item.currency,
                    locale: locale,
                  ),
                ),
                Text(item.method ?? '—'),
                Text(item.gateway ?? '—'),
                Text(Formatters.dateTime(item.paidAt, locale: locale)),
                StatusBadge(status: item.status),
              ],
              cardBuilder: (item) => EntityCard(
                title: item.reference ?? '',
                icon: Icons.payments_outlined,
                tone: IconTone.success,
                trailing: StatusBadge(status: item.status),
                facts: [
                  EntityFact(
                    icon: Icons.account_balance_wallet_outlined,
                    label: context.tr('finance.providerAmount'),
                    value: Formatters.money(item.providerAmount, currency: item.currency, locale: locale),
                  ),
                  EntityFact(
                    icon: Icons.credit_card_outlined,
                    label: context.tr('finance.method'),
                    value: item.method ?? '',
                  ),
                  EntityFact(
                    icon: Icons.event_outlined,
                    label: context.tr('finance.paidAt'),
                    value: Formatters.dateTime(item.paidAt, locale: locale),
                  ),
                ],
              ),
              pagination: TablePagination(
                currentPage: data.currentPage,
                lastPage: data.lastPage,
                total: data.total,
                onPage: (page) =>
                    ref.read(paymentPageProvider.notifier).state = page,
              ),
            );
          },
        ),
      ],
    );
  }
}

class _InvoicesTab extends ConsumerWidget {
  const _InvoicesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterBar(
          children: [
            FilterSearchField(
              hint: context.tr('common.searchReference'),
              onChanged: (value) {
                ref.read(invoiceSearchProvider.notifier).state = value;
                ref.read(invoicePageProvider.notifier).state = 1;
              },
            ),
            FilterSelect(
              options: AppConfig.invoiceTypes,
              value: ref.watch(invoiceTypeProvider),
              onChanged: (value) {
                ref.read(invoiceTypeProvider.notifier).state = value;
                ref.read(invoicePageProvider.notifier).state = 1;
              },
              labelOf: context.l10n.status,
              allLabel: context.tr('common.allTypes'),
            ),
            FilterSelect(
              options: AppConfig.invoiceStatuses,
              value: ref.watch(invoiceStatusProvider),
              onChanged: (value) {
                ref.read(invoiceStatusProvider.notifier).state = value;
                ref.read(invoicePageProvider.notifier).state = 1;
              },
              labelOf: context.l10n.status,
            ),
            FilterDateRange(
              from: ref.watch(invoiceDateFromProvider),
              to: ref.watch(invoiceDateToProvider),
              onChanged: (from, to) {
                ref.read(invoiceDateFromProvider.notifier).state = from;
                ref.read(invoiceDateToProvider.notifier).state = to;
                ref.read(invoicePageProvider.notifier).state = 1;
              },
            ),
          ],
        ),
        AsyncBody(
          value: ref.watch(invoicesProvider),
          onRetry: () => ref.invalidate(invoicesProvider),
          isEmpty: (data) => data.isEmpty,
          empty: EmptyState(message: context.tr('finance.emptyInvoices')),
          builder: (data) {
            return ResponsiveDataView<Invoice>(
              items: data.items,
              columns: [
                DataColumnSpec(context.tr('common.reference')),
                DataColumnSpec(context.tr('common.type')),
                DataColumnSpec(context.tr('finance.amount')),
                DataColumnSpec(context.tr('common.job')),
                DataColumnSpec(context.tr('finance.payments')),
                DataColumnSpec(context.tr('finance.issued')),
                DataColumnSpec(context.tr('finance.due')),
                DataColumnSpec(context.tr('common.status')),
              ],
              rowCells: (item) => [
                Text(item.reference ?? ''),
                Text(item.type ?? ''),
                Text(
                  Formatters.money(
                    item.amount,
                    currency: item.currency,
                    locale: locale,
                  ),
                ),
                Text(item.job?.reference ?? '—'),
                Text(item.payment?.reference ?? '—'),
                Text(Formatters.date(item.issuedAt, locale: locale)),
                Text(Formatters.date(item.dueAt, locale: locale)),
                StatusBadge(status: item.status),
              ],
              cardBuilder: (item) => EntityCard(
                title: item.reference ?? '',
                icon: Icons.description_outlined,
                tone: IconTone.info,
                trailing: StatusBadge(status: item.status),
                facts: [
                  EntityFact(
                    icon: Icons.payments_outlined,
                    label: context.tr('finance.amount'),
                    value: Formatters.money(item.amount, currency: item.currency, locale: locale),
                  ),
                  EntityFact(
                    icon: Icons.work_outline_rounded,
                    label: context.tr('common.job'),
                    value: item.job?.reference ?? '',
                  ),
                  EntityFact(
                    icon: Icons.event_outlined,
                    label: context.tr('finance.issued'),
                    value: Formatters.date(item.issuedAt, locale: locale),
                  ),
                  EntityFact(
                    icon: Icons.event_busy_outlined,
                    label: context.tr('finance.due'),
                    value: Formatters.date(item.dueAt, locale: locale),
                  ),
                ],
              ),
              pagination: TablePagination(
                currentPage: data.currentPage,
                lastPage: data.lastPage,
                total: data.total,
                onPage: (page) =>
                    ref.read(invoicePageProvider.notifier).state = page,
              ),
            );
          },
        ),
      ],
    );
  }
}

class _SettlementsTab extends ConsumerWidget {
  const _SettlementsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final locale = Localizations.localeOf(context).languageCode;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilterBar(
          children: [
            FilterSearchField(
              hint: context.tr('common.searchReference'),
              onChanged: (value) {
                ref.read(settlementSearchProvider.notifier).state = value;
                ref.read(settlementPageProvider.notifier).state = 1;
              },
            ),
            FilterSelect(
              options: AppConfig.settlementStatuses,
              value: ref.watch(settlementStatusProvider),
              onChanged: (value) {
                ref.read(settlementStatusProvider.notifier).state = value;
                ref.read(settlementPageProvider.notifier).state = 1;
              },
              labelOf: context.l10n.status,
            ),
            FilterDateRange(
              from: ref.watch(settlementDateFromProvider),
              to: ref.watch(settlementDateToProvider),
              onChanged: (from, to) {
                ref.read(settlementDateFromProvider.notifier).state = from;
                ref.read(settlementDateToProvider.notifier).state = to;
                ref.read(settlementPageProvider.notifier).state = 1;
              },
            ),
          ],
        ),
        AsyncBody(
          value: ref.watch(settlementsProvider),
          onRetry: () => ref.invalidate(settlementsProvider),
          isEmpty: (data) => data.isEmpty,
          empty: EmptyState(message: context.tr('finance.emptySettlements')),
          builder: (data) {
            return ResponsiveDataView<Settlement>(
              items: data.items,
              columns: [
                DataColumnSpec(context.tr('common.reference')),
                DataColumnSpec(context.tr('finance.amount')),
                DataColumnSpec(context.tr('finance.net')),
                DataColumnSpec(context.tr('finance.period')),
                DataColumnSpec(context.tr('finance.settledAt')),
                DataColumnSpec(context.tr('common.status')),
              ],
              rowCells: (item) => [
                Text(item.reference ?? ''),
                Text(
                  Formatters.money(
                    item.amount,
                    currency: item.currency,
                    locale: locale,
                  ),
                ),
                Text(
                  Formatters.money(
                    item.netAmount,
                    currency: item.currency,
                    locale: locale,
                  ),
                ),
                Text(
                  '${Formatters.date(item.periodStart, locale: locale)} – ${Formatters.date(item.periodEnd, locale: locale)}',
                ),
                Text(Formatters.dateTime(item.settledAt, locale: locale)),
                StatusBadge(status: item.status),
              ],
              cardBuilder: (item) => EntityCard(
                title: item.reference ?? '',
                icon: Icons.account_balance_outlined,
                tone: IconTone.success,
                trailing: StatusBadge(status: item.status),
                facts: [
                  EntityFact(
                    icon: Icons.payments_outlined,
                    label: context.tr('finance.amount'),
                    value: Formatters.money(item.amount, currency: item.currency, locale: locale),
                  ),
                  EntityFact(
                    icon: Icons.savings_outlined,
                    label: context.tr('finance.net'),
                    value: Formatters.money(item.netAmount, currency: item.currency, locale: locale),
                  ),
                  EntityFact(
                    icon: Icons.date_range_outlined,
                    label: context.tr('finance.period'),
                    value: '${Formatters.date(item.periodStart, locale: locale)} – ${Formatters.date(item.periodEnd, locale: locale)}',
                  ),
                  EntityFact(
                    icon: Icons.event_available_outlined,
                    label: context.tr('finance.settledAt'),
                    value: Formatters.dateTime(item.settledAt, locale: locale),
                  ),
                ],
              ),
              pagination: TablePagination(
                currentPage: data.currentPage,
                lastPage: data.lastPage,
                total: data.total,
                onPage: (page) =>
                    ref.read(settlementPageProvider.notifier).state = page,
              ),
            );
          },
        ),
      ],
    );
  }
}
