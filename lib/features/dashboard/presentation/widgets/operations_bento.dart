import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/theme/app_colors.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

class OperationsBentoItem {
  const OperationsBentoItem({
    required this.label,
    required this.value,
    required this.path,
    required this.icon,
    required this.accent,
    this.filled = false,
  });

  final String label;
  final int value;
  final String path;
  final IconData icon;
  final Color accent;
  /// Saturated fill (mockup top row) vs cream card with tint.
  final bool filled;
}

/// Mockup 2×2 color bento — real KPIs only (no km/fuel/on-time fakes).
class OperationsBento extends StatelessWidget {
  const OperationsBento({super.key, required this.items});

  final List<OperationsBentoItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final show = items.take(4).toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: show.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 112,
      ),
      itemBuilder: (context, i) => _BentoTile(item: show[i]),
    );
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({required this.item});

  final OperationsBentoItem item;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filled = item.filled;
    final bg = filled
        ? item.accent
        : (isDark ? HomeV2Tokens.cardDarkElevated : const Color(0xFFFFF7ED));
    final fg = filled
        ? AppColors.white
        : (isDark ? AppColors.cream : AppColors.ink);
    final mutedFg = filled
        ? AppColors.cream.withValues(alpha: 0.9)
        : (isDark ? AppColors.onSidebarMuted : AppColors.inkGray);

    return HomePressScale(
      onTap: () => context.go(item.path),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [
            BoxShadow(
              color: item.accent.withValues(alpha: filled ? 0.35 : 0.12),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: Stack(
            children: [
              Positioned(
                right: -8,
                bottom: -10,
                child: Icon(
                  item.icon,
                  size: 72,
                  color: (filled ? AppColors.white : item.accent)
                      .withValues(alpha: 0.18),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: mutedFg,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: HomeCountUp(
                            value: item.value,
                            style: TextStyle(
                              color: fg,
                              fontSize: 28,
                              fontWeight: FontWeight.w900,
                              height: 1,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: mutedFg,
                          size: 22,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
