import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/dashboard.dart';
import '../../../shared/models/payment.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/account_restricted_view.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/equal_grid.dart';
import '../../../shared/widgets/phone_list.dart';
import '../../../shared/widgets/status_badge.dart';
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
            final finance = _finance(
              context,
              data,
              session,
              locale,
              usingSamples: usingSamples,
            );
            final updatedLabel = updated == null
                ? null
                : context.tr('dashboard.updatedAt', {
                    'time': Formatters.dateTime(
                      updated.toIso8601String(),
                      locale: locale,
                    ),
                  });
            final phone = isPhoneLayout(context);
            final sectionGap = phone ? 14.0 : 18.0;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (usingSamples) ...[
                  const SamplePreviewBanner(),
                  SizedBox(height: phone ? 12 : 16),
                ],
                _DashboardGreetingStrip(
                  title: context.tr(_greetingKey(), {
                    'name': _firstName(context, session),
                  }),
                  subtitle: context.tr('dashboard.subtitle'),
                  updatedLabel: updatedLabel,
                  onRefresh: () {
                    _reload(
                      ref,
                      shipments: canShipments,
                      jobs: canJobs,
                      trips: canTrips,
                    );
                  },
                ),
                // Operations KPIs — 2-up on phone via DashboardKpiGrid.
                if (operations.isNotEmpty) ...[
                  SizedBox(height: phone ? 14 : 22),
                  DashboardSection(
                    title: context.tr('dashboard.operations'),
                    framed: false,
                    child: DashboardKpiGrid(metrics: operations),
                  ),
                ],
                // Weekly → Shipment → Projects (stacked on phone, 3-up desktop).
                if (usingSamples || canShipments || canTrips) ...[
                  SizedBox(height: sectionGap),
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
                // Needs + Payment — stacked on phone, 50/50 desktop.
                if (attention.isNotEmpty || finance.isNotEmpty) ...[
                  SizedBox(height: sectionGap),
                  _AttentionFinanceSplit(
                    attention: attention.isEmpty
                        ? null
                        : DashboardSection(
                            title: context.tr('dashboard.attention'),
                            dense: true,
                            child: DashboardAttentionList(
                              items: attention,
                              maxColumns: phone ? 1 : 1,
                              minItemWidth: phone ? 160 : 200,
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
                  SizedBox(height: sectionGap),
                  DashboardQueueGrid(
                    showShipments: canShipments,
                    showJobs: canJobs,
                    showTrips: canTrips,
                  ),
                ],
                SizedBox(height: phone ? 16 : 20),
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

  /// Same four wallet KPIs as Finance (Available / Pending / Lifetime earned /
  /// Lifetime withdrawn) so Payment Overview matches the Finance sample strip.
  List<DashboardKpi> _finance(
    BuildContext context,
    DashboardSnapshot data,
    SessionState session,
    String locale, {
    required bool usingSamples,
  }) {
    if (!session.permissions.can(AppPermissions.walletsView)) {
      return const [];
    }
    String money(num value) => Formatters.money(value, locale: locale);
    // Sample wallet is the Finance source of truth for preview numbers.
    final wallet = usingSamples ? sampleWallet() : null;
    final available = wallet?.availableBalance ?? data.walletAvailable;
    final pending = wallet?.pendingBalance ?? data.walletPending;
    final earned = wallet?.lifetimeEarned ?? 0;
    final withdrawn = wallet?.lifetimeWithdrawn ?? 0;
    void openFinance() => context.go('/finance');
    return [
      DashboardKpi(
        label: context.tr('finance.available'),
        value: money(available),
        icon: Icons.account_balance_wallet_outlined,
        tone: DashboardKpiTone.success,
        onTap: openFinance,
      ),
      DashboardKpi(
        label: context.tr('finance.pending'),
        value: money(pending),
        icon: Icons.hourglass_bottom_outlined,
        tone: DashboardKpiTone.warning,
        onTap: openFinance,
      ),
      DashboardKpi(
        label: context.tr('finance.lifetimeEarned'),
        value: money(earned),
        icon: Icons.payments_outlined,
        tone: DashboardKpiTone.danger,
        onTap: openFinance,
      ),
      DashboardKpi(
        label: context.tr('finance.lifetimeWithdrawn'),
        value: money(withdrawn),
        icon: Icons.south_west_rounded,
        tone: DashboardKpiTone.info,
        onTap: openFinance,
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
    final phone = isPhoneLayout(context);
    final barMaxWidth = phone ? 22.0 : 28.0;
    final chartHeight = phone ? 128.0 : 148.0;
    final tooltipReserve = phone ? 36.0 : 40.0;
    final barGap = phone ? 4.0 : 6.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.isArabic ? 'حجم الرحلات اليومية' : 'Daily trip volume',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: phone ? 12.5 : 13.5,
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
                            .clamp(56.0, 120.0);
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
                                if (i > 0) SizedBox(width: barGap),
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

/// Layered greeting hero — overlaps AppBar seam with MoveX depth + soft glow.
class _DashboardGreetingStrip extends StatelessWidget {
  const _DashboardGreetingStrip({
    required this.title,
    required this.subtitle,
    required this.onRefresh,
    this.updatedLabel,
  });

  final String title;
  final String subtitle;
  final String? updatedLabel;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneLayout(context);
    final refreshLabel = context.tr('common.refresh');

    // Overlapping composition: deep accent slab + floating cream panel.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Deep burgundy / amber accent shelf (peeks under the cream card).
        Positioned(
          left: phone ? 8 : 12,
          right: phone ? 8 : 12,
          top: 0,
          height: phone ? 56 : 64,
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.burgundyDeep,
                  AppColors.burgundy,
                  Color(0xFF8A1A1E),
                ],
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.burgundyDeep.withValues(alpha: 0.35),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
                BoxShadow(
                  color: AppColors.brandAmber.withValues(alpha: 0.28),
                  blurRadius: 28,
                  spreadRadius: -4,
                  offset: const Offset(12, 4),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                children: [
                  Positioned(
                    right: -16,
                    top: -22,
                    child: IgnorePointer(
                      child: Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: RadialGradient(
                            colors: [
                              AppColors.brandAmber.withValues(alpha: 0.34),
                              AppColors.brandAmber.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        // Cream panel overlapping the accent shelf.
        Padding(
          padding: EdgeInsets.only(top: phone ? 18 : 22),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: AppColors.cream,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.white.withValues(alpha: 0.85),
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.burgundyDeep.withValues(alpha: 0.10),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
                BoxShadow(
                  color: AppColors.ink.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                phone ? 14 : 18,
                phone ? 14 : 16,
                phone ? 12 : 16,
                phone ? 14 : 16,
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Dark accent well with amber glow.
                  Container(
                    width: phone ? 42 : 48,
                    height: phone ? 42 : 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.burgundyDeep,
                          AppColors.burgundyMid,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.burgundyDeep.withValues(alpha: 0.35),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                        BoxShadow(
                          color: AppColors.brandAmber.withValues(alpha: 0.35),
                          blurRadius: 14,
                          spreadRadius: -2,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.dashboard_rounded,
                      size: phone ? 22 : 24,
                      color: AppColors.cream,
                    ),
                  ),
                  SizedBox(width: phone ? 12 : 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: AppColors.ink,
                            fontSize: phone ? 20 : 24,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                            letterSpacing: -0.3,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: AppColors.inkGray,
                            fontSize: phone ? 12.5 : 13.5,
                            height: 1.4,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        if (updatedLabel != null) ...[
                          const SizedBox(height: 8),
                          Text(
                            updatedLabel!,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontSize: phone ? 11.5 : 12,
                              height: 1.35,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.burgundyDeep,
                    borderRadius: BorderRadius.circular(999),
                    elevation: 0,
                    shadowColor: AppColors.burgundyDeep,
                    child: InkWell(
                      onTap: onRefresh,
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color:
                                  AppColors.brandAmber.withValues(alpha: 0.35),
                              blurRadius: 12,
                              spreadRadius: -1,
                            ),
                          ],
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: phone ? 12 : 14,
                          vertical: phone ? 9 : 10,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.refresh_rounded,
                              size: 16,
                              color: AppColors.brandAmber,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              refreshLabel,
                              style: TextStyle(
                                color: AppColors.cream,
                                fontSize: phone ? 12 : 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Needs attention (wider) beside Payment Overview; equal bottoms on desktop.
class _AttentionFinanceSplit extends StatefulWidget {
  const _AttentionFinanceSplit({
    this.attention,
    this.finance,
  });

  final Widget? attention;
  final Widget? finance;

  @override
  State<_AttentionFinanceSplit> createState() => _AttentionFinanceSplitState();
}

class _AttentionFinanceSplitState extends State<_AttentionFinanceSplit> {
  final GlobalKey _attentionKey = GlobalKey();
  final GlobalKey _financeKey = GlobalKey();
  double? _matchedHeight;
  double? _rowWidth;

  @override
  Widget build(BuildContext context) {
    final attention = widget.attention;
    final finance = widget.finance;
    if (attention == null && finance == null) {
      return const SizedBox.shrink();
    }
    if (attention == null) return finance!;
    if (finance == null) return attention;

    return LayoutBuilder(
      builder: (context, constraints) {
        // Phone / narrow: stack full-width (avoids squeezed Payment tiles).
        if (constraints.maxWidth < 960) {
          _matchedHeight = null;
          final stackGap = isPhoneLayout(context) ? 14.0 : 12.0;
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              attention,
              SizedBox(height: stackGap),
              finance,
            ],
          );
        }

        final width = constraints.maxWidth;
        if (_rowWidth != width) {
          _rowWidth = width;
          _matchedHeight = null;
        }
        WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
        final h = _matchedHeight;

        Widget pane(GlobalKey key, Widget child) {
          final content = KeyedSubtree(key: key, child: child);
          if (h == null) return content;
          return SizedBox(height: h, width: double.infinity, child: content);
        }

        // Equal width (50/50) with shared bottom edge.
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: pane(_attentionKey, attention)),
            const SizedBox(width: 12),
            Expanded(child: pane(_financeKey, finance)),
          ],
        );
      },
    );
  }

  void _measure() {
    if (!mounted || _matchedHeight != null) return;
    final left =
        _attentionKey.currentContext?.findRenderObject() as RenderBox?;
    final right =
        _financeKey.currentContext?.findRenderObject() as RenderBox?;
    if (left == null || right == null || !left.hasSize || !right.hasSize) {
      return;
    }
    final next = left.size.height > right.size.height
        ? left.size.height
        : right.size.height;
    if (next <= 0) return;
    setState(() => _matchedHeight = next);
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

  // Match Finance KPI accents: Available / Pending / Earned / Withdrawn.
  static const _tileColors = <Color>[
    AppColors.successSoft,
    AppColors.brandAmberSoft,
    AppColors.burgundySoft,
    AppColors.infoSoft,
  ];

  @override
  Widget build(BuildContext context) {
    final tiles = metrics.take(4).toList();
    // Same ordered sample list as Finance → Payments tab.
    final payments = samplePayments();
    final phone = isPhoneLayout(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final tightHeight = constraints.hasBoundedHeight &&
            constraints.maxHeight.isFinite &&
            constraints.maxHeight > 0 &&
            constraints.minHeight >= constraints.maxHeight;
        final body = Column(
          mainAxisSize: tightHeight ? MainAxisSize.max : MainAxisSize.min,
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
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: phone ? 15 : 16,
                          fontWeight: FontWeight.w800,
                          height: 1.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isArabic
                            ? 'ضمن الفترة المحددة'
                            : 'Within a selected period',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: phone ? 12 : 13,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: phone ? 10 : 12,
                    vertical: phone ? 6 : 8,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.brandAmberSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isArabic ? 'هذا الشهر' : 'This month',
                        style: TextStyle(
                          color: AppColors.ink,
                          fontSize: phone ? 11.5 : 12.5,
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
            SizedBox(height: phone ? 12 : 16),
            EqualGrid(
              minItemWidth: phone ? 110 : 120,
              maxColumns: 2,
              gap: phone ? 8 : 8,
              children: [
                for (var i = 0; i < tiles.length; i++)
                  _FinancePastelTile(
                    label: tiles[i].label,
                    value: tiles[i].value,
                    color: _tileColors[i % _tileColors.length],
                    onTap: tiles[i].onTap,
                    compact: phone,
                  ),
              ],
            ),
            SizedBox(height: phone ? 14 : 18),
            Text(
              isArabic ? 'النشاط الأخير' : 'Recent activity',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: phone ? 12 : 13,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: phone ? 8 : 10),
            for (var i = 0; i < payments.length; i++) ...[
              if (i > 0) SizedBox(height: phone ? 6 : 8),
              _FinanceActivityRow(
                payment: payments[i],
                locale: locale,
              ),
            ],
            if (tightHeight) const Spacer(),
          ],
        );

        final panel = DecoratedBox(
          decoration: AppColors.cardDecoration(radius: 16),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              phone ? 14 : 18,
              phone ? 14 : 16,
              phone ? 14 : 18,
              phone ? 14 : 16,
            ),
            child: body,
          ),
        );
        if (!tightHeight) return panel;
        return SizedBox(
          height: constraints.maxHeight,
          width: double.infinity,
          child: panel,
        );
      },
    );
  }
}

class _FinancePastelTile extends StatelessWidget {
  const _FinancePastelTile({
    required this.label,
    required this.value,
    required this.color,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final String value;
  final Color color;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            compact ? 10 : 12,
            compact ? 9 : 10,
            compact ? 10 : 12,
            compact ? 9 : 10,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.inkGray,
                  fontSize: compact ? 11 : 11.5,
                  fontWeight: FontWeight.w600,
                  height: 1.2,
                ),
              ),
              SizedBox(height: compact ? 5 : 6),
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.ink,
                  fontSize: compact ? 15 : 16,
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
  });

  final Payment payment;
  final String locale;

  @override
  Widget build(BuildContext context) {
    // Mirror Finance → Payments list fields (reference, method, amount, status).
    final method = payment.method ?? '—';
    final amount = Formatters.money(
      payment.amount,
      currency: payment.currency,
      locale: locale,
    );
    final phone = isPhoneLayout(context);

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
          padding: EdgeInsets.symmetric(
            horizontal: phone ? 10 : 12,
            vertical: phone ? 10 : 12,
          ),
          child: phone
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            payment.reference ?? '—',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.ink,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        StatusBadge(status: payment.status),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            method,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          amount,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.ink,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                )
              : Row(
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
                        method,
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
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: StatusBadge(status: payment.status),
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
