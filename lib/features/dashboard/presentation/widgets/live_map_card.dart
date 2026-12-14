import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import 'home_section_stagger.dart';

/// Live map surface — placeholder map with real count overlays until a map SDK is wired.
///
/// TODO(map): replace [_MapPlaceholder] with a real map package (e.g. Google Maps /
/// Mapbox) once API keys and platform config are available. Keep overlay counts live.
class LiveMapCard extends StatelessWidget {
  const LiveMapCard({
    super.key,
    required this.snapshot,
  });

  final DashboardSnapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final inTransit = snapshot.tripsInTransit;
    final unassigned = snapshot.tripsUnassigned;
    final active = snapshot.tripsActive;

    return Semantics(
      button: true,
      label: context.tr('dashboard.liveMapTitle'),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.go('/trips'),
          borderRadius: BorderRadius.circular(18),
          child: Ink(
            height: 200,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark ? const Color(0x33FFFFFF) : AppColors.border,
              ),
              boxShadow: isDark ? null : AppColors.cardShadow,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  const _MapPlaceholder(),
                  // Single overlay column so title + chips never paint over each other.
                  Positioned.fill(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  context.tr('dashboard.liveMapTitle'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.cream,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 14,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                context.tr('dashboard.liveMapTap'),
                                style: TextStyle(
                                  color:
                                      AppColors.cream.withValues(alpha: 0.85),
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              _OverlayChip(
                                label: context.tr('dashboard.inTransit'),
                                value: inTransit,
                              ),
                              _OverlayChip(
                                label: context.tr('dashboard.unassignedTrips'),
                                value: unassigned,
                              ),
                              _OverlayChip(
                                label: context.tr('dashboard.activeTrips'),
                                value: active,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MapPlaceholder extends StatelessWidget {
  const _MapPlaceholder();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF3A1A1C),
            AppColors.burgundyDeep,
            Color(0xFF5A3A18),
          ],
        ),
      ),
      child: CustomPaint(
        painter: _GridPainter(
          color: AppColors.cream.withValues(alpha: 0.08),
        ),
        child: Center(
          child: Icon(
            Icons.map_outlined,
            size: 48,
            color: AppColors.cream.withValues(alpha: 0.35),
          ),
        ),
      ),
    );
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1;
    const step = 28.0;
    for (var x = 0.0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (var y = 0.0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _OverlayChip extends StatelessWidget {
  const _OverlayChip({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppColors.ink.withValues(alpha: 0.55),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.cream.withValues(alpha: 0.2)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.9),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 6),
            HomeCountUp(
              value: value,
              style: const TextStyle(
                color: AppColors.brandAmber,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
