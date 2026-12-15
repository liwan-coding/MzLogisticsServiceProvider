import 'package:flutter/material.dart';

import '../../../core/l10n/app_localizations.dart';
import '../../../core/maps/google_maps_links.dart';
import '../../../core/theme/app_colors.dart';
import '../../../features/dashboard/presentation/widgets/home_v2_tokens.dart';

/// Pickup → delivery timeline with optional Open in Google Maps (existing link).
class RouteTimeline extends StatelessWidget {
  const RouteTimeline({
    super.key,
    required this.pickupLabel,
    required this.deliveryLabel,
    this.pickupCity,
    this.pickupAddress,
    this.pickupLat,
    this.pickupLng,
    this.deliveryCity,
    this.deliveryAddress,
    this.deliveryLat,
    this.deliveryLng,
  });

  final String pickupLabel;
  final String deliveryLabel;
  final String? pickupCity;
  final String? pickupAddress;
  final double? pickupLat;
  final double? pickupLng;
  final String? deliveryCity;
  final String? deliveryAddress;
  final double? deliveryLat;
  final double? deliveryLng;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      children: [
        _Stop(
          label: pickupLabel,
          city: pickupCity,
          address: pickupAddress,
          lat: pickupLat,
          lng: pickupLng,
          color: HomeV2Tokens.brand,
          isDark: isDark,
          showLineBelow: true,
        ),
        _Stop(
          label: deliveryLabel,
          city: deliveryCity,
          address: deliveryAddress,
          lat: deliveryLat,
          lng: deliveryLng,
          color: HomeV2Tokens.success,
          isDark: isDark,
          showLineBelow: false,
        ),
      ],
    );
  }
}

class _Stop extends StatelessWidget {
  const _Stop({
    required this.label,
    required this.color,
    required this.isDark,
    required this.showLineBelow,
    this.city,
    this.address,
    this.lat,
    this.lng,
  });

  final String label;
  final String? city;
  final String? address;
  final double? lat;
  final double? lng;
  final Color color;
  final bool isDark;
  final bool showLineBelow;

  @override
  Widget build(BuildContext context) {
    final line = [
      if ((city ?? '').trim().isNotEmpty) city!.trim(),
      if ((address ?? '').trim().isNotEmpty) address!.trim(),
    ].join(' · ');
    final hasCoords = lat != null && lng != null;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 28,
            child: Column(
              children: [
                Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.white, width: 2),
                  ),
                ),
                if (showLineBelow)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      color: color.withValues(alpha: 0.35),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: showLineBelow ? 16 : 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: isDark ? AppColors.onSidebarMuted : AppColors.muted,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    line.isEmpty ? '—' : line,
                    style: TextStyle(
                      color: isDark ? AppColors.cream : AppColors.ink,
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                      height: 1.35,
                    ),
                  ),
                  if (hasCoords) ...[
                    const SizedBox(height: 4),
                    TextButton.icon(
                      onPressed: () =>
                          GoogleMapsLinks.open(lat: lat!, lng: lng!),
                      style: TextButton.styleFrom(
                        foregroundColor: HomeV2Tokens.brand,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                      icon: const Icon(Icons.map_outlined, size: 16),
                      label: Text(context.tr('common.openInGoogleMaps')),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
