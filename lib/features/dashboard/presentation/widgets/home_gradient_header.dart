import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/l10n/locale_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/providers/session_provider.dart';
import '../../../../shared/widgets/icon_well.dart';

/// Warm burgundy→amber home header: chrome + white greeting; 24px bottom curve.
class HomeGradientHeader extends ConsumerWidget {
  const HomeGradientHeader({
    super.key,
    required this.greeting,
    this.updatedLabel,
    required this.onRefresh,
    this.overlap = 24,
  });

  final String greeting;
  final String? updatedLabel;
  final VoidCallback onRefresh;
  /// Bottom curve radius; next card should pull up by this amount.
  final double overlap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final top = MediaQuery.paddingOf(context).top;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: AppColors.headerWarmGradient,
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(overlap),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, top + 8, 16, 16 + overlap * 0.35),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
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
                  const Spacer(),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      color: AppColors.cream,
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                    ),
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      child: BrandMark(size: 26, wordmark: true),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Text(
                greeting,
                style: const TextStyle(
                  color: AppColors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  height: 1.2,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      updatedLabel ?? context.tr('dashboard.subtitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.cream.withValues(alpha: 0.9),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Material(
                    color: AppColors.cream.withValues(alpha: 0.18),
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: onRefresh,
                      child: const SizedBox(
                        width: 44,
                        height: 44,
                        child: Icon(
                          Icons.refresh_rounded,
                          color: AppColors.cream,
                          size: 22,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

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
        color: AppColors.cream,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(icon, size: 20, color: AppColors.burgundyDeep),
          ),
        ),
      ),
    );
  }
}
