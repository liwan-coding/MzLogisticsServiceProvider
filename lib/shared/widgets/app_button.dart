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
    this.compact = false,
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
  /// Dense phone CTA — shorter padding, intrinsic width.
  final bool compact;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final shape = pill
        ? const StadiumBorder()
        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(10));
    final minSize = compact ? const Size(0, 36) : const Size(48, 44);
    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 14, vertical: 8)
        : const EdgeInsets.symmetric(horizontal: 18, vertical: 12);
    final child = loading
        ? SizedBox(
            width: compact ? 16 : 18,
            height: compact ? 16 : 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: amber ? AppColors.onAccent : AppColors.white,
            ),
          )
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(icon, size: compact ? 16 : 18),
                SizedBox(width: compact ? 6 : 8),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: compact ? 13 : null,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          );

    ButtonStyle styleFor({Color? background, Color? foreground}) {
      return (outlined
              ? OutlinedButton.styleFrom(
                  foregroundColor: foreground ?? AppColors.teal800,
                  minimumSize: minSize,
                  tapTargetSize: compact
                      ? MaterialTapTargetSize.shrinkWrap
                      : MaterialTapTargetSize.padded,
                  padding: padding,
                  shape: shape,
                )
              : FilledButton.styleFrom(
                  backgroundColor: background,
                  foregroundColor: foreground,
                  minimumSize: minSize,
                  tapTargetSize: compact
                      ? MaterialTapTargetSize.shrinkWrap
                      : MaterialTapTargetSize.padded,
                  padding: padding,
                  shape: shape,
                  shadowColor: Colors.transparent,
                ))
          as ButtonStyle;
    }

    final button = outlined
        ? OutlinedButton(
            onPressed: loading ? null : onPressed,
            style: styleFor(),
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
                  style: styleFor(
                    background: Colors.transparent,
                    foreground: AppColors.onAccent,
                  ),
                  child: child,
                ),
              )
            : FilledButton(
                onPressed: loading ? null : onPressed,
                style: styleFor(
                  background: AppColors.teal,
                  foreground: AppColors.white,
                ),
                child: child,
              );

    if (!expanded) {
      return button;
    }
    return SizedBox(width: double.infinity, child: button);
  }
}
