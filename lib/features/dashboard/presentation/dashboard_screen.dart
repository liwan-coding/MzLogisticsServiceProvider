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
import 'widgets/home_all_clear_parcel.dart';
import 'widgets/home_mesh_hero.dart';
import 'widgets/home_pipeline_card.dart';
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

  static const double _headerOverlap = 36;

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
      color: isDark ? HomeV2Tokens.canvasDark : const Color(0xFFFFF8F1),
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
              final attentionClear = data.tripsUnassigned == 0 &&
                  data.jobsPendingDispatch == 0 &&
                  data.quotationsPending == 0;

              final ops = _opsItems(
                context,
                data,
                canShipments: canShipments,
                canJobs: canJobs,
                canTrips: canTrips,
                canQuotations: canQuotations,
              );

              var stagger = 0;
              Widget section(Widget child) => HomeSectionStagger(
                    index: stagger++,
                    child: child,
                  );

              final name = _firstName(context, session);
              final greetingOnly = context.tr(_greetingKeyShort());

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
                          if (ops.isNotEmpty) ...[
                            const SizedBox(height: 28),
                            section(OperationsBento(items: ops)),
                          ],
                          if (attentionClear || empty) ...[
                            const SizedBox(height: 16),
                            section(const HomeAllClearParcel()),
                          ],
                          const SizedBox(height: 16 + _headerOverlap),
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

  List<OperationsBentoItem> _opsItems(
    BuildContext context,
    DashboardSnapshot data, {
    required bool canShipments,
    required bool canJobs,
    required bool canTrips,
    required bool canQuotations,
  }) {
    // Active trips listed first (also re-sorted non-zero-first in OperationsBento).
    return [
      if (canTrips)
        OperationsBentoItem(
          label: context.tr('dashboard.activeTrips'),
          value: data.tripsActive,
          path: '/trips',
          icon: Icons.alt_route_outlined,
          accent: HomeV2Tokens.orange,
          filled: false,
          emptyHint: context.tr('dashboard.emptyActiveTripsHint'),
          emptyActionLabel: context.tr('dashboard.viewAll'),
          emptyActionPath: '/trips',
        ),
      if (canTrips)
        OperationsBentoItem(
          label: context.tr('dashboard.tripsUnassigned'),
          value: data.tripsUnassigned,
          path: '/trips',
          icon: Icons.local_shipping_outlined,
          accent: HomeV2Tokens.crimsonDeep,
          filled: true,
          emptyHint: context.tr('dashboard.emptyUnassignedHint'),
          emptyActionLabel: context.tr('dashboard.viewAll'),
          emptyActionPath: '/trips',
        ),
      if (canQuotations)
        OperationsBentoItem(
          label: context.tr('dashboard.pendingQuotations'),
          value: data.quotationsPending,
          path: '/quotations',
          icon: Icons.request_quote_outlined,
          accent: HomeV2Tokens.orange,
          filled: true,
          emptyHint: context.tr('dashboard.emptyPendingQuotesHint'),
          emptyActionLabel: context.tr('dashboard.viewAll'),
          emptyActionPath: '/quotations',
        ),
      if (canJobs)
        OperationsBentoItem(
          label: context.tr('dashboard.jobsPendingDispatch'),
          value: data.jobsPendingDispatch,
          path: '/jobs',
          icon: Icons.pending_actions_outlined,
          accent: HomeV2Tokens.amber,
          filled: false,
          emptyHint: context.tr('dashboard.emptyPendingDispatchHint'),
          emptyActionLabel: context.tr('dashboard.viewAll'),
          emptyActionPath: '/jobs',
        )
      else if (canShipments)
        OperationsBentoItem(
          label: context.tr('dashboard.openRequests'),
          value: data.shipmentsOpen,
          path: '/shipments',
          icon: Icons.inbox_outlined,
          accent: HomeV2Tokens.amber,
          filled: false,
          emptyActionLabel: context.tr('dashboard.viewAll'),
          emptyActionPath: '/shipments',
        ),
    ];
  }
}
