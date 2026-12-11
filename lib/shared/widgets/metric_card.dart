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
  });

  final String label;
  final String value;
  final IconData? icon;
  final IconTone tone;
  final String? hint;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final phone = isPhoneLayout(context);
    final body = ConstrainedBox(
      constraints: BoxConstraints(minHeight: phone ? 88 : 132),
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          phone ? 16 : 18,
          phone ? 14 : 16,
          phone ? 16 : 16,
          phone ? 14 : 14,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (icon != null) ...[
                  Container(
                    width: phone ? 28 : 40,
                    height: phone ? 28 : 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: tone.background,
                      borderRadius: BorderRadius.circular(
                        phone ? AppColors.controlRadius : 12,
                      ),
                    ),
                    child: Icon(
                      icon,
                      size: phone ? 15 : 20,
                      color: tone.foreground,
                    ),
                  ),
                  SizedBox(width: phone ? 10 : 10),
                ],
                Expanded(
                  child: Text(
                    label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.ink,
                      fontWeight: FontWeight.w600,
                      fontSize: phone ? 12.5 : 15,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: phone ? 12 : 14),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                maxLines: 1,
                style: TextStyle(
                  fontSize: phone ? 24 : 26,
                  fontWeight: FontWeight.w700,
                  height: 1.15,
                  letterSpacing: rtl ? 0 : -0.3,
                  color: AppColors.ink,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            if (hint != null && hint!.isNotEmpty) ...[
              SizedBox(height: phone ? 6 : 8),
              Text(
                hint!,
                maxLines: phone ? 1 : 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: AppColors.muted,
                  fontSize: phone ? 11.5 : 13,
                  height: 1.35,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(
        phone ? AppColors.controlRadius : AppColors.radius,
      ),
      side: BorderSide(
        color: phone
            ? tone.foreground.withValues(alpha: 0.18)
            : AppColors.border,
      ),
    );

    return Material(
      color: Color.alphaBlend(
        tone.background.withValues(alpha: phone ? 0.55 : 0.72),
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
