import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/page_visuals.dart';
import 'phone_list.dart';

class MetricCard extends StatelessWidget {
  const MetricCard({
    super.key,
    required this.label,
    required this.value,
    this.icon,
    this.tone = IconTone.teal,
    this.hint,
    this.onTap,
    this.compact = false,
    /// Content-sized chip (no stretch). Used by Dispatch KPI strip.
    this.tight = false,
  });

  final String label;
  final String value;
  final IconData? icon;
  final IconTone tone;
  final String? hint;
  final VoidCallback? onTap;
  final bool compact;
  final bool tight;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final phone = isPhoneLayout(context);
    final dense = compact || phone || tight;

    if (tight) {
      return _tightCard(rtl: rtl);
    }

    final body = ConstrainedBox(
      constraints: BoxConstraints(minHeight: dense ? 72 : 132),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          dense ? 12 : 18,
          dense ? 10 : 16,
          dense ? 12 : 16,
          dense ? 10 : 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: dense ? 24 : 40,
                    height: dense ? 24 : 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: tone.background,
                      borderRadius: BorderRadius.circular(
                        dense ? AppColors.controlRadius : 12,
                      ),
                    ),
                    child: Icon(
                      icon,
                      size: dense ? 13 : 20,
                      color: tone.foreground,
                    ),
                  ),
                  SizedBox(width: dense ? 8 : 10),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: dense ? 1 : 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: dense ? 11.5 : 15,
                      height: 1.25,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: dense ? 6 : 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: dense ? 20 : 26,
                  fontWeight: FontWeight.w700,
                  height: 1.1,
                  letterSpacing: rtl ? 0 : -0.3,
                  color: AppColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (hint != null && hint!.isNotEmpty) ...[
              SizedBox(height: dense ? 4 : 8),
              Text(
                hint!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: dense ? 11 : 13,
                  height: 1.3,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        dense ? AppColors.controlRadius : AppColors.radius,
      ),
      side: BorderSide(
        color: dense
            ? tone.foreground.withValues(alpha: 0.18)
            : AppColors.border,
      ),
    );

    return Material(
      color: Color.alphaBlend(
        tone.background.withValues(alpha: dense ? 0.5 : 0.72),
        AppColors.white,
      ),
      elevation: 0,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? body
          : InkWell(onTap: onTap, customBorder: shape, child: body),
    );
  }

  Widget _tightCard({required bool rtl}) {
    // Mid-size compact chip: denser than full MetricCard, larger than micro strip.
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: tone.foreground.withValues(alpha: 0.16)),
    );
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 148, minHeight: 64),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Container(
                width: 28,
                height: 28,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: tone.background,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Icon(icon, size: 15, color: tone.foreground),
              ),
              const SizedBox(width: 10),
            ],
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: const TextStyle(
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                    fontSize: 12.5,
                    height: 1.2,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  value,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                    letterSpacing: rtl ? 0 : -0.25,
                    color: AppColors.ink,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );

    return Material(
      color: Color.alphaBlend(
        tone.background.withValues(alpha: 0.55),
        AppColors.white,
      ),
      elevation: 0,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? body
          : InkWell(onTap: onTap, customBorder: shape, child: body),
    );
  }
}
