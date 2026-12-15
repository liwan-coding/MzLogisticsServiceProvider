import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/permissions/app_permissions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/samples/sample_filters.dart';
import '../../../shared/widgets/async_body.dart';
import '../../../shared/widgets/design/gradient_header.dart';
import '../../../shared/widgets/design/ticket_card.dart';
import '../data/project.dart';

final projectSearchProvider = StateProvider<String>((ref) => '');
final projectPageProvider = StateProvider<int>((ref) => 1);

final projectsProvider = FutureProvider.autoDispose((ref) async {
  final pageNumber = ref.watch(projectPageProvider);
  final search = ref.watch(projectSearchProvider);
  final page = await ref.watch(projectRepositoryProvider).list(
        page: pageNumber,
        search: search,
      );
  return resolveFilteredPage(
    live: page,
    page: pageNumber,
    matches: (item) => matchesAnyNeedle(
      [item.projectId, item.nameEn, item.nameAr],
      search,
    ),
  );
});

final projectDetailProvider =
    FutureProvider.autoDispose.family((ref, int id) async {
  return await ref.watch(projectRepositoryProvider).show(id);
});

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  void _clearSearch(WidgetRef ref) {
    ref.read(projectSearchProvider.notifier).state = '';
    ref.read(projectPageProvider.notifier).state = 1;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(sessionProvider).permissions.can(AppPermissions.jobsView)) {
      return const NoPermissionState();
    }

    final search = ref.watch(projectSearchProvider);
    final asyncProjects = ref.watch(projectsProvider);
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final cols = desktop
        ? (width >= 1400 ? 3 : 2)
        : (band == HomeBand.tablet ? 2 : 1);
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);
    final locale = Localizations.localeOf(context).languageCode;

    return RefreshIndicator(
      color: HomeV2Tokens.brand,
      onRefresh: () async {
        ref.invalidate(projectsProvider);
        await ref.read(projectsProvider.future);
      },
      child: asyncProjects.when(
        skipLoadingOnReload: true,
        loading: () => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('projects.titleShort'),
              countLabel: context.tr(
                'projects.resultCountOther',
                {'count': '…'},
              ),
              description: context.tr('projects.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('projects.search'),
                onChanged: (_) {},
              ),
            ),
            const SliverFillRemaining(child: LoadingState()),
          ],
        ),
        error: (_, __) => CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            GradientHeaderSliver(
              title: context.tr('projects.titleShort'),
              countLabel: context.tr('projects.titleShort'),
              description: context.tr('projects.listDescription'),
              chrome: const GradientHeaderChrome(),
              search: GradientSearchField(
                hint: context.tr('projects.search'),
                onChanged: (_) {},
              ),
            ),
            SliverFillRemaining(
              child: ErrorState(
                message: context.tr('common.error'),
                onRetry: () => ref.invalidate(projectsProvider),
              ),
            ),
          ],
        ),
        data: (page) {
          final loaded = page.items;
          final filteredEmpty =
              loaded.isEmpty && search.trim().isNotEmpty;
          final countLabel = context.tr(
            page.total == 1
                ? 'projects.resultCountOne'
                : 'projects.resultCountOther',
            {'count': '${page.total}'},
          );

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
                  GradientHeaderSliver(
                    title: context.tr('projects.titleShort'),
                    countLabel: countLabel,
                    description: context.tr('projects.listDescription'),
                    chrome: const GradientHeaderChrome(),
                    search: GradientSearchField(
                      hint: context.tr('projects.search'),
                      onChanged: (value) {
                        ref.read(projectSearchProvider.notifier).state = value;
                        ref.read(projectPageProvider.notifier).state = 1;
                      },
                    ),
                  ),
                  if (filteredEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          24,
                          sidePad,
                          bottomPad,
                        ),
                        child: _EmptyFiltered(
                          onClear: () => _clearSearch(ref),
                        ),
                      ),
                    )
                  else if (loaded.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          24,
                          sidePad,
                          bottomPad,
                        ),
                        child: EmptyState(
                          message: context.tr('projects.empty'),
                          icon: Icons.folder_outlined,
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(
                        sidePad,
                        16,
                        sidePad,
                        bottomPad,
                      ),
                      sliver: SliverToBoxAdapter(
                        child: _ProjectTicketGrid(
                          items: loaded,
                          columns: cols,
                          locale: locale,
                        ),
                      ),
                    ),
                  if (page.lastPage > 1 && loaded.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: EdgeInsets.fromLTRB(
                          sidePad,
                          0,
                          sidePad,
                          bottomPad,
                        ),
                        child: _Pager(
                          current: page.currentPage,
                          last: page.lastPage,
                          onPage: (p) =>
                              ref.read(projectPageProvider.notifier).state = p,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ProjectTicketGrid extends StatelessWidget {
  const _ProjectTicketGrid({
    required this.items,
    required this.columns,
    required this.locale,
  });

  final List<Project> items;
  final int columns;
  final String locale;

  @override
  Widget build(BuildContext context) {
    var stagger = 0;
    Widget wrap(Widget child) =>
        HomeSectionStagger(index: stagger++, child: child);

    if (columns <= 1) {
      return Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            wrap(_ProjectTicket(project: items[i], locale: locale)),
          ],
        ],
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final gap = 16.0;
        final w = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final item in items)
              SizedBox(
                width: w,
                child: wrap(_ProjectTicket(project: item, locale: locale)),
              ),
          ],
        );
      },
    );
  }
}

class _ProjectTicket extends StatelessWidget {
  const _ProjectTicket({required this.project, required this.locale});

  final Project project;
  final String locale;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return TicketCard(
      onTap: () => context.go('/projects/${project.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.folder_outlined,
                size: 18,
                color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  project.projectId,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color:
                        isDark ? AppColors.onSidebarMuted : AppColors.muted,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
              Text(
                context.tr('projects.jobsCountLabel', {
                  'count': '${project.jobsCount}',
                }),
                style: TextStyle(
                  color: HomeV2Tokens.brand,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ],
          ),
          const TicketDashedDivider(),
          Text(
            project.label(locale),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? AppColors.cream : AppColors.ink,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyFiltered extends StatelessWidget {
  const _EmptyFiltered({required this.onClear});
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        Icon(
          Icons.folder_outlined,
          size: 56,
          color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
        ),
        const SizedBox(height: 12),
        Text(
          context.tr('projects.emptyFiltered'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: isDark ? AppColors.cream : AppColors.ink,
            fontWeight: FontWeight.w800,
            fontSize: 17,
          ),
        ),
        const SizedBox(height: 16),
        TextButton(
          onPressed: onClear,
          child: Text(
            context.tr('projects.clearFilters'),
            style: const TextStyle(
              color: HomeV2Tokens.brand,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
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
        IconButton(
          onPressed: current > 1 ? () => onPage(current - 1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(
          context.tr('common.pageOf', {
            'current': '$current',
            'last': '$last',
          }),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        IconButton(
          onPressed: current < last ? () => onPage(current + 1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
