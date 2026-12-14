import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_section_stagger.dart';

/// Amber chips for live attention counts; green "All clear" when none.
class HomeAttentionStrip extends StatelessWidget {
  const HomeAttentionStrip({super.key, required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final chips = <_AttentionChipData>[
      if (snapshot.tripsUnassigned > 0)
        _AttentionChipData(
          label: context.tr('dashboard.tripsUnassigned'),
          value: snapshot.tripsUnassigned,
          path: '/trips',
        ),
      if (snapshot.jobsPendingDispatch > 0)
        _AttentionChipData(
          label: context.tr('dashboard.jobsPendingDispatch'),
          value: snapshot.jobsPendingDispatch,
          path: '/jobs',
        ),
      if (snapshot.quotationsPending > 0)
        _AttentionChipData(
          label: context.tr('dashboard.pendingQuotations'),
          value: snapshot.quotationsPending,
          path: '/quotations',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('dashboard.attention'),
          style: TextStyle(
            color: Theme.of(context).brightness == Brightness.dark
                ? AppColors.cream
                : AppColors.ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (chips.isEmpty)
          const _AllClearBanner()
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  _AmberChip(data: chips[i]),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _AttentionChipData {
  const _AttentionChipData({
    required this.label,
    required this.value,
    required this.path,
  });

  final String label;
  final int value;
  final String path;
}

class _AmberChip extends StatelessWidget {
  const _AmberChip({required this.data});

  final _AttentionChipData data;

  @override
  Widget build(BuildContext context) {
    return HomePressScale(
      onTap: () => context.go(data.path),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 44),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppColors.brandAmberSoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: AppColors.brandAmber.withValues(alpha: 0.55),
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  data.label,
                  style: const TextStyle(
                    color: AppColors.burgundyDeep,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 8),
                HomeCountUp(
                  value: data.value,
                  style: const TextStyle(
                    color: AppColors.burgundy,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AllClearBanner extends StatelessWidget {
  const _AllClearBanner();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1A2A1E)
            : const Color(0xFFE8F5EC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark
              ? const Color(0x334ADE80)
              : const Color(0xFF86EFAC),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Icon(
              Icons.check_circle_rounded,
              size: 20,
              color: isDark ? const Color(0xFF86EFAC) : const Color(0xFF15803D),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                context.tr('dashboard.allClear'),
                style: TextStyle(
                  color: isDark
                      ? const Color(0xFF86EFAC)
                      : const Color(0xFF166534),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
