import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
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
import '../../../shared/widgets/design/status_pill.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import 'projects_screen.dart';

class ProjectDetailScreen extends ConsumerWidget {
  const ProjectDetailScreen({super.key, required this.id});

  final int id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(sessionProvider).permissions.can(AppPermissions.jobsView)) {
      return const NoPermissionState();
    }
    final locale = Localizations.localeOf(context).languageCode;
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);

    return AsyncBody(
      value: ref.watch(projectDetailProvider(id)),
      onRetry: () => ref.invalidate(projectDetailProvider(id)),
      builder: (details) {
        final project = details.project;

        return Align(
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
                    title: project.label(locale),
                    subtitle: project.projectId,
                    backLabel: context.tr('projects.backToList'),
                    backPath: '/projects',
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 16, 16, bottomPad),
                  sliver: SliverList(
                    delegate: SliverChildListDelegate([
                      MoveSectionCard(
                        title: context.tr('projects.detailTitle'),
                        child: Column(
                          children: [
                            MoveInfoRow(
                              label: context.tr('projects.projectId'),
                              value: project.projectId,
                              icon: Icons.tag_outlined,
                            ),
                            MoveInfoRow(
                              label: context.tr('projects.nameEn'),
                              value: project.nameEn,
                              icon: Icons.translate_outlined,
                            ),
                            MoveInfoRow(
                              label: context.tr('projects.nameAr'),
                              value: project.nameAr,
                              icon: Icons.translate_outlined,
                            ),
                            MoveInfoRow(
                              label: context.tr('projects.jobsCount'),
                              value: '${details.jobs.length}',
                              icon: Icons.work_outline_rounded,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        context.tr('projects.jobs'),
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark
                              ? AppColors.cream
                              : AppColors.ink,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (details.jobs.isEmpty)
                        EmptyState(
                          message: context.tr('projects.noJobs'),
                          icon: Icons.work_outline,
                        )
                      else
                        _ProjectJobsList(jobs: details.jobs),
                    ]),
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

class _ProjectJobsList extends StatelessWidget {
  const _ProjectJobsList({required this.jobs});

  final List<TransportJob> jobs;

  @override
  Widget build(BuildContext context) {
    var stagger = 0;
    return Column(
      children: [
        for (var i = 0; i < jobs.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          HomeSectionStagger(
            index: stagger++,
            child: _JobTicket(job: jobs[i]),
          ),
        ],
      ],
    );
  }
}

class _JobTicket extends StatelessWidget {
  const _JobTicket({required this.job});

  final TransportJob job;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return TicketCard(
      onTap: () => context.go('/jobs/${job.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  job.reference ?? context.tr('jobs.detailTitle'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: isDark ? AppColors.cream : AppColors.ink,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
              ),
              StatusPill(status: job.status),
            ],
          ),
          const TicketDashedDivider(),
          Row(
            children: [
              Icon(
                Icons.donut_large_outlined,
                size: 16,
                color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
              ),
              const SizedBox(width: 6),
              Text(
                '${context.tr('jobs.progress')}: ${Formatters.percent(job.progressPercent)}',
                style: TextStyle(
                  color: isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
              const Spacer(),
              Icon(
                Icons.chevron_right,
                size: 18,
                color: HomeV2Tokens.brand,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
