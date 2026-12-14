import 'package:flutter/material.dart';

/// Whether motion should be reduced (a11y / OS setting).
bool homeReduceMotion(BuildContext context) =>
    MediaQuery.disableAnimationsOf(context) ||
    MediaQuery.maybeOf(context)?.disableAnimations == true;

/// Staggered fade/slide-in for Home sections.
class HomeSectionStagger extends StatefulWidget {
  const HomeSectionStagger({
    super.key,
    required this.index,
    required this.child,
  });

  final int index;
  final Widget child;

  @override
  State<HomeSectionStagger> createState() => _HomeSectionStaggerState();
}

class _HomeSectionStaggerState extends State<HomeSectionStagger>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _opacity;
  late final Animation<Offset> _offset;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    final curve = CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic);
    _opacity = curve;
    _offset = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(curve);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (homeReduceMotion(context)) {
        _controller.value = 1;
        return;
      }
      Future<void>.delayed(Duration(milliseconds: 40 * widget.index), () {
        if (mounted) _controller.forward();
      });
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (homeReduceMotion(context)) return widget.child;
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(position: _offset, child: widget.child),
    );
  }
}

/// Animated integer count-up for KPI values.
class HomeCountUp extends StatelessWidget {
  const HomeCountUp({
    super.key,
    required this.value,
    this.style,
    this.duration = const Duration(milliseconds: 700),
  });

  final int value;
  final TextStyle? style;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    if (homeReduceMotion(context)) {
      return Text('$value', style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.toDouble()),
      duration: duration,
      curve: Curves.easeOutCubic,
      builder: (context, v, _) => Text('${v.round()}', style: style),
    );
  }
}

/// Press feedback at 0.97 scale (skipped when reduce-motion).
class HomePressScale extends StatefulWidget {
  const HomePressScale({
    super.key,
    required this.child,
    required this.onTap,
  });

  final Widget child;
  final VoidCallback onTap;

  @override
  State<HomePressScale> createState() => _HomePressScaleState();
}

class _HomePressScaleState extends State<HomePressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final reduce = homeReduceMotion(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: reduce ? null : (_) => setState(() => _pressed = true),
      onTapCancel: reduce ? null : () => setState(() => _pressed = false),
      onTapUp: reduce
          ? null
          : (_) {
              setState(() => _pressed = false);
              widget.onTap();
            },
      onTap: reduce ? widget.onTap : null,
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
