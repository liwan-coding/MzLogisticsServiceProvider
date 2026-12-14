import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

class OperationsBentoItem {
  const OperationsBentoItem({
    required this.label,
    required this.value,
    required this.path,
    required this.icon,
    this.accent = HomeV2Tokens.brand,
  });

  final String label;
  final int value;
  final String path;
  final IconData icon;
  final Color accent;
}

/// Color bento — saturated accent wells; zeros muted; 88px tiles.
class OperationsBento extends StatelessWidget {
  const OperationsBento({super.key, required this.items});

  final List<OperationsBentoItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          context.tr('dashboard.operations'),
          style: TextStyle(
            color: isDark ? AppColors.cream : AppColors.ink,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 88,
          ),
          itemBuilder: (context, index) => _ColorTile(item: items[index]),
        ),
      ],
    );
  }
}

class _ColorTile extends StatelessWidget {
  const _ColorTile({required this.item});

  final OperationsBentoItem item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = item.value == 0;
    final fill = isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white;

    return HomePressScale(
      onTap: () => context.go(item.path),
      child: Opacity(
        opacity: muted ? 0.5 : 1,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: muted
                  ? (isDark ? const Color(0x22FFFFFF) : AppColors.border)
                  : item.accent.withValues(alpha: 0.35),
            ),
            gradient: muted
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      item.accent.withValues(alpha: isDark ? 0.22 : 0.10),
                      fill,
                    ],
                  ),
            boxShadow: HomeV2Tokens.softShadow(isDark),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
            child: Row(
              children: [
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: item.accent.withValues(alpha: isDark ? 0.28 : 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: SizedBox(
                    width: 40,
                    height: 40,
                    child: Icon(item.icon, size: 20, color: item.accent),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      HomeCountUp(
                        value: item.value,
                        style: TextStyle(
                          color: isDark ? AppColors.cream : AppColors.ink,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          height: 1.05,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        item.label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDark
                              ? AppColors.onSidebarMuted
                              : AppColors.inkGray,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          height: 1.15,
                        ),
                      ),
                    ],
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
