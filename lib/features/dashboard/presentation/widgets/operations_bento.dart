import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import 'home_section_stagger.dart';

class OperationsBentoItem {
  const OperationsBentoItem({
    required this.label,
    required this.value,
    required this.path,
    required this.icon,
    this.accent = AppColors.burgundy,
  });

  final String label;
  final int value;
  final String path;
  final IconData icon;
  final Color accent;
}

/// Compact 2-column operations grid — 88px cards; zeros muted.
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
          itemBuilder: (context, index) => _OpsTile(item: items[index]),
        ),
      ],
    );
  }
}

class _OpsTile extends StatelessWidget {
  const _OpsTile({required this.item});

  final OperationsBentoItem item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final muted = item.value == 0;
    final fg = muted
        ? (isDark ? AppColors.onSidebarMuted : AppColors.muted)
        : (isDark ? AppColors.cream : AppColors.ink);

    return HomePressScale(
      onTap: () => context.go(item.path),
      child: Semantics(
        button: true,
        label: '${item.label}: ${item.value}',
        child: Opacity(
          opacity: muted ? 0.55 : 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF1E1819) : AppColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
              ),
              boxShadow: isDark ? null : AppColors.cardShadow,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: item.accent.withValues(alpha: muted ? 0.08 : 0.12),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(item.icon, size: 18, color: item.accent),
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
                            color: fg,
                            fontSize: 20,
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
                            height: 1.2,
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
      ),
    );
  }
}
