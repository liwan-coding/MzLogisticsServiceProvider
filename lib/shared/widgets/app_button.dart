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
    this.pill = true,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool loading;
  final bool expanded;
  final bool amber;
  final bool outlined;
  /// Fully stadium / pill ends (circular radius). Defaults on for primary CTAs.
  final bool pill;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final shape = pill
        ? const StadiumBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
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
            style: OutlinedButton.styleFrom(shape: shape),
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
                    shape: shape,
                  ),
                  child: child,
                ),
              )
            : FilledButton(
                onPressed: loading ? null : onPressed,
                style: FilledButton.styleFrom(shape: shape),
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
    return Icon(icon, size: 18);
  }
}
