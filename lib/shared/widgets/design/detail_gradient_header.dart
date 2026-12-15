import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';
import 'gradient_header.dart';
import 'status_pill.dart';

/// Compact seamless gradient header for detail screens (back + title + status).
class DetailGradientHeader extends StatelessWidget {
  const DetailGradientHeader({
    super.key,
    required this.title,
    required this.backLabel,
    required this.backPath,
    this.subtitle,
    this.status,
    this.bottomRadius = 28,
  });

  final String title;
  final String? subtitle;
  final String? status;
  final String backLabel;
  final String backPath;
  final double bottomRadius;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: HomeV2Tokens.meshHero,
          borderRadius: BorderRadius.vertical(
            bottom: Radius.circular(bottomRadius),
          ),
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(16, top + 8, 16, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const GradientHeaderChrome(),
              const SizedBox(height: 12),
              InkWell(
                onTap: () => context.go(backPath),
                borderRadius: BorderRadius.circular(8),
                child: Row(
                  children: [
                    Icon(
                      Directionality.of(context) == TextDirection.rtl
                          ? Icons.arrow_forward
                          : Icons.arrow_back,
                      size: 18,
                      color: AppColors.cream.withValues(alpha: 0.9),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      backLabel,
                      style: TextStyle(
                        color: AppColors.cream.withValues(alpha: 0.9),
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                            height: 1.15,
                          ),
                        ),
                        if (subtitle != null && subtitle!.trim().isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            style: TextStyle(
                              color: AppColors.cream.withValues(alpha: 0.85),
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  if (status != null) ...[
                    const SizedBox(width: 10),
                    StatusPill(status: status, compact: false),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
