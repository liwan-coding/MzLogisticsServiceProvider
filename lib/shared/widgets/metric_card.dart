import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/page_visuals.dart';
import 'icon_well.dart';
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
      constraints: BoxConstraints(minHeight: phone ? 96 : 132),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              phone ? 14 : 18,
              phone ? 12 : 16,
              phone ? 12 : 16,
              phone ? 10 : 14,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (icon != null) ...[
                      IconWell(
                        icon: icon!,
                        tone: tone,
                        size: phone ? IconWellSize.sm : IconWellSize.md,
                      ),
                      SizedBox(width: phone ? 8 : 10),
                    ],
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.ink,
                          fontWeight: FontWeight.w600,
                          fontSize: phone ? 13 : 15,
                          height: 1.3,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: phone ? 10 : 14),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    maxLines: 1,
                    style: TextStyle(
                      fontSize: phone ? 22 : 26,
                      fontWeight: FontWeight.w700,
                      height: 1.15,
                      letterSpacing: rtl ? 0 : -0.3,
                      color: AppColors.ink,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                if (hint != null && hint!.isNotEmpty) ...[
                  SizedBox(height: phone ? 4 : 8),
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
          PositionedDirectional(
            start: 0,
            top: 0,
            bottom: 0,
            width: phone ? 3 : 4,
            child: ColoredBox(color: tone.foreground),
          ),
        ],
      ),
    );

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      color: Color.alphaBlend(
        tone.background.withValues(alpha: 0.72),
        AppColors.white,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(phone ? 14 : AppColors.radius),
        side: const BorderSide(color: AppColors.border),
      ),
      child: onTap == null ? body : InkWell(onTap: onTap, child: body),
    );
  }
}
