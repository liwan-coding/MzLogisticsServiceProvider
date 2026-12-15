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
    this.emptyHint,
  });

  final String label;
  final int value;
  final String path;
  final IconData icon;
  final Color accent;
  /// Saturated fill when count > 0 (mockup top row).
  final bool filled;
  /// Shown instead of a big zero when [value] == 0.
  final String? emptyHint;
}

/// 2×2 color bento — big numbers only when count > 0; zeros are quiet hints.
class OperationsBento extends StatelessWidget {
  const OperationsBento({super.key, required this.items});

  final List<OperationsBentoItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    // Non-zero cards first so Active trips (etc.) sit above quiet empty states.
    final ranked = [...items]
      ..sort((a, b) {
        final av = a.value > 0 ? 0 : 1;
        final bv = b.value > 0 ? 0 : 1;
        return av.compareTo(bv);
      });
    final show = ranked.take(4).toList();
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: show.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        mainAxisExtent: 104,
      ),
      itemBuilder: (context, i) => _BentoTile(item: show[i], emptyIndex: i),
    );
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({required this.item, this.emptyIndex = 0});

  final OperationsBentoItem item;
  final int emptyIndex;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasValue = item.value > 0;
    final filled = item.filled && hasValue;

    if (!hasValue) {
      return _EmptyTile(item: item, isDark: isDark, variant: emptyIndex);
    }

    // Emphasize non-filled live cards (e.g. Active trips) with depth + warm accent.
    final liveSoft = !filled && hasValue;
    final bg = filled
        ? item.accent
        : (isDark
            ? HomeV2Tokens.cardDarkElevated
            : (liveSoft
                ? Color.lerp(const Color(0xFFFFF1E0), item.accent, 0.18)!
                : const Color(0xFFFFF1E0)));
    final fg = filled ? AppColors.white : (isDark ? AppColors.cream : AppColors.ink);
    final mutedFg = filled
        ? AppColors.cream.withValues(alpha: 0.92)
        : (isDark ? AppColors.onSidebarMuted : const Color(0xFF5C534C));

    return HomePressScale(
      onTap: () => context.go(item.path),
      child: Semantics(
        button: true,
        label: '${item.label}: ${item.value}',
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(22),
              border: filled
                  ? null
                  : Border.all(
                      color: item.accent
                          .withValues(alpha: liveSoft ? 0.68 : 0.28),
                      width: liveSoft ? 1.9 : 1,
                    ),
              boxShadow: liveSoft
                  ? [
                      BoxShadow(
                        color: item.accent.withValues(alpha: 0.32),
                        blurRadius: 20,
                        offset: const Offset(0, 9),
                      ),
                    ]
                  : (filled
                      ? [
                          BoxShadow(
                            color: item.accent.withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 7),
                          ),
                        ]
                      : const []),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                children: [
                  Positioned(
                    right: -6,
                    bottom: -8,
                    child: Icon(
                      item.icon,
                      size: 64,
                      color: (filled ? AppColors.white : item.accent)
                          .withValues(alpha: 0.16),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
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
                            fontSize: 12.5,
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
        ),
      ),
    );
  }
}

class _EmptyTile extends StatelessWidget {
  const _EmptyTile({
    required this.item,
    required this.isDark,
    this.variant = 0,
  });

  final OperationsBentoItem item;
  final bool isDark;
  final int variant;

  @override
  Widget build(BuildContext context) {
    final hint = item.emptyHint ?? item.label;
    // Flat, quiet tiles — subtle warm-neutral differentiation; no View all when count is 0.
    final softBg = isDark
        ? Color.lerp(HomeV2Tokens.cardDark, const Color(0xFF8A8078), 0.06 + 0.02 * (variant % 3))!
        : Color.lerp(const Color(0xFFF6F3EF), const Color(0xFFEDE6DE), 0.15 + 0.2 * (variant % 3))!;
    final border = isDark
        ? const Color(0x33FFFFFF)
        : Color.lerp(const Color(0xFFE4DDD4), const Color(0xFFD9D0C6), 0.35 * (variant % 3))!;
    final iconColor = isDark ? AppColors.cream.withValues(alpha: 0.78) : const Color(0xFF5C534C);

    return HomePressScale(
      onTap: () => context.go(item.path),
      child: Semantics(
        button: true,
        label: hint,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: softBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: border, width: 1),
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              child: Row(
                children: [
                  DecoratedBox(
                    decoration: BoxDecoration(
                      color: isDark
                          ? const Color(0x22FFFFFF)
                          : const Color(0xFFE9E3DC),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: SizedBox(
                      width: 44,
                      height: 44,
                      child: Icon(
                        item.icon,
                        size: 24,
                        color: iconColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      hint,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isDark
                            ? AppColors.onSidebarMuted
                            : const Color(0xFF5A534C),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.25,
                      ),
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
