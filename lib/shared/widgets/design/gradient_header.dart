import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/l10n/locale_controller.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/breakpoints.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import '../../../shared/providers/session_provider.dart';
import '../icon_well.dart';

/// Floating phone nav metrics (mirrors app shell liquid-glass bar).
abstract final class FloatingNavMetrics {
  static const double barHeight = 58;
  static const double bottomGap = 10;

  /// List bottom inset: safe area + nav + 24.
  static double contentBottomPadding(BuildContext context) {
    final safe = MediaQuery.viewPaddingOf(context).bottom;
    final mobile = MediaQuery.sizeOf(context).width < Breakpoints.compact;
    if (!mobile) return safe + 24;
    return safe + barHeight + bottomGap + 24;
  }
}

/// Top chrome row for seamless gradient headers.
/// LTR: logo at start, bell+language at end. RTL mirrors via Directionality.
class GradientHeaderChrome extends ConsumerWidget {
  const GradientHeaderChrome({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    return Row(
      children: [
        // Light wordmark on gradient — no container (matches Home onDark mark).
        const BrandMark(size: 26, wordmark: true, onDark: true),
        const Spacer(),
        if (!session.isAccountRestricted)
          _ChromeIcon(
            tooltip: context.tr('nav.notifications'),
            icon: Icons.notifications_outlined,
            onPressed: () => context.go('/notifications'),
          ),
        if (!session.isAccountRestricted) const SizedBox(width: 8),
        _ChromeIcon(
          tooltip: context.tr('nav.language'),
          icon: Icons.language,
          onPressed: () =>
              ref.read(localeControllerProvider.notifier).toggle(),
        ),
      ],
    );
  }
}

/// Translucent white circle action — same as Home mesh hero `_RoundAction`.
class _ChromeIcon extends StatelessWidget {
  const _ChromeIcon({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white.withValues(alpha: 0.22),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(icon, color: AppColors.cream, size: 20),
          ),
        ),
      ),
    );
  }
}

/// Static (non-sliver) gradient header — still seamless under status bar.
class GradientHeader extends StatelessWidget {
  const GradientHeader({
    super.key,
    required this.title,
    required this.countLabel,
    required this.description,
    this.search,
    this.chrome,
    this.bottomRadius = 28,
  });

  final String title;
  final String countLabel;
  final String description;
  final Widget? search;
  final Widget? chrome;
  final double bottomRadius;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: HomeV2Tokens.meshHero,
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(bottomRadius),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(20, top + 8, 20, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (chrome != null) ...[
                chrome!,
                const SizedBox(height: 14),
              ],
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
      ),
    );
  }
}

/// Collapsing seamless gradient header (chrome + count shrink; search pinned).
class GradientHeaderSliver extends StatelessWidget {
  const GradientHeaderSliver({
    super.key,
    required this.title,
    required this.countLabel,
    required this.description,
    required this.search,
    this.chrome,
    this.bottomRadius = 28,
  });

  final String title;
  final String countLabel;
  final String description;
  final Widget search;
  final Widget? chrome;
  final double bottomRadius;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return SliverPersistentHeader(
      pinned: true,
      delegate: _GradientHeaderDelegate(
        topInset: top,
        title: title,
        countLabel: countLabel,
        description: description,
        search: search,
        chrome: chrome ?? const SizedBox.shrink(),
        bottomRadius: bottomRadius,
      ),
    );
  }
}

class _GradientHeaderDelegate extends SliverPersistentHeaderDelegate {
  _GradientHeaderDelegate({
    required this.topInset,
    required this.title,
    required this.countLabel,
    required this.description,
    required this.search,
    required this.chrome,
    required this.bottomRadius,
  });

  final double topInset;
  final String title;
  final String countLabel;
  final String description;
  final Widget search;
  final Widget chrome;
  final double bottomRadius;

  static const double _chromeH = 40;
  static const double _searchH = 48;
  static const double _padX = 20;
  static const double _padBottom = 14;
  static const double _padTopExtra = 8;

  /// Collapsed: chrome + compact titles + search — with slack so text metrics
  /// never overflow (was short by ~9px → yellow/black stripe).
  @override
  double get minExtent =>
      topInset +
      _padTopExtra +
      _chromeH +
      8 + // gap under chrome
      16 + // "Trips" line
      4 +
      24 + // count line
      10 + // gap above search
      _searchH +
      _padBottom;

  @override
  double get maxExtent =>
      topInset +
      _padTopExtra +
      _chromeH +
      14 +
      18 + // title
      4 +
      40 + // big count
      8 +
      44 + // description (2 lines)
      16 +
      _searchH +
      _padBottom;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final range = math.max(maxExtent - minExtent, 1.0);
    final t = (shrinkOffset / range).clamp(0.0, 1.0);
    final countSize = lerpDouble(34, 20, t)!;
    final titleSize = lerpDouble(15, 12, t)!;
    final descFactor = (1.0 - t * 1.25).clamp(0.0, 1.0);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: ClipRect(
        child: SizedBox.expand(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: HomeV2Tokens.meshHero,
              borderRadius: BorderRadius.vertical(
                bottom: Radius.circular(bottomRadius),
              ),
              boxShadow: t > 0.4
                  ? const [
                      BoxShadow(
                        color: Color(0x22000000),
                        blurRadius: 12,
                        offset: Offset(0, 4),
                      ),
                    ]
                  : null,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                _padX,
                topInset + _padTopExtra,
                _padX,
                _padBottom,
              ),
              child: Stack(
                children: [
                  // Titles collapse upward; search stays pinned to bottom.
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    bottom: _searchH + 10,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: _chromeH,
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: chrome,
                          ),
                        ),
                        SizedBox(height: lerpDouble(14, 8, t)),
                        Text(
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.cream.withValues(alpha: 0.92),
                            fontSize: titleSize,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                        SizedBox(height: lerpDouble(4, 2, t)),
                        Text(
                          countLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: AppColors.white,
                            fontSize: countSize,
                            fontWeight: FontWeight.w900,
                            height: 1.1,
                          ),
                        ),
                        // Collapse height (not just opacity) so layout shrinks.
                        ClipRect(
                          child: Align(
                            alignment: Alignment.topCenter,
                            heightFactor: descFactor,
                            child: Opacity(
                              opacity: descFactor,
                              child: Padding(
                                padding: EdgeInsets.only(
                                  top: lerpDouble(8, 0, t)!,
                                ),
                                child: Text(
                                  description,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: AppColors.cream
                                        .withValues(alpha: 0.82),
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    height: _searchH,
                    child: search,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _GradientHeaderDelegate oldDelegate) {
    return topInset != oldDelegate.topInset ||
        title != oldDelegate.title ||
        countLabel != oldDelegate.countLabel ||
        description != oldDelegate.description ||
        bottomRadius != oldDelegate.bottomRadius;
  }
}

/// Local alias so the class name stays clear in diffs.
typedef SpersistentHeaderDelegateFix = SpersistentHeaderDelegate;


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
      child: SizedBox(
        height: 48,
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
              vertical: 12,
            ),
          ),
        ),
      ),
    );
  }
}
