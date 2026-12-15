import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/directional_text.dart';
import '../../../core/utils/formatters.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/job.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/detail_gradient_header.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/move_section_card.dart';
import '../../../shared/widgets/design/primary_action_bar.dart';
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import '../../dispatch/presentation/assign_sheet.dart';
import '../../shipments/presentation/widgets/shipment_request_summary.dart';
import 'jobs_screen.dart';

class JobDetailScreen extends ConsumerWidget {
  const JobDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final locale = Localizations.localeOf(context).languageCode;
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);

    return AsyncBody(
      value: ref.watch(jobDetailProvider(id)),
      onRetry: () => ref.invalidate(jobDetailProvider(id)),
      builder: (job) {
        final progress = ((job.progressPercent ?? 0) / 100).clamp(0.0, 1.0);
        final canAssign = session.permissions.can(AppPermissions.tripsAssign) &&
            job.unassignedTrips.isNotEmpty;
        final shipment = job.shipment;
        final origin = (shipment?.pickupCity?.trim().isNotEmpty ?? false)
            ? shipment!.pickupCity!.trim()
            : '—';
        final destination =
            (shipment?.deliveryCity?.trim().isNotEmpty ?? false)
                ? shipment!.deliveryCity!.trim()
                : '—';

        return Stack(
          children: [
            Align(
              alignment: Alignment.topCenter,
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: HomeLayout.contentMax),
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: BouncingScrollPhysics(),
                  ),
                  slivers: [
                    SliverToBoxAdapter(
                      child: DetailGradientHeader(
                        title: job.reference ??
                            context.tr('jobs.detailTitle'),
                        subtitle: context.tr('jobs.notATrip'),
                        status: job.status,
                        backLabel: context.tr('jobs.backToList'),
                        backPath: '/jobs',
                      ),
                    ),
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        16,
                        16,
                        canAssign ? bottomPad + 72 : bottomPad,
                      ),
                      sliver: SliverList(
                        delegate: SliverChildListDelegate([
                          TicketCard(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                TicketRouteRow(
                                  origin: origin,
                                  destination: destination,
                                  status: job.status == 'completed'
                                      ? 'completed'
                                      : (job.status == 'in_progress'
                                          ? 'in_transit'
                                          : 'assigned'),
                                ),
                                const TicketDashedDivider(),
                                Text(
                                  Formatters.percent(job.progressPercent),
                                  style: TextStyle(
                                    color: Theme.of(context).brightness ==
                                            Brightness.dark
                                        ? AppColors.cream
                                        : AppColors.ink,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 10,
                                    color: HomeV2Tokens.brand,
                                    backgroundColor: Theme.of(context)
                                                .brightness ==
                                            Brightness.dark
                                        ? const Color(0x22FFFFFF)
                                        : AppColors.chipBg,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          MoveSectionCard(
                            title: context.tr('jobs.detailTitle'),
                            child: Column(
                              children: [
                                MoveInfoRow(
                                  label: context.tr('projects.linked'),
                                  value: job.project?.label(locale) ?? '—',
                                  icon: Icons.folder_outlined,
                                ),
                                MoveInfoRow(
                                  label: context.tr('jobs.progress'),
                                  value: Formatters.percent(job.progressPercent),
                                  icon: Icons.trending_up_rounded,
                                ),
                                MoveInfoRow(
                                  label: context.tr('jobs.totalQuantity'),
                                  value: Formatters.number(
                                    job.totalQuantity,
                                    locale: locale,
                                  ),
                                  icon: Icons.inventory_2_outlined,
                                ),
                                MoveInfoRow(
                                  label: context.tr('jobs.delivered'),
                                  value: Formatters.number(
                                    job.deliveredQuantity,
                                    locale: locale,
                                  ),
                                  icon: Icons.done_all_rounded,
                                ),
                                MoveInfoRow(
                                  label: context.tr('quotations.totalPrice'),
                                  value: Formatters.money(
                                    job.totalPrice,
                                    currency: job.currency,
                                    locale: locale,
                                  ),
                                  icon: Icons.payments_outlined,
                                ),
                                if (job.shipment != null)
                                  MoveInfoRow(
                                    label:
                                        context.tr('shipments.paymentTerms'),
                                    value: paymentTermsLabel(
                                      context,
                                      job.shipment!,
                                    ),
                                    icon: Icons.account_balance_wallet_outlined,
                                  ),
                                if (job.quotation != null)
                                  MoveInfoRow(
                                    label:
                                        context.tr('quotations.truckCount'),
                                    value:
                                        '${job.quotation!.dispatchTruckCount}',
                                    icon: Icons.fire_truck_outlined,
                                  ),
                                if (job.quotation != null)
                                  MoveInfoRow(
                                    label: context.tr('quotations.truckType'),
                                    value: context.l10n.truckType(
                                      job.quotation!.truckType,
                                      label: job.quotation!.truckTypeLabel,
                                    ),
                                    icon: Icons.category_outlined,
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            context.tr('jobs.tripsInJob'),
                            style: TextStyle(
                              color: Theme.of(context).brightness ==
                                      Brightness.dark
                                  ? AppColors.cream
                                  : AppColors.ink,
                              fontWeight: FontWeight.w800,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 12),
                          if (job.trips.isEmpty)
                            Text(
                              context.tr('trips.empty'),
                              style: TextStyle(
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? AppColors.onSidebarMuted
                                    : AppColors.muted,
                              ),
                            )
                          else
                            _TripsInJobList(job: job, locale: locale),
                        ]),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (canAssign)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: PrimaryActionBar(
                  child: PrimaryActionButton(
                    label: context.tr('jobs.assignFleet'),
                    icon: Icons.assignment_ind_outlined,
                    amber: true,
                    onPressed: () =>
                        showAssignSheet(context, ref, job: job),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

class _TripsInJobList extends StatelessWidget {
  const _TripsInJobList({required this.job, required this.locale});

  final TransportJob job;
  final String locale;

  @override
  Widget build(BuildContext context) {
    var stagger = 0;
    return Column(
      children: [
        for (var i = 0; i < job.trips.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          HomeSectionStagger(
            index: stagger++,
            child: Builder(
              builder: (context) {
                final trip = job.trips[i];
                final isDark =
                    Theme.of(context).brightness == Brightness.dark;
                final route = routeLabelOf(
                      context,
                      trip.pickupCity,
                      trip.deliveryCity,
                    ) ??
                    '—';
                return TicketCard(
                  onTap: () => context.go('/trips/${trip.id}'),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              trip.reference ??
                                  '${context.tr('trips.sequence')} ${trip.sequence ?? ''}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isDark
                                    ? AppColors.cream
                                    : AppColors.ink,
                                fontWeight: FontWeight.w800,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          StatusPill(status: trip.status),
                        ],
                      ),
                      const TicketDashedDivider(),
                      Text(
                        [
                          if (trip.sequence != null)
                            '${context.tr('trips.sequence')} ${trip.sequence}',
                          Formatters.dateTime(
                            trip.scheduledDepartureAt,
                            locale: locale,
                          ),
                          route,
                        ].where((e) => e.trim().isNotEmpty).join(' · '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.onSidebarMuted
                              : AppColors.inkGray,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );
  }
}
