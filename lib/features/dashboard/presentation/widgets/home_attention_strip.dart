import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

class HomeAttentionStrip extends StatelessWidget {
  const HomeAttentionStrip({super.key, required this.snapshot});

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final chips = <_Chip>[
      if (snapshot.tripsUnassigned > 0)
        _Chip(
          context.tr('dashboard.tripsUnassigned'),
          snapshot.tripsUnassigned,
          '/trips',
        ),
      if (snapshot.jobsPendingDispatch > 0)
        _Chip(
          context.tr('dashboard.jobsPendingDispatch'),
          snapshot.jobsPendingDispatch,
          '/jobs',
        ),
      if (snapshot.quotationsPending > 0)
        _Chip(
          context.tr('dashboard.pendingQuotations'),
          snapshot.quotationsPending,
          '/quotations',
        ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('dashboard.attention'),
          style: TextStyle(
            color: isDark ? AppColors.cream : AppColors.ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        if (chips.isEmpty)
          DecoratedBox(
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF14241A)
                  : HomeV2Tokens.success.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: HomeV2Tokens.success.withValues(alpha: 0.45),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(Icons.verified_rounded,
                      color: HomeV2Tokens.success, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      context.tr('dashboard.allClear'),
                      style: TextStyle(
                        color: isDark
                            ? const Color(0xFF86EFAC)
                            : const Color(0xFF166534),
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < chips.length; i++) ...[
                  if (i > 0) const SizedBox(width: 8),
                  HomePressScale(
                    onTap: () => context.go(chips[i].path),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 44),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              HomeV2Tokens.amber.withValues(alpha: 0.25),
                              HomeV2Tokens.orange.withValues(alpha: 0.18),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: HomeV2Tokens.amber.withValues(alpha: 0.7),
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                chips[i].label,
                                style: const TextStyle(
                                  color: HomeV2Tokens.crimsonDeep,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              const SizedBox(width: 8),
                              HomeCountUp(
                                value: chips[i].value,
                                style: const TextStyle(
                                  color: HomeV2Tokens.crimson,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

class _Chip {
  const _Chip(this.label, this.value, this.path);
  final String label;
  final int value;
  final String path;
}
