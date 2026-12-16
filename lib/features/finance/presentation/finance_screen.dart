import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/paginated.dart';
import '../../../core/config/app_config.dart';
import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/wallet.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/filter_chip_bar.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import 'request_withdrawal_dialog.dart';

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
final financeTabProvider = StateProvider<int>((ref) => 0);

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
  return await ref.watch(financeRepositoryProvider).wallet();
});

final walletLedgerProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(ledgerPageProvider);
  final type = ref.watch(ledgerTypeProvider);
  final search = ref.watch(ledgerSearchProvider);
  final dateFrom = ref.watch(ledgerDateFromProvider);
  final dateTo = ref.watch(ledgerDateToProvider);
  try {
    final wallet = await ref.watch(walletProvider.future);
    if (wallet == null) {
      return const Paginated<WalletTransaction>(
        items: [],
        currentPage: 1,
        lastPage: 1,
        perPage: 15,
        total: 0,
      );
    }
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
    return const Paginated<WalletTransaction>(
      items: [],
      currentPage: 1,
      lastPage: 1,
      perPage: 15,
      total: 0,
    );
  }
});

class FinanceScreen extends ConsumerWidget {
  const FinanceScreen({super.key});

  void _setSearch(WidgetRef ref, int tab, String value) {
    switch (tab) {
      case 0:
        ref.read(ledgerSearchProvider.notifier).state = value;
        ref.read(ledgerPageProvider.notifier).state = 1;
      case 1:
        ref.read(paymentSearchProvider.notifier).state = value;
        ref.read(paymentPageProvider.notifier).state = 1;
      case 2:
        ref.read(invoiceSearchProvider.notifier).state = value;
        ref.read(invoicePageProvider.notifier).state = 1;
      default:
        ref.read(settlementSearchProvider.notifier).state = value;
        ref.read(settlementPageProvider.notifier).state = 1;
    }
  }

