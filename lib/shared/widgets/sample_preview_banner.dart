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
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.chipBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline,
            color: AppColors.inkGray,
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
                color: AppColors.inkGray,
                fontWeight: FontWeight.w500,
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
