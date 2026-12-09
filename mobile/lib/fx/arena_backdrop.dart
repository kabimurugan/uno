import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';

/// Cinematic void backdrop with slow energy arcs and optional colour wash.
class ArenaBackdrop extends StatefulWidget {
  const ArenaBackdrop({
    super.key,
    this.colorWash,
    this.intensity = 1,
    this.child,
  });

  final Color? colorWash;
  final double intensity;
  final Widget? child;

  @override
  State<ArenaBackdrop> createState() => _ArenaBackdropState();
}

class _ArenaBackdropState extends State<ArenaBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    // Skip looping tickers under reduced motion / low quality / when
    // Flutter test binding disables continuous frames.
    if (!FxPrefs.reduced.value &&
        FxPrefs.quality.value != GraphicsQuality.low) {
      _pulse.repeat();
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final wash = widget.colorWash;
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.navyDeep, AppTheme.navy, Color(0xFF0A0618)],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          AnimatedBuilder(
            animation: _pulse,
            builder: (context, _) {
              final t = FxPrefs.reduced.value ? 0.35 : _pulse.value;
              return CustomPaint(
                painter: _ArcPainter(
                  t: t,
                  intensity: widget.intensity,
                  wash: wash,
                ),
              );
            },
          ),
          if (wash != null)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.1),
                  radius: 1.1,
                  colors: [
                    wash.withValues(alpha: 0.18 * widget.intensity),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          if (widget.child != null) widget.child!,
        ],
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter({required this.t, required this.intensity, this.wash});

  final double t;
  final double intensity;
  final Color? wash;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.42;
    for (var i = 0; i < 3; i++) {
      final phase = (t + i * 0.27) % 1;
      final r = size.shortestSide * (0.22 + i * 0.12 + phase * 0.04);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4 + i * 0.4
        ..color = (i.isEven ? AppTheme.electric : AppTheme.violet).withValues(
          alpha: (0.12 + 0.08 * math.sin(phase * math.pi * 2)) * intensity,
        );
      canvas.drawCircle(Offset(cx, cy), r, paint);
    }

    // Soft table ellipse
    final table = Paint()
      ..shader =
          RadialGradient(
            colors: [
              (wash ?? AppTheme.electric).withValues(alpha: 0.14 * intensity),
              Colors.transparent,
            ],
          ).createShader(
            Rect.fromCenter(
              center: Offset(cx, cy),
              width: size.width * 0.7,
              height: size.height * 0.55,
            ),
          );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, cy),
        width: size.width * 0.62,
        height: size.height * 0.38,
      ),
      table,
    );
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) =>
      old.t != t || old.intensity != intensity || old.wash != wash;
}
