import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_v2_tokens.dart';

/// Soft “All clear” encouragement — light, positive, not a heavy status box.
class HomeAllClearParcel extends StatelessWidget {
  const HomeAllClearParcel({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: isDark ? HomeV2Tokens.cardDark : const Color(0xFFFFF8F1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark
              ? const Color(0x33FFFFFF)
              : const Color(0xFFE8DFD4),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('dashboard.allClearTitle'),
                    style: TextStyle(
                      color: isDark ? AppColors.cream : AppColors.ink,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    context.tr('dashboard.allClearBody'),
                    style: TextStyle(
                      color: isDark
                          ? AppColors.onSidebarMuted
                          : AppColors.inkGray,
                      fontSize: 13,
                      height: 1.35,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isDark
                    ? HomeV2Tokens.success.withValues(alpha: 0.18)
                    : const Color(0xFFE8F6EC),
              ),
              child: const SizedBox(
                width: 52,
                height: 52,
                child: Icon(
                  Icons.check_rounded,
                  size: 28,
                  color: HomeV2Tokens.success,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
