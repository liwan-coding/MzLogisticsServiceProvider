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
    this.badge,
    this.accent = AppColors.burgundy,
    this.large = false,
  });

  final String label;
  final int value;
  final String path;
  final IconData icon;
  final String? badge;
  final Color accent;
  final bool large;
}

/// Bento-style operations KPIs — large actionable tile + smaller grid. No fake trends.
class OperationsBento extends StatelessWidget {
  const OperationsBento({super.key, required this.items});

  final List<OperationsBentoItem> items;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final large = items.where((e) => e.large).toList();
    final small = items.where((e) => !e.large).toList();
    final hero = large.isNotEmpty ? large.first : items.first;
    final rest = large.isNotEmpty
        ? [...large.skip(1), ...small]
        : items.skip(1).toList();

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
        _BentoTile(item: hero, tall: true),
        if (rest.isNotEmpty) ...[
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 720 ? 4 : 2;
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: rest.length,
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: columns,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: columns >= 4 ? 1.55 : 1.35,
                ),
                itemBuilder: (context, index) =>
                    _BentoTile(item: rest[index], tall: false),
              );
            },
          ),
        ],
      ],
    );
  }
}

class _BentoTile extends StatelessWidget {
  const _BentoTile({required this.item, required this.tall});

  final OperationsBentoItem item;
  final bool tall;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Semantics(
      button: true,
      label: '${item.label}: ${item.value}',
      child: Material(
        color: isDark ? const Color(0xFF1E1819) : AppColors.white,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: () => context.go(item.path),
          borderRadius: BorderRadius.circular(16),
          child: Ink(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
              ),
              boxShadow: isDark ? null : AppColors.cardShadow,
            ),
            // Tall hero sits in an unbounded scroll Column — never use Spacer/
            // Expanded here (unbounded height → RenderFlex crash, blank Home).
            child: Padding(
              padding: EdgeInsets.all(tall ? 16 : 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: tall ? MainAxisSize.min : MainAxisSize.max,
                children: [
                  Row(
                    children: [
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: item.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: SizedBox(
                          width: tall ? 40 : 32,
                          height: tall ? 40 : 32,
                          child: Icon(
                            item.icon,
                            size: tall ? 22 : 18,
                            color: item.accent,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (item.badge != null && item.value > 0)
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.brandAmber,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            child: Text(
                              item.badge!,
                              style: const TextStyle(
                                color: AppColors.ink,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  SizedBox(height: tall ? 28 : 12),
                  if (!tall) const Spacer(),
                  HomeCountUp(
                    value: item.value,
                    style: TextStyle(
                      color: isDark ? AppColors.cream : AppColors.ink,
                      fontSize: tall ? 32 : 22,
                      fontWeight: FontWeight.w800,
                      height: 1.05,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: isDark
                          ? AppColors.onSidebarMuted
                          : AppColors.inkGray,
                      fontSize: tall ? 13.5 : 12,
                      fontWeight: FontWeight.w600,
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
