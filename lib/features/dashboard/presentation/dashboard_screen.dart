import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/dashboard.dart';
import '../../../shared/models/trip.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/account_restricted_view.dart';
import '../../../shared/widgets/app_page.dart';
import '../../../shared/widgets/async_body.dart';
import 'widgets/current_trip_card.dart';
import 'widgets/dashboard_empty_state.dart';
import 'widgets/dashboard_queues.dart';
import 'widgets/home_compact_header.dart';
import 'widgets/home_quick_actions.dart';
import 'widgets/home_section_stagger.dart';
import 'widgets/live_map_card.dart';
import 'widgets/operations_bento.dart';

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
    final canShipments = session.permissions.can(AppPermissions.shipmentsView);
    final canJobs = session.permissions.can(AppPermissions.jobsView);
    final canTrips = session.permissions.can(AppPermissions.tripsView);
    final canQuotations =
        session.permissions.can(AppPermissions.quotationsView);
    final canDispatch = session.permissions.can(AppPermissions.tripsAssign);
    final updated = ref.watch(dashboardUpdatedAtProvider);
    final async = ref.watch(dashboardProvider);
    final transitAsync =
        canTrips ? ref.watch(dashboardTransitTripsProvider) : null;

    return RefreshIndicator(
      color: AppColors.burgundy,
      onRefresh: () => _reload(
        ref,
        shipments: canShipments,
        jobs: canJobs,
        trips: canTrips,
      ),
      child: AppPage(
        physics: const AlwaysScrollableScrollPhysics(),
        child: async.when(
          skipLoadingOnReload: true,
          skipLoadingOnRefresh: true,
          loading: () => const HomeDashboardSkeleton(),
          error: (error, stack) => AsyncBody(
            value: AsyncValue<DashboardViewData>.error(error, stack),
            onRetry: () => ref.invalidate(dashboardProvider),
            builder: (_) => const SizedBox.shrink(),
          ),
          data: (view) {
            final data = view.snapshot;
            final updatedLabel = updated == null
                ? null
                : context.tr('dashboard.updatedAt', {
                    'time': Formatters.dateTime(
                      updated.toIso8601String(),
                      locale: locale,
                    ),
                  });
            final actions = _quickActions(
              context,
              canShipments: canShipments,
              canTrips: canTrips,
              canQuotations: canQuotations,
              canDispatch: canDispatch,
              canJobs: canJobs,
            );
            final bento = _bentoItems(
              context,
              data,
              canShipments: canShipments,
              canJobs: canJobs,
              canTrips: canTrips,
              canQuotations: canQuotations,
            );
            final liveTrips = <Trip>[
              if (transitAsync != null)
                ...transitAsync.maybeWhen(
                  data: (page) => page.items,
                  orElse: () => const <Trip>[],
                ),
            ];
            // Empty only when KPI counts are all zero AND there are no live trips
            // (counts can lag the trips list; never hide trip/bento when either is live).
            final empty =
                _isOperationallyEmpty(data) && liveTrips.isEmpty;

            var stagger = 0;
            Widget section(Widget child) => HomeSectionStagger(
                  index: stagger++,
                  child: child,
                );

            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                section(
                  HomeCompactHeader(
                    greeting: context.tr(_greetingKey(), {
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
                ),
                const SizedBox(height: 14),
                if (canTrips) ...[
                  section(LiveMapCard(snapshot: data)),
                  const SizedBox(height: 14),
                ],
                if (actions.isNotEmpty) ...[
                  section(HomeQuickActions(actions: actions)),
                  const SizedBox(height: 14),
                ],
                if (empty) ...[
                  section(const DashboardEmptyState()),
                  const SizedBox(height: 14),
                ] else ...[
                  if (canTrips && liveTrips.isNotEmpty) ...[
                    section(CurrentTripCard(trips: liveTrips)),
                    const SizedBox(height: 14),
                  ],
                  if (bento.isNotEmpty) ...[
                    section(OperationsBento(items: bento)),
                    const SizedBox(height: 14),
                  ],
                ],
                const SizedBox(height: 8),
                Text(
                  context.tr('app.companyFleetNote'),
                  style: TextStyle(
                    color: Theme.of(context).brightness == Brightness.dark
                        ? AppColors.onSidebarMuted
                        : AppColors.muted,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
                const SizedBox(height: 12),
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
    if (hour < 12) return 'dashboard.greetingMorning';
    if (hour < 17) return 'dashboard.greetingAfternoon';
    return 'dashboard.greetingEvening';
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
        data.tripsActive == 0 &&
        data.tripsUnassigned == 0 &&
        data.tripsInTransit == 0;
  }

  List<HomeQuickAction> _quickActions(
    BuildContext context, {
    required bool canShipments,
    required bool canTrips,
    required bool canQuotations,
    required bool canDispatch,
    required bool canJobs,
  }) {
    // TODO(nav): add further quick actions only when routes exist in app_router.
    final items = <HomeQuickAction>[
      if (canShipments)
        HomeQuickAction(
          label: context.tr('nav.tabShipments'),
          icon: Icons.local_shipping_outlined,
          path: '/shipments',
          background: AppColors.brandAmber,
          foreground: AppColors.ink,
        ),
      if (canDispatch)
        HomeQuickAction(
          label: context.tr('nav.dispatch'),
          icon: Icons.add_rounded,
          path: '/dispatch',
          background: AppColors.burgundy,
          foreground: AppColors.cream,
        )
      else if (canJobs)
        HomeQuickAction(
          label: context.tr('nav.tabJobs'),
          icon: Icons.work_outline_rounded,
          path: '/jobs',
          background: AppColors.burgundy,
          foreground: AppColors.cream,
        ),
      if (canTrips)
        HomeQuickAction(
          label: context.tr('nav.trips'),
          icon: Icons.alt_route_outlined,
          path: '/trips',
          background: AppColors.cream,
          foreground: AppColors.burgundyDeep,
        ),
      if (canQuotations)
        HomeQuickAction(
          label: context.tr('nav.quotations'),
          icon: Icons.request_quote_outlined,
          path: '/quotations',
          background: AppColors.surface,
          foreground: AppColors.burgundyDeep,
        ),
    ];
    return items.take(4).toList();
  }

  List<OperationsBentoItem> _bentoItems(
    BuildContext context,
    DashboardSnapshot data, {
    required bool canShipments,
    required bool canJobs,
    required bool canTrips,
    required bool canQuotations,
  }) {
    return [
      if (canShipments)
        OperationsBentoItem(
          label: context.tr('dashboard.openRequests'),
          value: data.shipmentsOpen,
          path: '/shipments',
          icon: Icons.local_shipping_outlined,
          accent: AppColors.burgundy,
          large: true,
          badge: data.shipmentsOpen > 0
              ? context.tr('dashboard.badgeOpen')
              : null,
        ),
      if (canQuotations)
        OperationsBentoItem(
          label: context.tr('dashboard.pendingQuotations'),
          value: data.quotationsPending,
          path: '/quotations',
          icon: Icons.request_quote_outlined,
          accent: AppColors.brandAmberDeep,
          badge: data.quotationsPending > 0
              ? '${data.quotationsPending}'
              : null,
        ),
      if (canJobs)
        OperationsBentoItem(
          label: context.tr('dashboard.activeJobs'),
          value: data.jobsActive,
          path: '/jobs',
          icon: Icons.work_outline_rounded,
          accent: AppColors.burgundyMid,
        ),
      if (canJobs)
        OperationsBentoItem(
          label: context.tr('dashboard.jobsPendingDispatch'),
          value: data.jobsPendingDispatch,
          path: '/jobs',
          icon: Icons.pending_actions_outlined,
          accent: AppColors.brandAmber,
          badge: data.jobsPendingDispatch > 0
              ? '${data.jobsPendingDispatch}'
              : null,
        ),
      if (canTrips)
        OperationsBentoItem(
          label: context.tr('dashboard.tripsUnassigned'),
          value: data.tripsUnassigned,
          path: '/trips',
          icon: Icons.person_off_outlined,
          accent: AppColors.burgundyDeep,
          badge: data.tripsUnassigned > 0 ? '${data.tripsUnassigned}' : null,
        ),
      if (canTrips)
        OperationsBentoItem(
          label: context.tr('dashboard.inTransit'),
          value: data.tripsInTransit,
          path: '/trips',
          icon: Icons.route_outlined,
          accent: AppColors.info,
        ),
    ];
  }
}