  Future<void> _requestWithdrawal(BuildContext context, WidgetRef ref) async {
    final Wallet? wallet;
    try {
      wallet = await ref.read(walletProvider.future);
    } catch (_) {
      if (context.mounted) {
        showAppSnack(context, context.tr('common.error'));
      }
      return;
    }
    if (!context.mounted) return;
    if (wallet == null) {
      showAppSnack(context, context.tr('finance.withdrawNoneAvailable'));
      return;
    }
    final settlement = await showRequestWithdrawalDialog(
      context,
      ref,
      wallet: wallet,
    );
    if (!context.mounted || settlement == null) return;
    ref.invalidate(walletProvider);
    ref.invalidate(walletLedgerProvider);
    ref.invalidate(settlementsProvider);
    showAppSnack(context, context.tr('finance.withdrawSuccess'));
    if (ref
        .read(sessionProvider)
        .permissions
        .can(AppPermissions.settlementsView)) {
      ref.read(financeTabProvider.notifier).state = 3;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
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

    final tab = ref.watch(financeTabProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);
    final canWithdraw =
        permissions.can(AppPermissions.settlementsRequest);

    final tabLabels = [
      context.tr('finance.ledger'),
      context.tr('finance.payments'),
      context.tr('finance.invoices'),
      context.tr('finance.settlements'),
    ];
    final tabAllowed = [
      permissions.can(AppPermissions.walletsView),
      permissions.can(AppPermissions.paymentsView),
      permissions.can(AppPermissions.invoicesView),
      permissions.can(AppPermissions.settlementsView),
    ];

    final asyncPage = switch (tab) {
      0 => ref.watch(walletLedgerProvider),
      1 => ref.watch(paymentsProvider),
      2 => ref.watch(invoicesProvider),
      _ => ref.watch(settlementsProvider),
    };

    final total = asyncPage.asData?.value.total;
    final countLabel = total == null
        ? context.tr('finance.titleShort')
        : context.tr(
            total == 1
                ? 'finance.resultCountOne'
                : 'finance.resultCountOther',
            {'count': '$total'},
          );

    return RefreshIndicator(
      color: HomeV2Tokens.brand,
      onRefresh: () async {
        ref.invalidate(walletProvider);
        ref.invalidate(walletLedgerProvider);
        ref.invalidate(paymentsProvider);
        ref.invalidate(invoicesProvider);
        ref.invalidate(settlementsProvider);
        await Future.wait([
          if (tabAllowed[0]) ref.read(walletLedgerProvider.future),
          if (tabAllowed[1]) ref.read(paymentsProvider.future),
          if (tabAllowed[2]) ref.read(invoicesProvider.future),
          if (tabAllowed[3]) ref.read(settlementsProvider.future),
        ]);
      },
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: HomeLayout.contentMax),
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              GradientHeaderSliver(
                title: context.tr('finance.titleShort'),
                countLabel: countLabel,
                description: context.tr('finance.listDescription'),
                chrome: const GradientHeaderChrome(),
                search: GradientSearchField(
                  hint: context.tr('common.searchReference'),
                  onChanged: (value) => _setSearch(ref, tab, value),
                ),
              ),
              if (permissions.can(AppPermissions.walletsView))
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, 0),
                    child: _WalletMetrics(locale: locale),
                  ),
                ),
              if (canWithdraw)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(sidePad, 12, sidePad, 0),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: FilledButton.icon(
                        onPressed: () => _requestWithdrawal(context, ref),
                        icon: const Icon(Icons.south_west_rounded, size: 18),
                        label: Text(
                          context.tr('finance.withdraw'),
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
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 16),
                  child: FilterChipBar(
                    chips: [
                      for (var i = 0; i < tabLabels.length; i++)
                        if (tabAllowed[i])
                          FilterChipSpec(
                            id: 'tab_$i',
                            label: tabLabels[i],
                            selected: tab == i,
                            onTap: () =>
                                ref.read(financeTabProvider.notifier).state = i,
                          ),
                    ],
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: _StatusFilterBar(tab: tab),
                ),
              ),
              if (!tabAllowed[tab])
                SliverFillRemaining(
                  hasScrollBody: false,
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(sidePad, 24, sidePad, bottomPad),
                    child: const NoPermissionState(),
                  ),
                )
              else
                ..._tabBody(
                  context: context,
                  ref: ref,
                  tab: tab,
                  locale: locale,
                  sidePad: sidePad,
                  bottomPad: bottomPad,
                ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _tabBody({
    required BuildContext context,
    required WidgetRef ref,
    required int tab,
    required String locale,
    required double sidePad,
    required double bottomPad,
  }) {
    switch (tab) {
      case 0:
        return _ledgerSlivers(context, ref, locale, sidePad, bottomPad);
      case 1:
        return _paymentsSlivers(context, ref, locale, sidePad, bottomPad);
      case 2:
        return _invoicesSlivers(context, ref, locale, sidePad, bottomPad);
      default:
        return _settlementsSlivers(context, ref, locale, sidePad, bottomPad);
    }
  }

  List<Widget> _ledgerSlivers(
    BuildContext context,
    WidgetRef ref,
    String locale,
    double sidePad,
    double bottomPad,
  ) {
    final async = ref.watch(walletLedgerProvider);
    return async.when(
      skipLoadingOnReload: true,
      loading: () => [
        const SliverFillRemaining(child: LoadingState()),
      ],
      error: (_, __) => [
        SliverFillRemaining(
          child: ErrorState(
            message: context.tr('common.error'),
            onRetry: () => ref.invalidate(walletLedgerProvider),
          ),
        ),
      ],
      data: (page) {
        if (page.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(sidePad, 24, sidePad, bottomPad),
                child: EmptyState(
                  message: context.tr('finance.emptyLedger'),
                  icon: Icons.account_balance_wallet_outlined,
                ),
              ),
            ),
          ];
        }
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, bottomPad),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = page.items[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index < page.items.length - 1 ? 12 : 0,
                    ),
                    child: HomeSectionStagger(
                      index: index,
                      child: TicketCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.reference ?? '—',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 15,
                                    ),
                                  ),
                                ),
                                StatusPill(status: item.type),
                              ],
                            ),
                            const TicketDashedDivider(),
                            Text(
                              Formatters.money(
                                item.amount,
                                currency: item.currency,
                                locale: locale,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if ((item.jobReference ?? '').isNotEmpty)
                                  item.jobReference!,
                                Formatters.dateTime(
                                  item.createdAt,
                                  locale: locale,
                                ),
                              ].join(' · '),
                              style: TextStyle(
                                color: AppColors.inkGray,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: page.items.length,
              ),
            ),
          ),
          if (page.lastPage > 1)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(sidePad, 0, sidePad, bottomPad),
                child: _Pager(
                  current: page.currentPage,
                  last: page.lastPage,
                  onPage: (p) =>
                      ref.read(ledgerPageProvider.notifier).state = p,
                ),
              ),
            ),
        ];
      },
    );
  }

  List<Widget> _paymentsSlivers(
    BuildContext context,
    WidgetRef ref,
    String locale,
    double sidePad,
    double bottomPad,
  ) {
    final async = ref.watch(paymentsProvider);
    return async.when(
      skipLoadingOnReload: true,
      loading: () => [
        const SliverFillRemaining(child: LoadingState()),
      ],
      error: (_, __) => [
        SliverFillRemaining(
          child: ErrorState(
            message: context.tr('common.error'),
            onRetry: () => ref.invalidate(paymentsProvider),
          ),
        ),
      ],
      data: (page) {
        if (page.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(sidePad, 24, sidePad, bottomPad),
                child: EmptyState(
                  message: context.tr('finance.emptyPayments'),
                  icon: Icons.payments_outlined,
                ),
              ),
            ),
          ];
        }
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, bottomPad),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = page.items[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index < page.items.length - 1 ? 12 : 0,
                    ),
                    child: HomeSectionStagger(
                      index: index,
                      child: TicketCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.reference ?? '—',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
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
                              Formatters.money(
                                item.amount,
                                currency: item.currency,
                                locale: locale,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if ((item.method ?? '').isNotEmpty)
                                  item.method!,
                                Formatters.dateTime(
                                  item.paidAt,
                                  locale: locale,
                                ),
                              ].join(' · '),
                              style: const TextStyle(
                                color: AppColors.inkGray,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: page.items.length,
              ),
            ),
          ),
          if (page.lastPage > 1)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(sidePad, 0, sidePad, bottomPad),
                child: _Pager(
                  current: page.currentPage,
                  last: page.lastPage,
                  onPage: (p) =>
                      ref.read(paymentPageProvider.notifier).state = p,
                ),
              ),
            ),
        ];
      },
    );
  }

  List<Widget> _invoicesSlivers(
    BuildContext context,
    WidgetRef ref,
    String locale,
    double sidePad,
    double bottomPad,
  ) {
    final async = ref.watch(invoicesProvider);
    return async.when(
      skipLoadingOnReload: true,
      loading: () => [
        const SliverFillRemaining(child: LoadingState()),
      ],
      error: (_, __) => [
        SliverFillRemaining(
          child: ErrorState(
            message: context.tr('common.error'),
            onRetry: () => ref.invalidate(invoicesProvider),
          ),
        ),
      ],
      data: (page) {
        if (page.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(sidePad, 24, sidePad, bottomPad),
                child: EmptyState(
                  message: context.tr('finance.emptyInvoices'),
                  icon: Icons.description_outlined,
                ),
              ),
            ),
          ];
        }
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, bottomPad),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = page.items[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index < page.items.length - 1 ? 12 : 0,
                    ),
                    child: HomeSectionStagger(
                      index: index,
                      child: TicketCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.reference ?? '—',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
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
                              Formatters.money(
                                item.amount,
                                currency: item.currency,
                                locale: locale,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if ((item.type ?? '').isNotEmpty) item.type!,
                                if ((item.job?.reference ?? '').isNotEmpty)
                                  item.job!.reference!,
                                Formatters.date(item.issuedAt, locale: locale),
                              ].join(' · '),
                              style: const TextStyle(
                                color: AppColors.inkGray,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: page.items.length,
              ),
            ),
          ),
          if (page.lastPage > 1)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(sidePad, 0, sidePad, bottomPad),
                child: _Pager(
                  current: page.currentPage,
                  last: page.lastPage,
                  onPage: (p) =>
                      ref.read(invoicePageProvider.notifier).state = p,
                ),
              ),
            ),
        ];
      },
    );
  }

  List<Widget> _settlementsSlivers(
    BuildContext context,
    WidgetRef ref,
    String locale,
    double sidePad,
    double bottomPad,
  ) {
    final async = ref.watch(settlementsProvider);
    return async.when(
      skipLoadingOnReload: true,
      loading: () => [
        const SliverFillRemaining(child: LoadingState()),
      ],
      error: (_, __) => [
        SliverFillRemaining(
          child: ErrorState(
            message: context.tr('common.error'),
            onRetry: () => ref.invalidate(settlementsProvider),
          ),
        ),
      ],
      data: (page) {
        if (page.isEmpty) {
          return [
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(sidePad, 24, sidePad, bottomPad),
                child: EmptyState(
                  message: context.tr('finance.emptySettlements'),
                  icon: Icons.account_balance_outlined,
                ),
              ),
            ),
          ];
        }
        return [
          SliverPadding(
            padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, bottomPad),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final item = page.items[index];
                  return Padding(
                    padding: EdgeInsets.only(
                      bottom: index < page.items.length - 1 ? 12 : 0,
                    ),
                    child: HomeSectionStagger(
                      index: index,
                      child: TicketCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    item.reference ?? '—',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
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
                              Formatters.money(
                                item.netAmount ?? item.amount,
                                currency: item.currency,
                                locale: locale,
                              ),
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              [
                                '${Formatters.date(item.periodStart, locale: locale)} – ${Formatters.date(item.periodEnd, locale: locale)}',
                                Formatters.dateTime(
                                  item.settledAt,
                                  locale: locale,
                                ),
                              ].join(' · '),
                              style: const TextStyle(
                                color: AppColors.inkGray,
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: page.items.length,
              ),
            ),
          ),
          if (page.lastPage > 1)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(sidePad, 0, sidePad, bottomPad),
                child: _Pager(
                  current: page.currentPage,
                  last: page.lastPage,
                  onPage: (p) =>
                      ref.read(settlementPageProvider.notifier).state = p,
                ),
              ),
            ),
        ];
      },
    );
  }
}

