import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/app_localizations.dart';
import '../../../../core/l10n/locale_controller.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../shared/models/dashboard.dart';
import '../../../../shared/providers/session_provider.dart';
import 'home_section_stagger.dart';
import 'home_v2_tokens.dart';

/// Mesh greeting hero: name, big moving-trips count, toy truck (mockup).
class HomeMeshHero extends ConsumerWidget {
  const HomeMeshHero({
    super.key,
    required this.greetingLine,
    required this.name,
    required this.snapshot,
    required this.onRefresh,
    this.overlap = 36,
  });

  final String greetingLine;
  final String name;
  final DashboardSnapshot snapshot;
  final VoidCallback onRefresh;
  final double overlap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final top = MediaQuery.paddingOf(context).top;
    final moving = snapshot.tripsInTransit;
    final initials = _initials(session.user?.name);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(overlap)),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(gradient: HomeV2Tokens.meshHero),
              ),
            ),
            Positioned.fill(child: CustomPaint(painter: _SoftMeshPainter())),
            Padding(
              padding: EdgeInsets.fromLTRB(20, top + 8, 16, 48 + overlap * 0.2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Spacer(),
                      if (!session.isAccountRestricted)
                        _RoundAction(
                          icon: Icons.notifications_outlined,
                          onPressed: () => context.go('/notifications'),
                        ),
                      const SizedBox(width: 8),
                      _RoundAction(
                        icon: Icons.language,
                        onPressed: () => ref
                            .read(localeControllerProvider.notifier)
                            .toggle(),
                      ),
                      const SizedBox(width: 8),
                      Material(
                        color: AppColors.cream,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => context.go('/profile'),
                          child: SizedBox(
                            width: 40,
                            height: 40,
                            child: Center(
                              child: Text(
                                initials,
                                style: const TextStyle(
                                  color: HomeV2Tokens.crimsonDeep,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      _RoundAction(
                        icon: Icons.refresh_rounded,
                        onPressed: onRefresh,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              greetingLine,
                              style: TextStyle(
                                color: AppColors.cream.withValues(alpha: 0.95),
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              name,
                              style: const TextStyle(
                                color: AppColors.white,
                                fontSize: 34,
                                fontWeight: FontWeight.w900,
                                height: 1.05,
                                letterSpacing: -0.8,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                HomeCountUp(
                                  value: moving,
                                  style: const TextStyle(
                                    color: AppColors.white,
                                    fontSize: 56,
                                    fontWeight: FontWeight.w900,
                                    height: 0.95,
                                    letterSpacing: -1.5,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 10),
                                  child: ConstrainedBox(
                                    constraints:
                                        const BoxConstraints(maxWidth: 110),
                                    child: Text(
                                      context.tr('dashboard.tripsMovingToday'),
                                      style: TextStyle(
                                        color: AppColors.cream
                                            .withValues(alpha: 0.95),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600,
                                        height: 1.2,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(
                        width: 128,
                        height: 110,
                        child: CustomPaint(painter: _ToyTruckPainter()),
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

  String _initials(String? name) {
    final parts =
        (name ?? '').trim().split(RegExp(r'\s+')).where((e) => e.isNotEmpty);
    if (parts.isEmpty) return 'MX';
    final list = parts.toList();
    if (list.length == 1) return list.first.substring(0, 1).toUpperCase();
    return '${list.first.substring(0, 1)}${list.last.substring(0, 1)}'
        .toUpperCase();
  }
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white.withValues(alpha: 0.22),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, color: AppColors.cream, size: 20),
        ),
      ),
    );
  }
}

class _SoftMeshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          Colors.white.withValues(alpha: 0.18),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.15, size.height * 0.35),
        radius: size.width * 0.5,
      ));
    canvas.drawRect(Offset.zero & size, glow);
    final glow2 = Paint()
      ..shader = RadialGradient(
        colors: [
          HomeV2Tokens.amber.withValues(alpha: 0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(
        center: Offset(size.width * 0.9, size.height * 0.15),
        radius: size.width * 0.4,
      ));
    canvas.drawRect(Offset.zero & size, glow2);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Toy delivery truck — orange box + white X (mockup), no assets.
class _ToyTruckPainter extends CustomPainter {
  const _ToyTruckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cream = Paint()..color = AppColors.cream;
    final orange = Paint()..color = HomeV2Tokens.orange;
    final deep = Paint()..color = HomeV2Tokens.crimsonDeep;
    final ink = Paint()
      ..color = HomeV2Tokens.crimsonDeep.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.5, size.height * 0.92),
        width: size.width * 0.72,
        height: 10,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.18),
    );

    // Smoke puffs
    final smoke = Paint()..color = Colors.white.withValues(alpha: 0.55);
    canvas.drawCircle(Offset(size.width * 0.08, size.height * 0.72), 7, smoke);
    canvas.drawCircle(Offset(size.width * 0.02, size.height * 0.62), 5, smoke);

    // Trailer
    final trailer = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.32, size.height * 0.18, size.width * 0.58, size.height * 0.48),
      const Radius.circular(10),
    );
    canvas.drawRRect(trailer, orange);
    canvas.drawRRect(trailer, ink);

    // White X on trailer
    final xPaint = Paint()
      ..color = AppColors.cream
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round;
    final cx = size.width * 0.61;
    final cy = size.height * 0.4;
    canvas.drawLine(Offset(cx - 14, cy - 14), Offset(cx + 14, cy + 14), xPaint);
    canvas.drawLine(Offset(cx + 14, cy - 14), Offset(cx - 14, cy + 14), xPaint);

    // Cabin
    final cabin = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.08, size.height * 0.32, size.width * 0.3, size.height * 0.34),
      const Radius.circular(8),
    );
    canvas.drawRRect(cabin, cream);
    canvas.drawRRect(cabin, ink);

    // Windshield + eyes
    final win = RRect.fromRectAndRadius(
      Rect.fromLTWH(size.width * 0.12, size.height * 0.38, size.width * 0.2, size.height * 0.14),
      const Radius.circular(4),
    );
    canvas.drawRRect(win, Paint()..color = const Color(0xFF7DD3FC));
    canvas.drawCircle(Offset(size.width * 0.18, size.height * 0.45), 3, deep);
    canvas.drawCircle(Offset(size.width * 0.26, size.height * 0.45), 3, deep);

    void wheel(double x) {
      canvas.drawCircle(Offset(x, size.height * 0.78), 11, deep);
      canvas.drawCircle(Offset(x, size.height * 0.78), 4.5, cream);
    }

    wheel(size.width * 0.24);
    wheel(size.width * 0.52);
    wheel(size.width * 0.78);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
