import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/page_visuals.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/dashboard.dart';
import '../../../shared/models/payment.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/account_restricted_view.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/equal_grid.dart';
import '../../../shared/widgets/page_header.dart';
import 'sample_dashboard.dart';
import '../../../shared/widgets/sample_preview_banner.dart';
import 'widgets/dashboard_insight_charts.dart';
import 'widgets/dashboard_kpi.dart';
import 'widgets/dashboard_queues.dart';

final dashboardUpdatedAtProvider = StateProvider<DateTime?>((ref) => null);

class DashboardViewData {
  const DashboardViewData({
    required this.snapshot,
    required this.usingSamples,
  });

  final DashboardSnapshot snapshot;
  final bool usingSamples;
}

final dashboardProvider = FutureProvider.autoDispose<DashboardViewData>((ref) async {
  final live = await ref.watch(dashboardRepositoryProvider).fetch();
  if (isEmptyDashboardSnapshot(live)) {
    return DashboardViewData(
      snapshot: sampleDashboardSnapshot(),
      usingSamples: true,
    );
  }
  return DashboardViewData(snapshot: live, usingSamples: false);
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    if (session.isAccountRestricted) {
      return const AccountRestrictedView();
    }
    ref.listen(dashboardProvider, (_, next) {
      if (next.hasValue) {
        ref.read(dashboardUpdatedAtProvider.notifier).state = DateTime.now();
      }
    });

    final locale = Localizations.localeOf(context).languageCode;
    final isArabic = locale == 'ar';
    final canShipments = session.permissions.can(AppPermissions.shipmentsView);
    final canJobs = session.permissions.can(AppPermissions.jobsView);
    final canTrips = session.permissions.can(AppPermissions.tripsView);
    final updated = ref.watch(dashboardUpdatedAtProvider);

    return RefreshIndicator(
      color: AppColors.teal,
      onRefresh: () =>
          _reload(ref, shipments: canShipments, jobs: canJobs, trips: canTrips),
      child: AppPage(
        physics: const AlwaysScrollableScrollPhysics(),
        child: AsyncBody(
          value: ref.watch(dashboardProvider),
          skipLoadingOnReload: true,
          onRetry: () => ref.invalidate(dashboardProvider),
          builder: (view) {
            final data = view.snapshot;
            final usingSamples = view.usingSamples;
            final attention = _attention(context, data, session, locale);
            final operations = _operations(context, data, session, locale);
            final finance = _finance(context, data, session, locale);
            final links = _links(context, session);
            final updatedLabel = updated == null
                ? null
                : context.tr('dashboard.updatedAt', {
                    'time': Formatters.dateTime(
                      updated.toIso8601String(),
                      locale: locale,
                    ),
                  });
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (usingSamples) ...[
                  const SamplePreviewBanner(),
                  const SizedBox(height: 16),
                ],
                PageHeader(
                  title: context.tr(_greetingKey(), {
                    'name': _firstName(context, session),
                  }),
                  subtitle: context.tr('dashboard.subtitle'),
                  actions: [
                    if (updatedLabel != null)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(
                          updatedLabel,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted, height: 1.4),
                        ),
                      ),
                    OutlinedButton.icon(
                      onPressed: () {
                        _reload(
                          ref,
                          shipments: canShipments,
                          jobs: canJobs,
                          trips: canTrips,
                        );
                      },
                      icon: const Icon(Icons.refresh, size: 18),
                      label: Text(context.tr('common.refresh')),
                    ),
                  ],
                ),
                // Fuller FleetTrack-style KPI strip (existing snapshot metrics).
                if (operations.isNotEmpty) ...[
                  // Clear gap so greeting never paints over Operations.
                  const SizedBox(height: 22),
                  DashboardSection(
                    title: context.tr('dashboard.operations'),
                    framed: false,
                    child: DashboardKpiGrid(metrics: operations),
                  ),
                ],
                // Weekly + Shipment requests + Projects (3-up on desktop).
                if (usingSamples || canShipments || canTrips) ...[
                  const SizedBox(height: 18),
                  DashboardInsightCharts(
                    snapshot: data,
                    isArabic: isArabic,
                    usingSamples: usingSamples,
                    weekly: usingSamples
                        ? DashboardSection(
                            title: isArabic
                                ? 'نشاط الأسبوع'
                                : 'Weekly activity',
                            child: _SampleActivityChart(isArabic: isArabic),
                          )
                        : null,
                  ),
                ],
                // Needs attention + Payment Overview side-by-side on desktop.
                if (attention.isNotEmpty || finance.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  _AttentionFinanceSplit(
                    attention: attention.isEmpty
                        ? null
                        : DashboardSection(
                            title: context.tr('dashboard.attention'),
                            dense: true,
                            child: DashboardAttentionList(
                              items: attention,
                              maxColumns: 1,
                              minItemWidth: 200,
                            ),
                          ),
                    finance: finance.isEmpty
                        ? null
                        : _FinanceOverviewCard(
                            metrics: finance,
                            locale: locale,
                            isArabic: isArabic,
                          ),
                  ),
                ],
                if (canShipments || canJobs || canTrips) ...[
                  const SizedBox(height: 18),
                  DashboardQueueGrid(
                    showShipments: canShipments,
                    showJobs: canJobs,
                    showTrips: canTrips,
                  ),
                ],
                if (links.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  DashboardSection(
                    title: context.tr('dashboard.quickLinks'),
                    child: DashboardQuickLinkGrid(links: links),
                  ),
                ],
                const SizedBox(height: 20),
                const _FleetNote(),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _reload(
    WidgetRef ref, {
    required bool shipments,
    required bool jobs,
    required bool trips,
  }) async {
    ref.invalidate(dashboardProvider);
    final tasks = <Future<void>>[
      ref.read(dashboardProvider.future).then((_) {}),
    ];
    if (shipments) {
      ref.invalidate(dashboardOpenShipmentsProvider);
      tasks.add(ref.read(dashboardOpenShipmentsProvider.future).then((_) {}));
    }
    if (jobs) {
      ref.invalidate(dashboardActiveJobsProvider);
      tasks.add(ref.read(dashboardActiveJobsProvider.future).then((_) {}));
    }
    if (trips) {
      ref.invalidate(dashboardTransitTripsProvider);
      tasks.add(ref.read(dashboardTransitTripsProvider.future).then((_) {}));
    }
    await Future.wait(tasks);
  }

  String _greetingKey() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'dashboard.greetingMorning';
    }
    if (hour < 17) {
      return 'dashboard.greetingAfternoon';
    }
    return 'dashboard.greetingEvening';
  }

  String _firstName(BuildContext context, SessionState session) {
    final name = session.user?.name?.trim();
    if (name == null || name.isEmpty) {
      return context.tr('app.name');
    }
    return name.split(RegExp(r'\s+')).first;
  }

  List<DashboardAttentionItem> _attention(
    BuildContext context,
    DashboardSnapshot data,
    SessionState session,
    String locale,
  ) {
    String count(num value) =>
        Formatters.number(value, locale: locale, decimals: 0);
    final view = context.tr('dashboard.viewAll');
    final can = session.permissions.can;
    return [
      if (can(AppPermissions.quotationsView) && data.quotationsPending > 0)
        DashboardAttentionItem(
          label: context.tr('dashboard.pendingQuotations'),
          count: count(data.quotationsPending),
          icon: Icons.request_quote_outlined,
          tone: DashboardKpiTone.warning,
          viewLabel: view,
          onTap: () => context.go('/quotations'),
        ),
      if (can(AppPermissions.jobsView) && data.jobsPendingDispatch > 0)
        DashboardAttentionItem(
          label: context.tr('dashboard.jobsPendingDispatch'),
          count: count(data.jobsPendingDispatch),
          icon: Icons.work_outline_rounded,
          tone: DashboardKpiTone.warning,
          viewLabel: view,
          onTap: () => context.go('/jobs'),
        ),
      if (can(AppPermissions.tripsView) && data.tripsUnassigned > 0)
        DashboardAttentionItem(
          label: context.tr('dashboard.tripsUnassigned'),
          count: count(data.tripsUnassigned),
          icon: Icons.route_outlined,
          tone: DashboardKpiTone.danger,
          viewLabel: view,
          onTap: () => context.go(
            can(AppPermissions.tripsAssign) ? '/dispatch' : '/trips',
          ),
        ),
      if (can(AppPermissions.paymentsView) && data.paymentsPending > 0)
        DashboardAttentionItem(
          label: context.tr('dashboard.paymentsPending'),
          count: count(data.paymentsPending),
          icon: Icons.payments_outlined,
          tone: DashboardKpiTone.warning,
          viewLabel: view,
          onTap: () => context.go('/finance'),
        ),
      if (can(AppPermissions.settlementsView) && data.settlementsPending > 0)
        DashboardAttentionItem(
          label: context.tr('dashboard.settlementsPending'),
          count: count(data.settlementsPending),
          icon: Icons.account_balance_outlined,
          tone: DashboardKpiTone.info,
          viewLabel: view,
          onTap: () => context.go('/finance'),
        ),
    ];
  }

  List<DashboardKpi> _operations(
    BuildContext context,
    DashboardSnapshot data,
    SessionState session,
    String locale,
  ) {
    String count(num value) =>
        Formatters.number(value, locale: locale, decimals: 0);
    final can = session.permissions.can;
    // 8-up strip from existing DashboardSnapshot fields only.
    // Accents cycle MoveX burgundy/amber + functional blue/green (no purple).
    return [
      if (can(AppPermissions.shipmentsView))
        DashboardKpi(
          label: context.tr('dashboard.openRequests'),
          value: count(data.shipmentsOpen),
          hint: context.tr('dashboard.shipmentsOpenHint'),
          icon: Icons.local_shipping_outlined,
          tone: DashboardKpiTone.info,
          onTap: () => context.go('/shipments'),
        ),
      if (can(AppPermissions.quotationsView))
        DashboardKpi(
          label: context.tr('dashboard.pendingQuotations'),
          value: count(data.quotationsPending),
          hint: context.tr('dashboard.quotationsPendingHint'),
          icon: Icons.request_quote_outlined,
          tone: DashboardKpiTone.warning,
          onTap: () => context.go('/quotations'),
        ),
      if (can(AppPermissions.jobsView))
        DashboardKpi(
          label: context.tr('dashboard.activeJobs'),
          value: count(data.jobsActive),
          hint: context.tr('dashboard.jobsActiveHint'),
          icon: Icons.work_outline_rounded,
          tone: DashboardKpiTone.neutral,
          onTap: () => context.go('/jobs'),
        ),
      if (can(AppPermissions.jobsView))
        DashboardKpi(
          label: context.tr('dashboard.jobsPendingDispatch'),
          value: count(data.jobsPendingDispatch),
          icon: Icons.assignment_late_outlined,
          tone: DashboardKpiTone.warning,
          onTap: () => context.go('/jobs'),
        ),
      if (can(AppPermissions.tripsView))
        DashboardKpi(
          label: context.tr('dashboard.activeTrips'),
          value: count(data.tripsActive),
          icon: Icons.alt_route_outlined,
          tone: DashboardKpiTone.info,
          onTap: () => context.go('/trips'),
        ),
      if (can(AppPermissions.tripsView))
        DashboardKpi(
          label: context.tr('dashboard.inTransit'),
          value: count(data.tripsInTransit),
          hint: context.tr('dashboard.tripsInTransitHint'),
          icon: Icons.route_outlined,
          tone: DashboardKpiTone.success,
          onTap: () => context.go('/trips'),
        ),
      if (can(AppPermissions.tripsView))
        DashboardKpi(
          label: context.tr('dashboard.tripsUnassigned'),
          value: count(data.tripsUnassigned),
          icon: Icons.pending_actions_outlined,
          tone: DashboardKpiTone.danger,
          onTap: () => context.go(
            can(AppPermissions.tripsAssign) ? '/dispatch' : '/trips',
          ),
        ),
      if (can(AppPermissions.jobsView))
        DashboardKpi(
          label: context.tr('dashboard.completedJobs'),
          value: count(data.jobsCompleted),
          icon: Icons.task_alt_outlined,
          tone: DashboardKpiTone.success,
          onTap: () => context.go('/jobs'),
        ),
    ];
  }

  List<DashboardKpi> _finance(
    BuildContext context,
    DashboardSnapshot data,
    SessionState session,
    String locale,
  ) {
    String money(num value) => Formatters.money(value, locale: locale);
    String count(num value) =>
        Formatters.number(value, locale: locale, decimals: 0);
    final can = session.permissions.can;
    return [
      if (can(AppPermissions.paymentsView))
        DashboardKpi(
          label: context.tr('dashboard.paymentsCompleted'),
          value: money(data.paymentsCompletedAmount),
          hint: context.tr('dashboard.paymentsCompletedHint'),
          icon: Icons.payments_outlined,
          tone: DashboardKpiTone.success,
          onTap: () => context.go('/finance'),
        ),
      if (can(AppPermissions.walletsView))
        DashboardKpi(
          label: context.tr('dashboard.receivable'),
          value: money(data.providerReceivable),
          hint: context.tr('dashboard.receivableHint'),
          icon: Icons.account_balance_wallet_outlined,
          tone: DashboardKpiTone.info,
          onTap: () => context.go('/finance'),
        ),
      if (can(AppPermissions.walletsView))
        DashboardKpi(
          label: context.tr('dashboard.available'),
          value: money(data.walletAvailable),
          hint: context.tr('dashboard.availableHint'),
          icon: Icons.savings_outlined,
          tone: DashboardKpiTone.neutral, // burgundy
          onTap: () => context.go('/finance'),
        ),
      if (can(AppPermissions.invoicesView))
        DashboardKpi(
          label: context.tr('dashboard.invoicesUnpaid'),
          value: count(data.invoicesUnpaid),
          hint: context.tr('dashboard.invoicesUnpaidHint'),
          icon: Icons.receipt_long_outlined,
          tone: DashboardKpiTone.warning,
          onTap: () => context.go('/finance'),
        ),
    ];
  }

  List<DashboardQuickLink> _links(BuildContext context, SessionState session) {
    final can = session.permissions.can;
    final finance =
        can(AppPermissions.paymentsView) ||
        can(AppPermissions.invoicesView) ||
        can(AppPermissions.settlementsView) ||
        can(AppPermissions.walletsView);
    return [
      if (can(AppPermissions.shipmentsView))
        DashboardQuickLink(
          title: context.tr('dashboard.shortcutShipments'),
          hint: context.tr('dashboard.shortcutShipmentsHint'),
          icon: Icons.local_shipping_outlined,
          tone: IconTone.teal,
          onTap: () => context.go('/shipments'),
        ),
      if (can(AppPermissions.tripsAssign))
        DashboardQuickLink(
          title: context.tr('dashboard.shortcutDispatch'),
          hint: context.tr('dashboard.shortcutDispatchHint'),
          icon: Icons.assignment_ind_outlined,
          tone: IconTone.warning,
          onTap: () => context.go('/dispatch'),
        ),
      if (can(AppPermissions.tripsView))
        DashboardQuickLink(
          title: context.tr('dashboard.shortcutTrips'),
          hint: context.tr('dashboard.shortcutTripsHint'),
          icon: Icons.route_outlined,
          tone: IconTone.success,
          onTap: () => context.go('/trips'),
        ),
      if (finance)
        DashboardQuickLink(
          title: context.tr('dashboard.shortcutFinance'),
          hint: context.tr('dashboard.shortcutFinanceHint'),
          icon: Icons.account_balance_outlined,
          tone: IconTone.info,
          onTap: () => context.go('/finance'),
        ),
    ];
  }
}

class _SampleActivityChart extends StatefulWidget {
  const _SampleActivityChart({required this.isArabic});

  final bool isArabic;

  @override
  State<_SampleActivityChart> createState() => _SampleActivityChartState();
}

class _SampleActivityChartState extends State<_SampleActivityChart> {
  static const _arDays = ['سبت', 'أحد', 'إثن', 'ثلث', 'أرب', 'خميس', 'جمعة'];
  static const _scaleMax = 40;

  late int _selected;

  @override
  void initState() {
    super.initState();
    final bars = sampleActivityBars;
    _selected = bars.indexOf(bars.reduce((a, b) => a > b ? a : b));
  }

  @override
  Widget build(BuildContext context) {
    final bars = sampleActivityBars;
    final labels = widget.isArabic ? _arDays : sampleActivityLabels;
    final values = [for (final b in bars) (b * _scaleMax).round()];
    final selectedValue = values[_selected];
    final prev = _selected > 0 ? values[_selected - 1] : values[_selected];
    final deltaPct = prev == 0
        ? 0
        : (((selectedValue - prev) / prev) * 100).round();
    final up = deltaPct >= 0;

    // Compact chart: short height, narrow capsules, room for tooltip above.
    const barMaxWidth = 28.0;
    const chartHeight = 148.0;
    const tooltipReserve = 40.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.isArabic ? 'حجم الرحلات اليومية' : 'Daily trip volume',
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: AppColors.chipBg,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                widget.isArabic ? 'هذا الأسبوع' : 'This week',
                style: const TextStyle(
                  color: AppColors.inkGray,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: chartHeight,
          child: Column(
            children: [
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final barAreaHeight =
                        (constraints.maxHeight - tooltipReserve)
                            .clamp(64.0, 120.0);
                    return Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: 0,
                          height: barAreaHeight,
                          child: Row(
                            // Stretch so every slot shares the same height;
                            // bars pin to bottom inside each slot.
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              for (var i = 0; i < bars.length; i++) ...[
                                if (i > 0) const SizedBox(width: 6),
                                Expanded(
                                  child: _CapsuleActivityBar(
                                    factor: bars[i],
                                    selected: i == _selected,
                                    maxWidth: barMaxWidth,
                                    onTap: () =>
                                        setState(() => _selected = i),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Positioned(
                          left: 0,
                          right: 0,
                          bottom: barAreaHeight *
                                  bars[_selected].clamp(0.12, 1.0) +
                              6,
                          child: Align(
                            alignment: Alignment(
                              -1 + (_selected + 0.5) / bars.length * 2,
                              0,
                            ),
                            child: _ActivityTooltip(
                              label: labels[_selected],
                              value: '$selectedValue',
                              deltaLabel:
                                  '${up ? '▲' : '▼'} ${deltaPct.abs()}%',
                              up: up,
                            ),
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  for (var i = 0; i < labels.length; i++) ...[
                    if (i > 0) const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        labels[i],
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: i == _selected
                              ? FontWeight.w800
                              : FontWeight.w500,
                          color: i == _selected
                              ? AppColors.ink
                              : AppColors.muted,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _CapsuleActivityBar extends StatelessWidget {
  const _CapsuleActivityBar({
    required this.factor,
    required this.selected,
    required this.onTap,
    this.maxWidth = 28,
  });

  final double factor;
  final bool selected;
  final VoidCallback onTap;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final heightFactor = factor.clamp(0.18, 1.0);
    return LayoutBuilder(
      builder: (context, constraints) {
        final barHeight = constraints.maxHeight * heightFactor;
        final barWidth = constraints.maxWidth.clamp(0.0, maxWidth);
        // Stack + bottom:0 keeps every capsule on one shared baseline.
        return GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: SizedBox(
            width: constraints.maxWidth,
            height: constraints.maxHeight,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  left: (constraints.maxWidth - barWidth) / 2,
                  bottom: 0,
                  width: barWidth,
                  height: barHeight,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    decoration: BoxDecoration(
                      color:
                          selected ? AppColors.burgundy : const Color(0xFFE8EAED),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ActivityTooltip extends StatelessWidget {
  const _ActivityTooltip({
    required this.label,
    required this.value,
    required this.deltaLabel,
    required this.up,
  });

  final String label;
  final String value;
  final String deltaLabel;
  final bool up;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(10),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1A0F172A),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.muted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 6),
              Text(
                deltaLabel,
                style: TextStyle(
                  color: up ? AppColors.success : AppColors.burgundy,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        Container(width: 1.5, height: 8, color: AppColors.border),
      ],
    );
  }
}

/// Needs attention beside Payment Overview on desktop; stacks below ~960px.
class _AttentionFinanceSplit extends StatelessWidget {
  const _AttentionFinanceSplit({
    this.attention,
    this.finance,
  });

  final Widget? attention;
  final Widget? finance;

  @override
  Widget build(BuildContext context) {
    if (attention == null && finance == null) {
      return const SizedBox.shrink();
    }
    if (attention == null) return finance!;
    if (finance == null) return attention!;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (constraints.maxWidth < 960) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              attention!,
              const SizedBox(height: 12),
              finance!,
            ],
          );
        }
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(flex: 4, child: attention!),
            const SizedBox(width: 12),
            Expanded(flex: 7, child: finance!),
          ],
        );
      },
    );
  }
}

class _FinanceOverviewCard extends StatelessWidget {
  const _FinanceOverviewCard({
    required this.metrics,
    required this.locale,
    required this.isArabic,
  });

  final List<DashboardKpi> metrics;
  final String locale;
  final bool isArabic;

  static const _tileColors = <Color>[
    AppColors.brandAmberSoft,
    AppColors.successSoft,
    AppColors.infoSoft,
    AppColors.burgundySoft,
  ];

  @override
  Widget build(BuildContext context) {
    final tiles = metrics.take(4).toList();
    final payments = samplePayments().take(4).toList();

    return DecoratedBox(
      decoration: AppColors.cardDecoration(radius: 16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isArabic ? 'نظرة المدفوعات' : 'Payment Overview',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isArabic
                            ? 'ضمن الفترة المحددة'
                            : 'Within a selected period',
                        style: const TextStyle(
                          color: AppColors.muted,
                          fontSize: 13,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: AppColors.brandAmberSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic ? 'هذا الشهر' : 'This month',
                        style: const TextStyle(
                          color: AppColors.ink,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: AppColors.inkGray,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            EqualGrid(
              minItemWidth: 140,
              maxColumns: 4,
              gap: 12,
              children: [
                for (var i = 0; i < tiles.length; i++)
                  _FinancePastelTile(
                    label: tiles[i].label,
                    value: tiles[i].value,
                    color: _tileColors[i % _tileColors.length],
                    onTap: tiles[i].onTap,
                  ),
              ],
            ),
            const SizedBox(height: 18),
            Text(
              isArabic ? 'النشاط الأخير' : 'Recent activity',
              style: const TextStyle(
                color: AppColors.muted,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < payments.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _FinanceActivityRow(
                payment: payments[i],
                locale: locale,
                isArabic: isArabic,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FinancePastelTile extends StatelessWidget {
  const _FinancePastelTile({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.inkGray,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: AppColors.ink,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinanceActivityRow extends StatelessWidget {
  const _FinanceActivityRow({
    required this.payment,
    required this.locale,
    required this.isArabic,
  });

  final Payment payment;
  final String locale;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final status = (payment.status ?? '').toLowerCase();
    final pending = status.contains('pending');
    final statusLabel = pending
        ? (isArabic ? 'معلّق' : 'Pending')
        : (isArabic ? 'ناجح' : 'Success');
    final statusColor = pending ? AppColors.brandAmberDeep : AppColors.success;
    final method = (payment.method ?? '').replaceAll('_', ' ');
    final amount = Formatters.money(payment.amount ?? 0, locale: locale);

    return Material(
      color: AppColors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        onTap: () => context.go('/finance'),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: Text(
                  payment.reference ?? '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  method.isEmpty ? '—' : method,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  amount,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Expanded(
                flex: 2,
                child: Text(
                  statusLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.end,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FleetNote extends StatelessWidget {
  const _FleetNote();

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const ExcludeSemantics(
          child: Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(Icons.info_outline, size: 16, color: AppColors.muted),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            context.tr('app.companyFleetNote'),
            style: Theme.of(context).textTheme.bodySmall
                ?.copyWith(color: AppColors.muted, height: 1.45),
          ),
        ),
      ],
    );
  }
}
