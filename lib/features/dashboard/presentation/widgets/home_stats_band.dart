import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_layout.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

class _Stat {
  const _Stat({
    required this.labelKey,
    required this.value,
    required this.path,
    required this.icon,
    required this.accent,
  });

  final String labelKey;
  final int value;
  final String path;
  final IconData icon;
  final Color accent;
}

/// Desktop pipeline band — 6 clickable stats from existing dashboard counts.
class HomeStatsBand extends StatelessWidget {
  const HomeStatsBand({super.key, required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final stats = <_Stat>[
      _Stat(
        labelKey: 'dashboard.openRequests',
        value: snapshot.shipmentsOpen,
        path: '/shipments',
        icon: Icons.assignment_outlined,
        accent: HomeV2Tokens.crimson,
      ),
      _Stat(
        labelKey: 'dashboard.pendingQuotations',
        value: snapshot.quotationsPending,
        path: '/quotations',
        icon: Icons.request_quote_outlined,
        accent: HomeV2Tokens.orange,
      ),
      _Stat(
        labelKey: 'dashboard.activeJobs',
        value: snapshot.jobsActive,
        path: '/jobs',
        icon: Icons.work_outline_rounded,
        accent: HomeV2Tokens.orange,
      ),
      _Stat(
        labelKey: 'dashboard.tripsUnassigned',
        value: snapshot.tripsUnassigned,
        path: '/trips',
        icon: Icons.person_off_outlined,
        accent: HomeV2Tokens.crimsonDeep,
      ),
      _Stat(
        labelKey: 'dashboard.activeTrips',
        value: snapshot.tripsActive,
        path: '/trips',
        icon: Icons.local_shipping_outlined,
        accent: HomeV2Tokens.success,
      ),
      _Stat(
        labelKey: 'dashboard.completedJobs',
        value: snapshot.jobsCompleted,
        path: '/jobs',
        icon: Icons.check_circle_outline_rounded,
        accent: HomeV2Tokens.success,
      ),
    ];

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
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
              child: Text(
                context.tr('dashboard.pipelineTitle'),
                style: TextStyle(
                  color: isDark ? AppColors.cream : AppColors.ink,
                  fontSize: HomeLayout.sectionType,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            LayoutBuilder(
              builder: (context, c) {
                final gap = 12.0;
                final cols = c.maxWidth >= 1100 ? 6 : 3;
                final w = (c.maxWidth - gap * (cols - 1)) / cols;
                return Wrap(
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final s in stats)
                      SizedBox(
                        width: w,
                        child: _StatTile(stat: s),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatefulWidget {
  const _StatTile({required this.stat});
  final _Stat stat;

  @override
  State<_StatTile> createState() => _StatTileState();
}

class _StatTileState extends State<_StatTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final s = widget.stat;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        decoration: BoxDecoration(
          color: isDark ? HomeV2Tokens.cardDark : const Color(0xFFF8F5F2),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: _hovered
                ? s.accent.withValues(alpha: 0.45)
                : (isDark ? const Color(0x22FFFFFF) : const Color(0xFFE8E2DC)),
          ),
          boxShadow: _hovered && !homeReduceMotion(context)
              ? [
                  BoxShadow(
                    color: s.accent.withValues(alpha: 0.18),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () => context.go(s.path),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(s.icon, color: s.accent, size: 20),
                  const SizedBox(height: 10),
                  HomeCountUp(
                    value: s.value,
                    style: TextStyle(
                      color: isDark ? AppColors.cream : AppColors.ink,
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      height: 1,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr(s.labelKey),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                          isDark ? AppColors.onSidebarMuted : AppColors.inkGray,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                      height: 1.25,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