class _StatusFilterBar extends ConsumerWidget {
  const _StatusFilterBar({required this.tab});

  final int tab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    switch (tab) {
      case 0:
        final selected = ref.watch(ledgerTypeProvider);
        return FilterChipBar(
          chips: [
            FilterChipSpec(
              id: 'all',
              label: context.tr('common.allTypes'),
              selected: selected == null,
              onTap: () {
                ref.read(ledgerTypeProvider.notifier).state = null;
                ref.read(ledgerPageProvider.notifier).state = 1;
              },
            ),
            for (final type in AppConfig.walletTransactionTypes)
              FilterChipSpec(
                id: type,
                label: context.l10n.status(type),
                selected: selected == type,
                onTap: () {
                  ref.read(ledgerTypeProvider.notifier).state = type;
                  ref.read(ledgerPageProvider.notifier).state = 1;
                },
              ),
          ],
        );
      case 1:
        final selected = ref.watch(paymentStatusProvider);
        return FilterChipBar(
          chips: [
            FilterChipSpec(
              id: 'all',
              label: context.tr('finance.filterAll'),
              selected: selected == null,
              onTap: () {
                ref.read(paymentStatusProvider.notifier).state = null;
                ref.read(paymentPageProvider.notifier).state = 1;
              },
            ),
            for (final status in AppConfig.paymentStatuses)
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                selected: selected == status,
                onTap: () {
                  ref.read(paymentStatusProvider.notifier).state = status;
                  ref.read(paymentPageProvider.notifier).state = 1;
                },
              ),
          ],
        );
      case 2:
        final selected = ref.watch(invoiceStatusProvider);
        return FilterChipBar(
          chips: [
            FilterChipSpec(
              id: 'all',
              label: context.tr('finance.filterAll'),
              selected: selected == null,
              onTap: () {
                ref.read(invoiceStatusProvider.notifier).state = null;
                ref.read(invoicePageProvider.notifier).state = 1;
              },
            ),
            for (final status in AppConfig.invoiceStatuses)
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                selected: selected == status,
                onTap: () {
                  ref.read(invoiceStatusProvider.notifier).state = status;
                  ref.read(invoicePageProvider.notifier).state = 1;
                },
              ),
          ],
        );
      default:
        final selected = ref.watch(settlementStatusProvider);
        return FilterChipBar(
          chips: [
            FilterChipSpec(
              id: 'all',
              label: context.tr('finance.filterAll'),
              selected: selected == null,
              onTap: () {
                ref.read(settlementStatusProvider.notifier).state = null;
                ref.read(settlementPageProvider.notifier).state = 1;
              },
            ),
            for (final status in AppConfig.settlementStatuses)
              FilterChipSpec(
                id: status,
                label: context.l10n.status(status),
                selected: selected == status,
                onTap: () {
                  ref.read(settlementStatusProvider.notifier).state = status;
                  ref.read(settlementPageProvider.notifier).state = 1;
                },
              ),
          ],
        );
    }
  }
}

