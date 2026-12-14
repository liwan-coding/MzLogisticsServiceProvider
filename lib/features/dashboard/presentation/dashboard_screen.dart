import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/dashboard.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/account_restricted_view.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/equal_grid.dart';
import '../../../shared/widgets/phone_list.dart';
import 'widgets/dashboard_insight_charts.dart';
import 'widgets/dashboard_kpi.dart';
import 'widgets/dashboard_queues.dart';

final dashboardUpdatedAtProvider = StateProvider<DateTime?>((ref) => null);

class DashboardViewData {
  const DashboardViewData({required this.snapshot});

  final DashboardSnapshot snapshot;
}

final dashboardProvider = FutureProvider.autoDispose<DashboardViewData>((ref) async {
  // Live API/DB only — never substitute demo KPI/chart numbers.
  final live = await ref.watch(dashboardRepositoryProvider).fetch();
  return DashboardViewData(snapshot: live);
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
            final attention = _attention(context, data, session, locale);
            final operations = _operations(context, data, session, locale);
            final finance = _finance(context, data, session, locale);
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
                _DashboardGreetingStrip(
                  title: context.tr(_greetingKey(), {
                    'name': _firstName(context, session),
                  }),
                  subtitle: context.tr('dashboard.subtitle'),
                  updatedLabel: updatedLabel,
                  hero: operations.isNotEmpty ? operations.first : null,
                  canShipments: canShipments,
                  canJobs: canJobs,
                  canTrips: canTrips,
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
                // Shipment + Projects charts from live snapshot only.
                if (canShipments || canTrips || canJobs) ...[
                  SizedBox(height: sectionGap),
                  DashboardInsightCharts(
                    snapshot: data,
                    isArabic: isArabic,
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

  /// Wallet KPIs from live dashboard snapshot only (no sample wallet).
  List<DashboardKpi> _finance(
    BuildContext context,
    DashboardSnapshot data,
    SessionState session,
    String locale,
  ) {
    if (!session.permissions.can(AppPermissions.walletsView)) {
      return const [];
    }
    String money(num value) => Formatters.money(value, locale: locale);
    void openFinance() => context.go('/finance');
    return [
      DashboardKpi(
        label: context.tr('finance.available'),
        value: money(data.walletAvailable),
        icon: Icons.account_balance_wallet_outlined,
        tone: DashboardKpiTone.success,
        onTap: openFinance,
      ),
      DashboardKpi(
        label: context.tr('finance.pending'),
        value: money(data.walletPending),
        icon: Icons.hourglass_bottom_outlined,
        tone: DashboardKpiTone.warning,
        onTap: openFinance,
      ),
    ];
  }

}

/// Goldcom-structure home hero: dense overlapping card + nested pills + rounded actions.
/// MoveX cream/burgundy/amber — not dark gold/teal copy.
class _DashboardGreetingStrip extends StatelessWidget {
  const _DashboardGreetingStrip({
    required this.title,
    required this.subtitle,
    required this.onRefresh,
    required this.canShipments,
    required this.canJobs,
    required this.canTrips,
    this.updatedLabel,
    this.hero,
  });

  final String title;
  final String subtitle;
  final String? updatedLabel;
  final DashboardKpi? hero;
  final bool canShipments;
  final bool canJobs;
  final bool canTrips;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final phone = isPhoneLayout(context);
    final refreshLabel = context.tr('common.refresh');
    final pills = <({String label, IconData icon, VoidCallback onTap})>[
      if (canShipments)
        (
          label: context.tr('nav.tabShipments'),
          icon: Icons.local_shipping_outlined,
          onTap: () => context.go('/shipments'),
        ),
      if (canJobs)
        (
          label: context.tr('nav.tabJobs'),
          icon: Icons.work_outline_rounded,
          onTap: () => context.go('/jobs'),
        ),
      if (canTrips)
        (
          label: context.tr('nav.trips'),
          icon: Icons.alt_route_outlined,
          onTap: () => context.go('/trips'),
        ),
      (
        label: context.tr('nav.tabMore'),
        icon: Icons.apps_outlined,
        onTap: () => context.go('/more'),
      ),
    ];

    final actions = <({String label, IconData icon, Color bg, Color fg, VoidCallback onTap})>[
      if (canShipments)
        (
          label: context.tr('nav.tabShipments'),
          icon: Icons.local_shipping_outlined,
          bg: AppColors.brandAmber,
          fg: AppColors.ink,
          onTap: () => context.go('/shipments'),
        ),
      if (canJobs)
        (
          label: context.tr('nav.tabJobs'),
          icon: Icons.work_outline_rounded,
          bg: AppColors.burgundy,
          fg: AppColors.cream,
          onTap: () => context.go('/jobs'),
        ),
      if (canTrips)
        (
          label: context.tr('nav.trips'),
          icon: Icons.alt_route_outlined,
          bg: AppColors.cream,
          fg: AppColors.burgundyDeep,
          onTap: () => context.go('/trips'),
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Overlapping depth: burgundy shelf peeks under cream hero card.
        Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: phone ? 6 : 10,
              right: phone ? 6 : 10,
              top: 0,
              height: phone ? 36 : 40,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppColors.headerWarmGradient,
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
            Padding(
              // Leave a clear burgundy lip above the cream card.
              padding: EdgeInsets.only(top: phone ? 12 : 14),
              child: Material(
                color: AppColors.cream,
                elevation: 0,
                borderRadius: BorderRadius.circular(22),
                shadowColor: const Color(0x180F172A),
                child: InkWell(
                  onTap: hero?.onTap,
                  borderRadius: BorderRadius.circular(22),
                  child: Ink(
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: AppColors.border),
                      boxShadow: const [
                        BoxShadow(
                          color: Color(0x180F172A),
                          blurRadius: 18,
                          offset: Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(
                        phone ? 16 : 20,
                        phone ? 14 : 16,
                        phone ? 12 : 16,
                        phone ? 14 : 16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Text(
                                  subtitle,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.inkGray,
                                    fontSize: phone ? 12 : 13,
                                    fontWeight: FontWeight.w600,
                                    height: 1.3,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Compact refresh — not a big action tile.
                              Tooltip(
                                message: refreshLabel,
                                child: Material(
                                  color: AppColors.surface,
                                  shape: const CircleBorder(
                                    side: BorderSide(color: AppColors.border),
                                  ),
                                  clipBehavior: Clip.antiAlias,
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: onRefresh,
                                    child: const SizedBox(
                                      width: 36,
                                      height: 36,
                                      child: Icon(
                                        Icons.refresh_rounded,
                                        size: 18,
                                        color: AppColors.burgundyDeep,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            title,
                            style: TextStyle(
                              color: AppColors.ink,
                              fontSize: phone ? 22 : 26,
                              fontWeight: FontWeight.w800,
                              height: 1.2,
                              letterSpacing: -0.3,
                            ),
                          ),
                          if (hero != null) ...[
                            const SizedBox(height: 14),
                            Text(
                              hero!.value,
                              style: TextStyle(
                                color: AppColors.burgundyDeep,
                                fontSize: phone ? 40 : 44,
                                fontWeight: FontWeight.w800,
                                height: 1.05,
                                letterSpacing: -0.8,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              hero!.label,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: AppColors.inkGray,
                                fontSize: phone ? 13 : 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          const SizedBox(height: 12),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(99),
                            child: const LinearProgressIndicator(
                              value: 0.62,
                              minHeight: 3,
                              backgroundColor: AppColors.border,
                              color: AppColors.brandAmber,
                            ),
                          ),
                          if (updatedLabel != null) ...[
                            const SizedBox(height: 10),
                            Text(
                              updatedLabel!,
                              style: TextStyle(
                                color: AppColors.muted,
                                fontSize: phone ? 11.5 : 12,
                                height: 1.35,
                              ),
                            ),
                          ],
                          if (pills.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (var i = 0; i < pills.length; i++) ...[
                                    if (i > 0) const SizedBox(width: 8),
                                    _HeroNestPill(
                                      label: pills[i].label,
                                      icon: pills[i].icon,
                                      selected: i == 0,
                                      onTap: pills[i].onTap,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (actions.isNotEmpty) ...[
          SizedBox(height: phone ? 14 : 16),
          // Phone: equal-width tiles in the cream shell.
          // Desktop/web: cap width — Expanded+AspectRatio was blowing into huge squares.
          if (phone)
            Row(
              children: [
                for (var i = 0; i < actions.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _HomeRoundAction(
                      label: actions[i].label,
                      icon: actions[i].icon,
                      background: actions[i].bg,
                      foreground: actions[i].fg,
                      onTap: actions[i].onTap,
                      compact: true,
                    ),
                  ),
                ],
              ],
            )
          else
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < actions.length; i++) ...[
                    if (i > 0) const SizedBox(width: 12),
                    SizedBox(
                      width: 104,
                      child: _HomeRoundAction(
                        label: actions[i].label,
                        icon: actions[i].icon,
                        background: actions[i].bg,
                        foreground: actions[i].fg,
                        onTap: actions[i].onTap,
                        compact: false,
                      ),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ],
    );
  }
}

class _HeroNestPill extends StatelessWidget {
  const _HeroNestPill({
    required this.label,
    required this.icon,
    required this.onTap,
    this.selected = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.burgundy : AppColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 16,
                color: selected ? AppColors.cream : AppColors.burgundyDeep,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: selected ? AppColors.cream : AppColors.ink,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeRoundAction extends StatelessWidget {
  const _HomeRoundAction({
    required this.label,
    required this.icon,
    required this.background,
    required this.foreground,
    required this.onTap,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final Color background;
  final Color foreground;
  final VoidCallback onTap;
  /// Phone shell: slightly shorter face. Desktop uses fixed width parent.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final faceHeight = compact ? 72.0 : 80.0;
    final radius = compact ? 16.0 : 18.0;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: faceHeight,
              width: double.infinity,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: background,
                  borderRadius: BorderRadius.circular(radius),
                  border: Border.all(
                    color: background == AppColors.cream
                        ? AppColors.burgundy.withValues(alpha: 0.35)
                        : AppColors.border.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(icon, size: compact ? 24 : 26, color: foreground),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.ink,
                fontSize: compact ? 12 : 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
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

  static const _tileColors = <Color>[
    AppColors.successSoft,
    AppColors.brandAmberSoft,
    AppColors.burgundySoft,
    AppColors.infoSoft,
  ];

  @override
  Widget build(BuildContext context) {
    final tiles = metrics.take(4).toList();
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
            Text(
              isArabic ? 'لا يوجد نشاط حديث' : 'No recent activity',
              style: TextStyle(
                color: AppColors.muted,
                fontSize: phone ? 12.5 : 13,
                height: 1.4,
              ),
            ),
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
