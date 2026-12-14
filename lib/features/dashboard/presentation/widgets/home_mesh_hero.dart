import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/l10n/locale_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import '../../../../shared/providers/session_provider.dart';
import '../../../../shared/widgets/icon_well.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Mesh-gradient hero: glass KPI pills, SVG truck, live pulse ring.
class HomeMeshHero extends ConsumerWidget {
  const HomeMeshHero({
    super.key,
    required this.greeting,
    required this.snapshot,
    this.updatedLabel,
    required this.onRefresh,
    this.overlap = 28,
  });

  final String greeting;
  final DashboardSnapshot snapshot;
  final String? updatedLabel;
  final VoidCallback onRefresh;
  final double overlap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final top = MediaQuery.paddingOf(context).top;
    final reduce = homeReduceMotion(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(overlap)),
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: const BoxDecoration(gradient: HomeV2Tokens.meshHero),
              ),
            ),
            Positioned.fill(child: CustomPaint(painter: _MeshPainter())),
            Padding(
              padding: EdgeInsets.fromLTRB(16, top + 6, 16, 20 + overlap * 0.4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      if (!session.isAccountRestricted)
                        _GlassIcon(
                          tooltip: context.tr('nav.notifications'),
                          icon: Icons.notifications_outlined,
                          onPressed: () => context.go('/notifications'),
                        ),
                      if (!session.isAccountRestricted) const SizedBox(width: 8),
                      _GlassIcon(
                        tooltip: context.tr('nav.language'),
                        icon: Icons.language,
                        onPressed: () => ref
                            .read(localeControllerProvider.notifier)
                            .toggle(),
                      ),
                      const Spacer(),
                      const DecoratedBox(
                        decoration: BoxDecoration(
                          color: AppColors.cream,
                          borderRadius: BorderRadius.all(Radius.circular(12)),
                        ),
                        child: Padding(
                          padding:
                              EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: BrandMark(size: 26, wordmark: true),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greeting,
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                                letterSpacing: -0.3,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    updatedLabel ??
                                        context.tr('dashboard.subtitle'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: AppColors.cream
                                          .withValues(alpha: 0.9),
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Material(
                                  color:
                                      AppColors.cream.withValues(alpha: 0.16),
                                  shape: const CircleBorder(),
                                  child: InkWell(
                                    customBorder: const CircleBorder(),
                                    onTap: onRefresh,
                                    child: const SizedBox(
                                      width: 44,
                                      height: 44,
                                      child: Icon(
                                        Icons.refresh_rounded,
                                        color: AppColors.cream,
                                        size: 20,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _GlassPill(
                                  label: context.tr('dashboard.inTransit'),
                                  value: snapshot.tripsInTransit,
                                  live: snapshot.tripsInTransit > 0,
                                  reduceMotion: reduce,
                                ),
                                _GlassPill(
                                  label: context.tr('dashboard.activeJobs'),
                                  value: snapshot.jobsActive,
                                ),
                                _GlassPill(
                                  label: context.tr('dashboard.openRequests'),
                                  value: snapshot.shipmentsOpen,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 96,
                        height: 96,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            if (snapshot.tripsInTransit > 0)
                              _PulseRing(reduceMotion: reduce),
                            const CustomPaint(
                              size: Size(88, 56),
                              painter: _TruckPainter(),
                            ),
                          ],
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
  }
}

class _MeshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.07);
    const step = 28.0;
    for (var x = 0.0; x < size.width + step; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x - step, size.height), paint);
    }
    for (var y = -size.width; y < size.height + step; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y + size.width * 0.35), paint);
    }
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          HomeV2Tokens.amber.withValues(alpha: 0.22),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.85, size.height * 0.2),
        radius: size.width * 0.45,
      ));
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _GlassIcon extends StatelessWidget {
  const _GlassIcon({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Material(
            color: Colors.white.withValues(alpha: 0.18),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(icon, size: 20, color: AppColors.cream),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassPill extends StatelessWidget {
  const _GlassPill({
    required this.label,
    required this.value,
    this.live = false,
    this.reduceMotion = false,
  });

  final String label;
  final int value;
  final bool live;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (live) ...[
                  _LiveDot(reduceMotion: reduceMotion),
                  const SizedBox(width: 6),
                ],
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 88),
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.cream.withValues(alpha: 0.92),
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                HomeCountUp(
                  value: value,
                  style: const TextStyle(
                    color: AppColors.brandAmber,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LiveDot extends StatefulWidget {
  const _LiveDot({required this.reduceMotion});

  final bool reduceMotion;

  @override
  State<_LiveDot> createState() => _LiveDotState();
}

class _LiveDotState extends State<_LiveDot> with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    );
    if (!widget.reduceMotion) _c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(covariant _LiveDot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _c.stop();
      _c.value = 1;
    } else if (!_c.isAnimating) {
      _c.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = widget.reduceMotion ? 1.0 : _c.value;
        return Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: HomeV2Tokens.success,
            boxShadow: [
              BoxShadow(
                color: HomeV2Tokens.success.withValues(alpha: 0.35 + 0.35 * t),
                blurRadius: 4 + 4 * t,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PulseRing extends StatefulWidget {
  const _PulseRing({required this.reduceMotion});

  final bool reduceMotion;

  @override
  State<_PulseRing> createState() => _PulseRingState();
}

class _PulseRingState extends State<_PulseRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    );
    if (!widget.reduceMotion) _c.repeat();
  }

  @override
  void didUpdateWidget(covariant _PulseRing oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reduceMotion) {
      _c.stop();
      _c.value = 0.4;
    } else if (!_c.isAnimating) {
      _c.repeat();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = widget.reduceMotion ? 0.4 : _c.value;
        return CustomPaint(
          size: const Size(96, 96),
          painter: _PulsePainter(progress: t),
        );
      },
    );
  }
}

class _PulsePainter extends CustomPainter {
  _PulsePainter({required this.progress});

  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = 28 + 18 * progress;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = HomeV2Tokens.amber.withValues(alpha: (1 - progress) * 0.55);
    canvas.drawCircle(center, radius, paint);
    canvas.drawCircle(
      center,
      26,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(covariant _PulsePainter oldDelegate) =>
      oldDelegate.progress != progress;
}

/// Lightweight SVG-style truck (CustomPainter — no map/SDK packages).
class _TruckPainter extends CustomPainter {
  const _TruckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final body = Paint()..color = AppColors.cream.withValues(alpha: 0.95);
    final accent = Paint()..color = HomeV2Tokens.amber;
    final ink = Paint()
      ..color = HomeV2Tokens.crimsonDeep
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..strokeJoin = StrokeJoin.round;

    final cabin = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.08, size.height * 0.28, size.width * 0.34, size.height * 0.42),
      const Radius.circular(6),
    );
    final trailer = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.4, size.height * 0.18, size.width * 0.5, size.height * 0.52),
      const Radius.circular(5),
    );
    canvas.drawRRect(trailer, body);
    canvas.drawRRect(cabin, body);
    canvas.drawRRect(trailer, ink);
    canvas.drawRRect(cabin, ink);

    final window = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.14, size.height * 0.34, size.width * 0.18, size.height * 0.16),
      const Radius.circular(3),
    );
    canvas.drawRRect(window, accent);

    void wheel(double cx) {
      canvas.drawCircle(
        Offset(cx, size.height * 0.78),
        size.height * 0.12,
        Paint()..color = HomeV2Tokens.crimsonDeep,
      );
      canvas.drawCircle(
        Offset(cx, size.height * 0.78),
        size.height * 0.05,
        Paint()..color = AppColors.cream,
      );
    }

    wheel(size.width * 0.26);
    wheel(size.width * 0.55);
    wheel(size.width * 0.78);

    // Soft ground shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.95),
        width: size.width * 0.7,
        height: 6,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
