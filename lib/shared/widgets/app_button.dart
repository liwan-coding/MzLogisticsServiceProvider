import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.expanded = false,
    this.amber = false,
    this.outlined = false,
    this.pill = false,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expanded;
  final bool amber;
  final bool outlined;
  /// Fully stadium / pill ends (circular radius).
  final bool pill;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final radius = pill ? const StadiumBorder() : null;
    final child = loading
        ? SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: amber ? AppColors.onAccent : AppColors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                _ButtonIcon(icon: icon!),
                const SizedBox(width: 8),
              ],
              Text(label),
            ],
          );

    final button = outlined
        ? OutlinedButton(
            onPressed: loading ? null : onPressed,
            style: radius == null
                ? null
                : OutlinedButton.styleFrom(shape: radius),
            child: child,
          )
        : amber
            ? DecoratedBox(
                decoration: BoxDecoration(
                  color: AppColors.coral,
                  borderRadius: BorderRadius.circular(pill ? 999 : 10),
                ),
                child: FilledButton(
                  onPressed: loading ? null : onPressed,
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    foregroundColor: AppColors.onAccent,
                    shadowColor: Colors.transparent,
                    shape: radius ??
                        RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                  ),
                  child: child,
                ),
              )
            : FilledButton(
                onPressed: loading ? null : onPressed,
                style: radius == null
                    ? null
                    : FilledButton.styleFrom(shape: radius),
                child: child,
              );

    if (!expanded) {
      return button;
    }
    return SizedBox(width: double.infinity, child: button);
  }
}

class _ButtonIcon extends StatelessWidget {
  const _ButtonIcon({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final glyph = Icon(icon, size: 18);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final mirror = rtl &&
        (icon == Icons.arrow_back ||
            icon == Icons.arrow_forward ||
            icon == Icons.arrow_outward_rounded);
    if (!mirror) {
      return glyph;
    }
    return Transform.flip(flipX: true, child: glyph);
  }
}
