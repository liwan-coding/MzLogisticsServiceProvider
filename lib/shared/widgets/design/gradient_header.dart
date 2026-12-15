import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';

/// Red→orange gradient page header with rounded bottom (Home hero language).
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.title,
    required this.countLabel,
    required this.description,
    this.search,
    this.trailing,
    this.bottomRadius = 28,
  });

  final String title;
  final String countLabel;
  final String description;
  final Widget? search;
  final Widget? trailing;
  final double bottomRadius;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: HomeV2Tokens.meshHero,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(bottomRadius),
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(20, top + 16, 20, 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (trailing != null)
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: trailing!,
              ),
            Text(
              title,
              style: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.92),
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              countLabel,
              style: const TextStyle(
                color: AppColors.white,
                fontSize: 34,
                fontWeight: FontWeight.w900,
                height: 1.1,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              description,
              style: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.82),
                fontSize: 14,
                fontWeight: FontWeight.w500,
                height: 1.35,
              ),
            ),
            if (search != null) ...[
              const SizedBox(height: 16),
              search!,
            ],
          ],
        ),
      ),
    );
  }
}

/// White rounded search field for [GradientHeader].
class GradientSearchField extends StatelessWidget {
  const GradientSearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.controller,
  });

  final String hint;
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: isDark ? HomeV2Tokens.cardDarkElevated : AppColors.white,
      borderRadius: BorderRadius.circular(999),
      elevation: 0,
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: TextStyle(
          color: isDark ? AppColors.cream : AppColors.ink,
          fontWeight: FontWeight.w600,
          fontSize: 15,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
            fontWeight: FontWeight.w500,
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}
