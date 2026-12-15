import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/dashboard_screen.dart';
import '../../../features/dashboard/presentation/widgets/home_layout.dart';
import '../../../features/dashboard/presentation/widgets/home_section_stagger.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/models/dashboard.dart';
import '../../../shared/providers/session_provider.dart';
import '../../../shared/widgets/app_shell.dart';
import '../../../shared/widgets/confirm_dialog.dart';
import '../../../shared/widgets/design/gradient_header.dart';

/// Matches `pubspec.yaml` version (no package_info dependency).
const _appVersion = '1.0.0';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final items = visibleDestinations(session)
        // Home tab already opens Dashboard — omit duplicate entry.
        .where((item) => item.path != '/dashboard')
        .toList();
    final sections = NavSection.values
        .map(
          (section) => (
            section: section,
            items: items.where((item) => item.section == section).toList(),
          ),
        )
        .where((group) => group.items.isNotEmpty)
        .toList();

    final user = session.user;
    final name = (user?.name ?? '').trim();
    final company = (user?.organization?.name ?? '').trim();
    final hasProfile = items.any((item) => item.path == '/profile') ||
        sidebarDestinations.any((item) => item.path == '/profile');
    final snapshot = ref.watch(dashboardProvider).asData?.value.snapshot;
    final bottomPad = FloatingNavMetrics.contentBottomPadding(context);
    final width = MediaQuery.sizeOf(context).width;
    final band = HomeLayout.bandFor(width);
    final desktop = band == HomeBand.desktop;
    final sidePad = desktop
        ? HomeLayout.sidePadDesktop
        : (band == HomeBand.tablet ? HomeLayout.sidePadTablet : 16.0);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: HomeLayout.contentMax),
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          slivers: [
            SliverToBoxAdapter(
              child: GradientHeader(
                title: context.tr('more.eyebrow'),
                countLabel: context.tr('nav.more'),
                description: context.tr('more.listDescription'),
                chrome: const GradientHeaderChrome(),
              ),
            ),
            SliverPadding(
              padding: EdgeInsets.fromLTRB(sidePad, 16, sidePad, bottomPad),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  _ProfileCard(
                    initials: _initials(name),
                    name: name.isEmpty ? context.tr('nav.profile') : name,
                    company: company,
                    onTap: hasProfile ? () => context.go('/profile') : null,
                  ),
                  const SizedBox(height: 24),
                  for (var i = 0; i < sections.length; i++) ...[
                    if (i > 0) const SizedBox(height: 24),
                    HomeSectionStagger(
                      index: i,
                      child: _SectionCard(
                        title: context.tr(navSectionLabel(sections[i].section)),
                        tint: _tintFor(sections[i].section),
                        items: sections[i].items,
                        snapshot: snapshot,
                        twoCol: desktop,
                      ),
                    ),
                  ],
                  const SizedBox(height: 28),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final confirmed = await showConfirmDialog(
                        context,
                        message: context.tr('common.logoutConfirm'),
                        confirmLabel: context.tr('nav.logout'),
                      );
                      if (confirmed && context.mounted) {
                        await ref.read(sessionProvider.notifier).logout();
                      }
                    },
                    icon: const Icon(Icons.logout_rounded, size: 18),
                    label: Text(
                      context.tr('nav.logout'),
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: HomeV2Tokens.crimson,
                      side: const BorderSide(color: HomeV2Tokens.crimson),
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    context.tr('more.version', {'version': _appVersion}),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.onSidebarMuted
                          : AppColors.muted,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Color _tintFor(NavSection section) {
  return switch (section) {
    NavSection.operations => HomeV2Tokens.orange,
    NavSection.fleet => HomeV2Tokens.amber,
    NavSection.finance => HomeV2Tokens.success,
    NavSection.account => HomeV2Tokens.brand,
  };
}

int? _badgeFor(String path, DashboardSnapshot? snapshot) {
  if (snapshot == null) return null;
  final count = switch (path) {
    '/shipments' => snapshot.shipmentsOpen,
    '/quotations' => snapshot.quotationsPending,
    '/jobs' => snapshot.jobsActive,
    '/dispatch' => snapshot.tripsUnassigned,
    '/trips' => snapshot.tripsActive,
    '/finance' =>
      snapshot.paymentsPending +
          snapshot.invoicesUnpaid +
          snapshot.settlementsPending,
    _ => 0,
  };
  return count > 0 ? count : null;
}

String _initials(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) {
    final s = parts.first;
    return s.substring(0, s.length >= 2 ? 2 : 1).toUpperCase();
  }
  return (parts[0][0] + parts[1][0]).toUpperCase();
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({
    required this.initials,
    required this.name,
    required this.company,
    this.onTap,
  });

  final String initials;
  final String name;
  final String company;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: HomeV2Tokens.softShadow(isDark),
        border: Border.all(
          color: isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: HomeV2Tokens.meshHero,
              ),
              child: Text(
                initials,
                style: const TextStyle(
                  color: AppColors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark ? AppColors.cream : AppColors.ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                  if (company.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      company,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.onSidebarMuted
                            : AppColors.muted,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            if (onTap != null)
              Icon(
                Directionality.of(context) == TextDirection.rtl
                    ? Icons.chevron_left
                    : Icons.chevron_right,
                color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
              ),
          ],
        ),
      ),
    );

    if (onTap == null) return card;
    return HomePressScale(onTap: onTap!, child: card);
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.tint,
    required this.items,
    required this.twoCol,
    this.snapshot,
  });

  final String title;
  final Color tint;
  final List<NavDestination> items;
  final bool twoCol;
  final DashboardSnapshot? snapshot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: HomeV2Tokens.softShadow(isDark),
        border: Border.all(
          color: isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              title,
              style: TextStyle(
                color: isDark ? AppColors.cream : AppColors.ink,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 12),
            if (twoCol)
              LayoutBuilder(
                builder: (context, constraints) {
                  final gap = 10.0;
                  final w = (constraints.maxWidth - gap) / 2;
                  return Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final item in items)
                        SizedBox(
                          width: w,
                          child: _MoreTile(
                            item: item,
                            tint: tint,
                            badge: _badgeFor(item.path, snapshot),
                          ),
                        ),
                    ],
                  );
                },
              )
            else
              Column(
                children: [
                  for (var i = 0; i < items.length; i++) ...[
                    if (i > 0) const SizedBox(height: 4),
                    _MoreTile(
                      item: items[i],
                      tint: tint,
                      badge: _badgeFor(items[i].path, snapshot),
                    ),
                  ],
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({
    required this.item,
    required this.tint,
    this.badge,
  });

  final NavDestination item;
  final Color tint;
  final int? badge;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final label = context.tr(item.labelKey);

    return HomePressScale(
      onTap: () => context.go(item.path),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: tint.withValues(alpha: isDark ? 0.22 : 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(item.icon, size: 20, color: tint),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: isDark ? AppColors.cream : AppColors.ink,
                  fontWeight: FontWeight.w700,
                  fontSize: 14.5,
                ),
              ),
            ),
            if (badge != null) ...[
              const SizedBox(width: 8),
              Container(
                constraints: const BoxConstraints(minWidth: 22),
                padding: const EdgeInsets.symmetric(
                  horizontal: 7,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badge! > 99 ? '99+' : '$badge',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: tint,
                    fontWeight: FontWeight.w900,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
            const SizedBox(width: 4),
            Icon(
              Directionality.of(context) == TextDirection.rtl
                  ? Icons.chevron_left
                  : Icons.chevron_right,
              size: 18,
              color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
            ),
          ],
        ),
      ),
    );
  }
}
