import 'package:flutter/material.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';

/// Compact Home header: greeting + updated line (no chip tabs / action tiles).
class HomeCompactHeader extends StatelessWidget {
  const HomeCompactHeader({
    super.key,
    required this.greeting,
    required this.subtitle,
    this.updatedLabel,
    required this.onRefresh,
  });

  final String greeting;
  final String subtitle;
  final String? updatedLabel;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardColor = isDark ? const Color(0xFF1E1819) : AppColors.cream;
    final titleColor = isDark ? AppColors.cream : AppColors.ink;
    final muted = isDark ? AppColors.onSidebarMuted : AppColors.inkGray;

    return Semantics(
      header: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
          ),
          boxShadow: isDark ? null : AppColors.cardShadow,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: muted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      greeting,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.2,
                        letterSpacing: -0.3,
                      ),
                    ),
                    if (updatedLabel != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        updatedLabel!,
                        style: TextStyle(
                          color: muted,
                          fontSize: 11.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Tooltip(
                message: context.tr('common.refresh'),
                child: Material(
                  color: isDark ? const Color(0xFF2A1C1F) : AppColors.surface,
                  shape: CircleBorder(
                    side: BorderSide(
                      color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onRefresh,
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(
                        Icons.refresh_rounded,
                        size: 18,
                        color: isDark ? AppColors.cream : AppColors.burgundyDeep,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
