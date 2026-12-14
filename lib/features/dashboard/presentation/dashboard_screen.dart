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
import 'widgets/dashboard_empty_state.dart';
import 'widgets/dashboard_queues.dart';
import 'widgets/home_attention_strip.dart';
import 'widgets/home_mesh_hero.dart';
import 'widgets/home_pipeline_card.dart';
import 'widgets/home_quick_actions.dart';
import 'widgets/home_section_stagger.dart';
import 'widgets/home_ticket_trip_card.dart';
import 'widgets/home_v2_tokens.dart';
import 'widgets/operations_bento.dart';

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

  static const double _headerOverlap = 28;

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
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ColoredBox(
      color: isDark ? HomeV2Tokens.canvasDark : HomeV2Tokens.canvasLight,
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
              );
              final ops = _opsItems(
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
                  HomeMeshHero(
                    greeting: context.tr(_greetingKey(), {
                      'name': _firstName(context, session),
                    }),
                    snapshot: data,
                    updatedLabel: updatedLabel,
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
                          section(HomePipelineCard(snapshot: data)),
                          const SizedBox(height: 14),
                          section(HomeAttentionStrip(snapshot: data)),
                          if (actions.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            section(HomeQuickActions(actions: actions)),
                          ],
                          const SizedBox(height: 14),
                          if (canTrips)
                            section(HomeTicketTripCard(trips: liveTrips)),
                          if (empty) ...[
                            const SizedBox(height: 14),
                            section(const DashboardEmptyState()),
                          ] else if (ops.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            section(OperationsBento(items: ops)),
                          ],
                          const SizedBox(height: 12),
                          Text(
                            context.tr('app.companyFleetNote'),
                            style: TextStyle(
                              color: isDark
                                  ? AppColors.onSidebarMuted
                                  : AppColors.muted,
                              fontSize: 12,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 12 + _headerOverlap),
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
        data.jobsCompleted == 0 &&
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
  }) {
    final items = <HomeQuickAction>[
      if (canShipments)
        HomeQuickAction(
          label: context.tr('dashboard.qaNewShipment'),
          icon: Icons.add_box_outlined,
          path: '/shipments',
          tint: HomeV2Tokens.amber.withValues(alpha: 0.28),
          foreground: HomeV2Tokens.crimsonDeep,
        ),
      if (canShipments || canQuotations)
        HomeQuickAction(
          label: context.tr('dashboard.qaRequestQuote'),
          icon: Icons.edit_note_outlined,
          path: canShipments ? '/shipments' : '/quotations',
          tint: HomeV2Tokens.orange.withValues(alpha: 0.22),
          foreground: HomeV2Tokens.crimson,
        ),
      if (canDispatch)
        HomeQuickAction(
          label: context.tr('dashboard.qaAssignTrip'),
          icon: Icons.assignment_ind_outlined,
          path: '/dispatch',
          tint: HomeV2Tokens.crimson.withValues(alpha: 0.14),
          foreground: HomeV2Tokens.crimsonDeep,
        )
      else if (canTrips)
        HomeQuickAction(
          label: context.tr('dashboard.qaAssignTrip'),
          icon: Icons.assignment_ind_outlined,
          path: '/trips',
          tint: HomeV2Tokens.crimson.withValues(alpha: 0.14),
          foreground: HomeV2Tokens.crimsonDeep,
        ),
      if (canQuotations)
        HomeQuickAction(
          label: context.tr('dashboard.qaQuotations'),
          icon: Icons.request_quote_outlined,
          path: '/quotations',
          tint: isDarkQuickTint(context),
          foreground: HomeV2Tokens.crimsonDeep,
        ),
    ];
    return items.take(4).toList();
  }

  Color isDarkQuickTint(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark
        ? HomeV2Tokens.cardDarkElevated
        : AppColors.surface;
  }

  List<OperationsBentoItem> _opsItems(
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
          accent: HomeV2Tokens.crimson,
        ),
      if (canQuotations)
        OperationsBentoItem(
          label: context.tr('dashboard.pendingQuotations'),
          value: data.quotationsPending,
          path: '/quotations',
          icon: Icons.request_quote_outlined,
          accent: HomeV2Tokens.orange,
        ),
      if (canJobs)
        OperationsBentoItem(
          label: context.tr('dashboard.activeJobs'),
          value: data.jobsActive,
          path: '/jobs',
          icon: Icons.work_outline_rounded,
          accent: HomeV2Tokens.brand,
        ),
      if (canJobs)
        OperationsBentoItem(
          label: context.tr('dashboard.jobsPendingDispatch'),
          value: data.jobsPendingDispatch,
          path: '/jobs',
          icon: Icons.pending_actions_outlined,
          accent: HomeV2Tokens.amber,
        ),
      if (canTrips)
        OperationsBentoItem(
          label: context.tr('dashboard.activeTrips'),
          value: data.tripsActive,
          path: '/trips',
          icon: Icons.alt_route_outlined,
          accent: HomeV2Tokens.crimsonDeep,
        ),
      if (canTrips)
        OperationsBentoItem(
          label: context.tr('dashboard.tripsUnassigned'),
          value: data.tripsUnassigned,
          path: '/trips',
          icon: Icons.person_off_outlined,
          accent: HomeV2Tokens.orange,
        ),
      if (canTrips)
        OperationsBentoItem(
          label: context.tr('dashboard.inTransit'),
          value: data.tripsInTransit,
          path: '/trips',
          icon: Icons.route_outlined,
          accent: HomeV2Tokens.amber,
        ),
      if (canJobs)
        OperationsBentoItem(
          label: context.tr('dashboard.completedJobs'),
          value: data.jobsCompleted,
          path: '/jobs',
          icon: Icons.check_circle_outline_rounded,
          accent: HomeV2Tokens.success,
        ),
    ];
  }
}
