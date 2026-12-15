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
    /// When true: rounded 24 banner inside page pad (tablet/desktop).
    this.banner = false,
    this.countFontSize,
    this.truckSize,
    this.minHeight,
    this.showStatPills = false,
  });

  final String greetingLine;
  final String name;
  final DashboardSnapshot snapshot;
  final VoidCallback onRefresh;
  final double overlap;
  final bool banner;
  final double? countFontSize;
  final double? truckSize;
  final double? minHeight;
  final bool showStatPills;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(sessionProvider);
    final top = MediaQuery.paddingOf(context).top;
    final moving = snapshot.tripsInTransit;
    final initials = _initials(session.user?.name);
    final countSize = countFontSize ?? (banner ? 72.0 : 56.0);
    final truck = truckSize ?? (banner ? 200.0 : 128.0);
    final truckH = banner ? truck * 0.86 : 110.0;

    final actions = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (!session.isAccountRestricted)
          _RoundAction(
            icon: Icons.notifications_outlined,
            onPressed: () => context.go('/notifications'),
          ),
        if (!session.isAccountRestricted) const SizedBox(width: 8),
        _RoundAction(
          icon: Icons.language,
          onPressed: () =>
              ref.read(localeControllerProvider.notifier).toggle(),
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
    );

    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [const Spacer(), actions]),
        SizedBox(height: banner ? 12 : 8),
        Row(
          crossAxisAlignment:
              banner ? CrossAxisAlignment.center : CrossAxisAlignment.end,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    greetingLine,
                    style: TextStyle(
                      color: AppColors.cream.withValues(alpha: 0.95),
                      fontSize: banner ? 18 : 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    name,
                    style: TextStyle(
                      color: AppColors.white,
                      fontSize: banner ? 42 : 34,
                      fontWeight: FontWeight.w900,
                      height: 1.05,
                      letterSpacing: -0.8,
                    ),
                  ),
                  SizedBox(height: banner ? 14 : 14),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      HomeCountUp(
                        value: moving,
                        style: TextStyle(
                          color: AppColors.white,
                          fontSize: countSize,
                          fontWeight: FontWeight.w900,
                          height: 0.95,
                          letterSpacing: -1.5,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Padding(
                        padding: EdgeInsets.only(bottom: banner ? 14 : 10),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: banner ? 180 : 110,
                          ),
                          child: Text(
                            context.tr(
                              moving == 1
                                  ? 'dashboard.tripsInTransitTodayOne'
                                  : 'dashboard.tripsInTransitTodayOther',
                            ),
                            style: TextStyle(
                              color: AppColors.cream.withValues(alpha: 0.95),
                              fontSize: banner ? 16 : 14,
                              fontWeight: FontWeight.w600,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (showStatPills) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 8,
                      children: [
                        _GlassPill(
                          label: context.tr('dashboard.heroPillJobs'),
                          value: snapshot.jobsActive,
                        ),
                        _GlassPill(
                          label: context.tr('dashboard.heroPillRequests'),
                          value: snapshot.shipmentsOpen,
                        ),
                        _GlassPill(
                          label: context.tr('dashboard.heroPillCompleted'),
                          value: snapshot.jobsCompleted,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(
              width: truck,
              height: truckH,
              child: const CustomPaint(painter: _ToyTruckPainter()),
            ),
          ],
        ),
      ],
    );

    Widget stack = Stack(
      clipBehavior: Clip.none,
      children: [
        const Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(gradient: HomeV2Tokens.meshHero),
          ),
        ),
        Positioned.fill(child: CustomPaint(painter: _SoftMeshPainter())),
        Padding(
          padding: banner
              ? const EdgeInsets.fromLTRB(28, 18, 24, 20)
              : EdgeInsets.fromLTRB(20, top + 8, 16, 48 + overlap * 0.2),
          child: body,
        ),
      ],
    );

    if (minHeight != null) {
      stack = ConstrainedBox(
        constraints: BoxConstraints(minHeight: minHeight!),
        child: stack,
      );
    }

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
      child: ClipRRect(
        borderRadius: banner
            ? BorderRadius.circular(24)
            : BorderRadius.vertical(bottom: Radius.circular(overlap)),
        child: stack,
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

class _GlassPill extends StatelessWidget {
  const _GlassPill({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '$value',
              style: const TextStyle(
                color: AppColors.white,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                color: AppColors.cream.withValues(alpha: 0.95),
                fontWeight: FontWeight.w600,
                fontSize: 12.5,
              ),
            ),
          ],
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

/// Clean delivery truck (no X-box) — reads as “trips moving”.
class _ToyTruckPainter extends CustomPainter {
  const _ToyTruckPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final cream = Paint()..color = AppColors.cream;
    final body = Paint()..color = const Color(0xFFFFF4E8);
    final accent = Paint()..color = HomeV2Tokens.orange;
    final deep = Paint()..color = HomeV2Tokens.crimsonDeep;
    final ink = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.52, size.height * 0.9),
        width: size.width * 0.7,
        height: 9,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.16),
    );

    // Trailer — plain cream panel (no X)
    final trailer = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.34,
        size.height * 0.2,
        size.width * 0.54,
        size.height * 0.46,
      ),
      const Radius.circular(9),
    );
    canvas.drawRRect(trailer, body);
    canvas.drawRRect(trailer, ink);
    // Subtle side stripe
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          size.width * 0.38,
          size.height * 0.38,
          size.width * 0.46,
          6,
        ),
        const Radius.circular(3),
      ),
      accent,
    );

    // Cabin
    final cabin = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.1,
        size.height * 0.3,
        size.width * 0.28,
        size.height * 0.36,
      ),
      const Radius.circular(8),
    );
    canvas.drawRRect(cabin, cream);
    canvas.drawRRect(cabin, ink);

    final win = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.14,
        size.height * 0.36,
        size.width * 0.18,
        size.height * 0.14,
      ),
      const Radius.circular(4),
    );
    canvas.drawRRect(win, Paint()..color = const Color(0xFF93C5FD));

    void wheel(double x) {
      canvas.drawCircle(Offset(x, size.height * 0.78), 10, deep);
      canvas.drawCircle(Offset(x, size.height * 0.78), 4, cream);
    }

    wheel(size.width * 0.24);
    wheel(size.width * 0.52);
    wheel(size.width * 0.78);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
