import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';

class FilterChipSpec {
  const FilterChipSpec({
    required this.id,
    required this.label,
    this.count,
    this.selected = false,
    this.onTap,
    this.leading,
  });

  final String id;
  final String label;
  final int? count;
  final bool selected;
  final VoidCallback? onTap;
  final Widget? leading;
}

/// Horizontal scroll chip bar with trailing fade hint.
class FilterChipBar extends StatelessWidget {
  const FilterChipBar({
    super.key,
    required this.chips,
    /// Start padding stays 16; end gets room for the fade.
    this.padding = const EdgeInsetsDirectional.only(start: 16, end: 8),
  });

  final List<FilterChipSpec> chips;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fadeColor = isDark ? const Color(0xFF121014) : AppColors.surface;

    return SizedBox(
      height: 40,
      child: Stack(
        children: [
          ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: padding,
            itemCount: chips.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, i) => _Chip(spec: chips[i]),
          ),
          PositionedDirectional(
            top: 0,
            bottom: 0,
            end: 0,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: AlignmentDirectional.centerStart,
                    end: AlignmentDirectional.centerEnd,
                    colors: [
                      fadeColor.withValues(alpha: 0),
                      fadeColor.withValues(alpha: 0.85),
                      fadeColor,
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
                child: const SizedBox(width: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.spec});
  final FilterChipSpec spec;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final selected = spec.selected;
    final bg = selected
        ? HomeV2Tokens.brand
        : (isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white);
    final fg = selected
        ? AppColors.white
        : (isDark ? AppColors.cream : AppColors.ink);
    final border = selected
        ? Colors.transparent
        : (isDark ? const Color(0x33FFFFFF) : const Color(0xFFE5E0DA));

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        onTap: spec.onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: border),
            boxShadow: selected || isDark
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x0C0F172A),
                      blurRadius: 8,
                      offset: Offset(0, 2),
                    ),
                  ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (spec.leading != null) ...[
                spec.leading!,
                const SizedBox(width: 6),
              ],
              Text(
                spec.label,
                style: TextStyle(
                  color: fg,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
              if (spec.count != null) ...[
                const SizedBox(width: 6),
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.22)
                        : HomeV2Tokens.brand.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    child: Text(
                      '${spec.count}',
                      style: TextStyle(
                        color: selected ? AppColors.white : HomeV2Tokens.brand,
                        fontWeight: FontWeight.w800,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
