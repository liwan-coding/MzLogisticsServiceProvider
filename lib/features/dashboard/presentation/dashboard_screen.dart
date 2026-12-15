import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../shared/models/dashboard.dart';
import '../../../shared/models/trip.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/account_restricted_view.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import 'widgets/dashboard_empty_state.dart';
import 'widgets/dashboard_queues.dart';
import 'widgets/home_action_wallet.dart';
import 'widgets/home_all_clear_parcel.dart';
import 'widgets/home_live_strip.dart';
import 'widgets/home_mesh_hero.dart';
import 'widgets/home_pipeline_card.dart';
import 'widgets/home_section_stagger.dart';
import 'widgets/home_ticket_trip_card.dart';
import 'widgets/home_v2_tokens.dart';

final dashboardUpdatedAtProvider = StateProvider<DateTime?>((ref) => null);

class DashboardViewData {
  const DashboardViewData({required this.snapshot});
  final DashboardSnapshot snapshot;
}

final dashboardProvider =
    FutureProvider.autoDispose<DashboardViewData>((ref) async {
  final live = await ref.watch(dashboardRepositoryProvider).fetch();
  return DashboardViewData(snapshot: live);
});

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  static const double _headerOverlap = 36;
  /// Keep in sync with `_MobileNav.barHeight` / `bottomGap` in app_shell.dart.
  static const double _floatingNavBarHeight = 58;
  static const double _floatingNavBottomGap = 10;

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

    final canShipments = session.permissions.can(AppPermissions.shipmentsView);
    final canJobs = session.permissions.can(AppPermissions.jobsView);
    final canTrips = session.permissions.can(AppPermissions.tripsView);
    final canQuotations =
        session.permissions.can(AppPermissions.quotationsView);
    final async = ref.watch(dashboardProvider);
    final transitAsync =
        canTrips ? ref.watch(dashboardTransitTripsProvider) : null;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ColoredBox(
      color: isDark ? HomeV2Tokens.canvasDark : const Color(0xFFFFFFFF),
      child: RefreshIndicator(
        color: HomeV2Tokens.brand,
        onRefresh: () => _reload(
          ref,
          shipments: canShipments,
          jobs: canJobs,
          trips: canTrips,
        ),
        child: AppPage(
          physics: const AlwaysScrollableScrollPhysics(),
          edgeToEdge: true,
          child: async.when(
            skipLoadingOnReload: true,
            skipLoadingOnRefresh: true,
            loading: () => const Padding(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: HomeDashboardSkeleton(),
            ),
            error: (error, stack) => Padding(
              padding: const EdgeInsets.all(16),
              child: AsyncBody(
                value: AsyncValue<DashboardViewData>.error(error, stack),
                onRetry: () => ref.invalidate(dashboardProvider),
                builder: (_) => const SizedBox.shrink(),
              ),
            ),
            data: (view) {
              final data = view.snapshot;
              final liveTrips = <Trip>[
                if (transitAsync != null)
                  ...transitAsync.maybeWhen(
                    data: (page) => page.items,
                    orElse: () => const <Trip>[],
                  ),
              ];
              final empty =
                  _isOperationallyEmpty(data) && liveTrips.isEmpty;
              final walletItems = _walletItems(
                context,
                data,
                canJobs: canJobs,
                canTrips: canTrips,
                canQuotations: canQuotations,
              );
              final attentionClear = walletItems.isEmpty;

              var stagger = 0;
              Widget section(Widget child) => HomeSectionStagger(
                    index: stagger++,
                    child: child,
                  );

              final name = _firstName(context, session);
              final greetingOnly = context.tr(_greetingKeyShort());
              // Floating glass nav: bar 58 + gap 10 + safe area + 24 breath.
              // (+ overlap) cancels Transform.translate so wallet never sits under nav.
              final bottomClearance = MediaQuery.viewPaddingOf(context).bottom +
                  _floatingNavBarHeight +
                  _floatingNavBottomGap +
                  24;

              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HomeMeshHero(
                    greetingLine: greetingOnly,
                    name: name,
                    snapshot: data,
                    onRefresh: () {
                      _reload(
                        ref,
                        shipments: canShipments,
                        jobs: canJobs,
                        trips: canTrips,
                      );
                    },
                    overlap: _headerOverlap,
                  ),
                  Transform.translate(
                    offset: const Offset(0, -_headerOverlap),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (canTrips)
                            section(HomeTicketTripCard(trips: liveTrips)),
                          const SizedBox(height: 18),
                          section(HomePipelineCard(snapshot: data)),
                          if (canTrips) ...[
                            const SizedBox(height: 24),
                            section(HomeLiveStrip(activeTrips: data.tripsActive)),
                          ],
                          if (walletItems.isNotEmpty) ...[
                            const SizedBox(height: 18),
                            section(HomeActionWallet(items: walletItems)),
                          ],
                          if (attentionClear || empty) ...[
                            const SizedBox(height: 16),
                            section(const HomeAllClearParcel()),
                          ],
                          SizedBox(height: _headerOverlap + bottomClearance),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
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

  String _greetingKeyShort() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'dashboard.greetingMorningShort';
    if (hour < 17) return 'dashboard.greetingAfternoonShort';
    return 'dashboard.greetingEveningShort';
  }

  String _firstName(BuildContext context, SessionState session) {
    final name = session.user?.name?.trim();
    if (name == null || name.isEmpty) return context.tr('app.name');
    return name.split(RegExp(r'\s+')).first;
  }

  bool _isOperationallyEmpty(DashboardSnapshot data) {
    return data.shipmentsOpen == 0 &&
        data.quotationsPending == 0 &&
        data.jobsActive == 0 &&
        data.jobsPendingDispatch == 0 &&
        data.jobsCompleted == 0 &&
        data.tripsActive == 0 &&
        data.tripsUnassigned == 0 &&
        data.tripsInTransit == 0;
  }

  /// Urgency order: unassigned → quotations → pending dispatch (count > 0 only).
  List<HomeWalletItem> _walletItems(
    BuildContext context,
    DashboardSnapshot data, {
    required bool canJobs,
    required bool canTrips,
    required bool canQuotations,
  }) {
    return [
      if (canTrips && data.tripsUnassigned > 0)
        HomeWalletItem(
          label: context.tr('dashboard.tripsUnassigned'),
          helper: context.tr('dashboard.walletHelperUnassigned'),
          cta: context.tr('dashboard.walletCtaAssign'),
          value: data.tripsUnassigned,
          path: '/trips',
          icon: Icons.local_shipping_outlined,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF9B1C1C), Color(0xFF7F1D1D)],
          ),
        ),
      if (canQuotations && data.quotationsPending > 0)
        HomeWalletItem(
          label: context.tr('dashboard.pendingQuotations'),
          helper: context.tr('dashboard.walletHelperQuotes'),
          cta: context.tr('dashboard.walletCtaReview'),
          value: data.quotationsPending,
          path: '/quotations',
          icon: Icons.request_quote_outlined,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF97316), Color(0xFFEA580C)],
          ),
        ),
      if (canJobs && data.jobsPendingDispatch > 0)
        HomeWalletItem(
          label: context.tr('dashboard.jobsPendingDispatch'),
          helper: context.tr('dashboard.walletHelperDispatch'),
          cta: context.tr('dashboard.walletCtaDispatch'),
          value: data.jobsPendingDispatch,
          path: '/jobs',
          icon: Icons.pending_actions_outlined,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          ),
        ),
    ];
  }
}