class _WalletMetrics extends ConsumerWidget {
  const _WalletMetrics({required this.locale});

  final String locale;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(walletProvider);
    return async.when(
      skipLoadingOnReload: true,
      loading: () => const SizedBox(
        height: 72,
        child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
      ),
      error: (_, __) => const SizedBox.shrink(),
      data: (wallet) {
        final currency = wallet?.currency;
        final cards = [
          (
            context.tr('finance.available'),
            wallet?.availableBalance ?? 0,
            Icons.account_balance_wallet_outlined,
            HomeV2Tokens.success,
          ),
          (
            context.tr('finance.pending'),
            wallet?.pendingBalance ?? 0,
            Icons.hourglass_bottom_outlined,
            HomeV2Tokens.amber,
          ),
          (
            context.tr('finance.reserved'),
            wallet?.reservedBalance ?? 0,
            Icons.lock_outline,
            HomeV2Tokens.crimson,
          ),
          (
            context.tr('finance.lifetimeEarned'),
            wallet?.lifetimeEarned ?? 0,
            Icons.payments_outlined,
            HomeV2Tokens.brand,
          ),
        ];
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final card in cards)
              _MetricChip(
                label: card.$1,
                value: Formatters.money(
                  card.$2,
                  currency: currency,
                  locale: locale,
                ),
                icon: card.$3,
                tint: card.$4,
              ),
          ],
        );
      },
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip({
    required this.label,
    required this.value,
    required this.icon,
    required this.tint,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC),
        ),
        boxShadow: HomeV2Tokens.softShadow(isDark),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: tint.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(icon, size: 18, color: tint),
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Pager extends StatelessWidget {
  const _Pager({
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
        TextButton(
          onPressed: current > 1 ? () => onPage(current - 1) : null,
          child: Text(context.tr('common.previous')),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            context.tr(
              'common.pageOf',
              {'current': '$current', 'last': '$last'},
            ),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        TextButton(
          onPressed: current < last ? () => onPage(current + 1) : null,
          child: Text(context.tr('common.next')),
        ),
      ],
    );
  }
}
