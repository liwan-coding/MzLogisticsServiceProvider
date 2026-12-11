import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class SamplePreviewBanner extends StatelessWidget {
  const SamplePreviewBanner({super.key, this.message});

  final String? message;

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.coralSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.coral.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.visibility_outlined,
            color: AppColors.coralDeep,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message ??
                  (isArabic
                      ? 'معاينة بعينات — تُستبدل عند وصول بيانات حقيقية'
                      : 'Sample preview — replaced when live data arrives'),
              style: const TextStyle(
                color: AppColors.coralDeep,
                fontWeight: FontWeight.w600,
                height: 1.35,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
