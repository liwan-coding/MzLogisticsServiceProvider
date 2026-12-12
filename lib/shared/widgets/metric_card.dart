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

  /// Accent for left bar + icon well — MoveX burgundy/amber + functional colors.
  Color get _accent {
    return switch (tone) {
      IconTone.teal => AppColors.burgundy,
      IconTone.coral => AppColors.brandAmberDeep,
      IconTone.info => AppColors.info,
      IconTone.success => AppColors.success,
      IconTone.warning => AppColors.brandAmberDeep,
      IconTone.danger => AppColors.burgundyDeep,
      IconTone.muted => AppColors.burgundy,
    };
  }

  Color get _accentSoft {
    return switch (tone) {
      IconTone.teal => AppColors.burgundySoft,
      IconTone.coral => AppColors.brandAmberSoft,
      IconTone.info => AppColors.infoSoft,
      IconTone.success => AppColors.successSoft,
      IconTone.warning => AppColors.brandAmberSoft,
      IconTone.danger => AppColors.burgundySoft,
      IconTone.muted => AppColors.burgundySoft,
    };
  }

  @override
  Widget build(BuildContext context) {
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final phone = isPhoneLayout(context);
    final dense = compact || phone || tight;

    if (tight) {
      return _tightCard(rtl: rtl);
    }

    final radius = 14.0;
    final accent = _accent;
    final soft = _accentSoft;

    final body = ConstrainedBox(
      constraints: BoxConstraints(minHeight: dense ? 84 : 112),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3.5, color: accent),
            Expanded(
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  dense ? 12 : 16,
                  dense ? 12 : 14,
                  dense ? 12 : 16,
                  dense ? 12 : 14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            label,
                            maxLines: dense ? 2 : 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.muted,
                              fontWeight: FontWeight.w500,
                              fontSize: dense ? 12.5 : 13.5,
                              height: 1.25,
                            ),
                          ),
                        ),
                        if (icon != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            width: dense ? 32 : 38,
                            height: dense ? 32 : 38,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: soft,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              icon,
                              size: dense ? 16 : 19,
                              color: accent,
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: dense ? 8 : 12),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        value,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: dense ? 22 : 26,
                          fontWeight: FontWeight.w700,
                          height: 1.1,
                          letterSpacing: rtl ? 0 : -0.3,
                          color: AppColors.ink,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                    if (hint != null && hint!.isNotEmpty) ...[
                      SizedBox(height: dense ? 4 : 6),
                      Text(
                        hint!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.muted,
                          fontSize: dense ? 11 : 12.5,
                          height: 1.3,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );

    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radius),
    );

    return Material(
      color: AppColors.white,
      elevation: 2,
      shadowColor: AppColors.cardShadowColor,
      surfaceTintColor: Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? body
          : InkWell(onTap: onTap, customBorder: shape, child: body),
    );
  }

  Widget _tightCard({required bool rtl}) {
    // Mid-size compact chip with left accent + tinted circular icon.
    final accent = _accent;
    final soft = _accentSoft;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
    );
    final body = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 148, minHeight: 64),
      child: IntrinsicHeight(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 3.5, color: accent),
            Padding(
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
                        color: soft,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(icon, size: 15, color: accent),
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
                          color: AppColors.muted,
                          fontWeight: FontWeight.w500,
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
          ],
        ),
      ),
    );

    return Material(
      color: AppColors.white,
      elevation: 2,
      shadowColor: AppColors.cardShadowColor,
      surfaceTintColor: Colors.transparent,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: onTap == null
          ? body
          : InkWell(onTap: onTap, customBorder: shape, child: body),
    );
  }
}
