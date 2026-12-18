import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';

/// Press-scale feedback for tappable controls.
class PressScale extends StatefulWidget {
  const PressScale({
    super.key,
    required this.child,
    this.onTap,
    this.enabled = true,
    this.scale = 0.96,
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool enabled;
  final double scale;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppTheme.durFast,
    reverseDuration: AppTheme.durFast,
    lowerBound: widget.scale,
    upperBound: 1,
    value: 1,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _down(TapDownDetails _) {
    if (!widget.enabled || FxPrefs.reduced.value) return;
    _controller.reverse();
  }

  void _up([_]) {
    if (!widget.enabled || FxPrefs.reduced.value) return;
    _controller.forward();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: _down,
      onTapUp: _up,
      onTapCancel: _up,
      onTap: widget.enabled ? widget.onTap : null,
      child: ScaleTransition(scale: _controller, child: widget.child),
    );
  }
}

/// One-shot fade + slight rise for screen entrance.
class FadeRise extends StatefulWidget {
  const FadeRise({
    super.key,
    required this.child,
    this.delay = Duration.zero,
    this.offset = 18,
  });

  final Widget child;
  final Duration delay;
  final double offset;

  @override
  State<FadeRise> createState() => _FadeRiseState();
}

class _FadeRiseState extends State<FadeRise>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppTheme.durEnter,
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _controller,
    curve: AppTheme.curveSoft,
  );
  late final Animation<Offset> _slide = Tween(
    begin: Offset(0, widget.offset / 100),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _controller, curve: AppTheme.curveSnap));

  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (FxPrefs.reduced.value) {
      _controller.value = 1;
      return;
    }
    if (widget.delay == Duration.zero) {
      _controller.forward();
      return;
    }
    _timer = Timer(widget.delay, () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

/// Soft pulse used for active-player highlight (stops when not active).
class ActivePulse extends StatefulWidget {
  const ActivePulse({
    super.key,
    required this.active,
    required this.child,
    this.color = AppTheme.electric,
  });

  final bool active;
  final Widget child;
  final Color color;

  @override
  State<ActivePulse> createState() => _ActivePulseState();
}

class _ActivePulseState extends State<ActivePulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  );

  @override
  void initState() {
    super.initState();
    FxPrefs.reduced.addListener(_sync);
    _sync();
  }

  @override
  void didUpdateWidget(covariant ActivePulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active) _sync();
  }

  void _sync() {
    if (!mounted) return;
    if (widget.active && !FxPrefs.reduced.value) {
      _controller.repeat(reverse: true);
    } else {
      _controller
        ..stop()
        ..value = 0;
    }
    setState(() {});
  }

  @override
  void dispose() {
    FxPrefs.reduced.removeListener(_sync);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.active) return widget.child;

    // Reduced mode: static highlight, no continuous ticker.
    if (FxPrefs.reduced.value) {
      return DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTheme.radiusMd),
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.32),
              blurRadius: 10,
            ),
          ],
        ),
        child: widget.child,
      );
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            boxShadow: [
              BoxShadow(
                color: widget.color.withValues(alpha: 0.18 + t * 0.28),
                blurRadius: 8 + t * 10,
              ),
            ],
          ),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}

/// Lightweight Y-flip for card face / back preview.
class CardFlip extends StatefulWidget {
  const CardFlip({
    super.key,
    required this.showFront,
    required this.front,
    required this.back,
  });

  final bool showFront;
  final Widget front;
  final Widget back;

  @override
  State<CardFlip> createState() => _CardFlipState();
}

class _CardFlipState extends State<CardFlip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppTheme.durSlow,
    value: widget.showFront ? 1 : 0,
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _controller,
    curve: AppTheme.curveSoft,
  );

  @override
  void didUpdateWidget(covariant CardFlip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.showFront == widget.showFront) return;
    if (FxPrefs.reduced.value) {
      _controller.value = widget.showFront ? 1 : 0;
      return;
    }
    if (widget.showFront) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      builder: (context, _) {
        final t = _curve.value;
        final showFront = t >= 0.5;
        final angle = showFront
            ? (1 - t) * 3.1415926535
            : (1 - t) * 3.1415926535;
        return Transform(
          alignment: Alignment.center,
          transform: Matrix4.identity()
            ..setEntry(3, 2, 0.0012)
            ..rotateY(angle),
          child: showFront ? widget.front : widget.back,
        );
      },
    );
  }
}
