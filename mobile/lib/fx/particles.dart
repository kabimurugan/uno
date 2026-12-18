import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';

/// Pooled lightweight burst / confetti particles (budgeted by [FxPrefs.particleBudget]).
class ParticleBurst extends StatefulWidget {
  const ParticleBurst({
    super.key,
    required this.color,
    this.count,
    this.confetti = false,
    this.duration = const Duration(milliseconds: 950),
  });

  final Color color;
  final int? count;
  final bool confetti;
  final Duration duration;

  @override
  State<ParticleBurst> createState() => _ParticleBurstState();
}

class _ParticleBurstState extends State<ParticleBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.duration,
  )..forward();
  late final List<_P> _particles;

  @override
  void initState() {
    super.initState();
    final n = math.min(
      widget.count ?? FxPrefs.particleBudget,
      FxPrefs.particleBudget,
    );
    final rng = math.Random(widget.confetti ? 17 : 7);
    const palette = [
      AppTheme.electric,
      AppTheme.violet,
      AppTheme.gold,
      AppTheme.cardRed,
      AppTheme.cardGreen,
      AppTheme.cardYellow,
    ];
    _particles = List.generate(n, (i) {
      final a = rng.nextDouble() * math.pi * 2;
      final sp = (widget.confetti ? 70 : 45) + rng.nextDouble() * 130;
      return _P(
        dx: math.cos(a) * sp,
        dy: math.sin(a) * sp - (widget.confetti ? 35 : 0),
        size: 2.5 + rng.nextDouble() * 4,
        rot: rng.nextDouble() * math.pi,
        spin: (rng.nextDouble() - 0.5) * 8,
        color: widget.confetti ? palette[i % palette.length] : widget.color,
      );
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_particles.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_c.value);
            return CustomPaint(
              painter: _BurstPainter(
                particles: _particles,
                t: t,
                confetti: widget.confetti,
              ),
              size: Size.infinite,
            );
          },
        ),
      ),
    );
  }
}

class _P {
  _P({
    required this.dx,
    required this.dy,
    required this.size,
    required this.rot,
    required this.spin,
    required this.color,
  });
  final double dx;
  final double dy;
  final double size;
  final double rot;
  final double spin;
  final Color color;
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({
    required this.particles,
    required this.t,
    required this.confetti,
  });

  final List<_P> particles;
  final double t;
  final bool confetti;
  final Paint _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height / 2);
    final alpha = (1 - t).clamp(0.0, 1.0) * 0.9;
    final gravity = confetti ? 58.0 * t * t : 0.0;

    for (final p in particles) {
      _paint.color = p.color.withValues(alpha: alpha);
      final pos = origin + Offset(p.dx * t, p.dy * t + gravity);
      if (confetti) {
        canvas.save();
        canvas.translate(pos.dx, pos.dy);
        canvas.rotate(p.rot + p.spin * t);
        canvas.drawRect(
          Rect.fromCenter(
            center: Offset.zero,
            width: p.size * 1.8,
            height: p.size * 0.9,
          ),
          _paint,
        );
        canvas.restore();
      } else {
        canvas.drawCircle(pos, p.size * (1 - t * 0.4), _paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) => old.t != t;
}

/// Soft ambient spark field for home/splash.
class AmbientSparks extends StatelessWidget {
  const AmbientSparks({super.key, this.seed = 3});

  final int seed;

  @override
  Widget build(BuildContext context) {
    final n = FxPrefs.particleBudget;
    if (n == 0) return const SizedBox.shrink();
    final rng = math.Random(seed);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _SparkPainter(
            points: List.generate(
              math.min(n, 26),
              (_) => Offset(rng.nextDouble(), rng.nextDouble()),
            ),
          ),
          size: Size.infinite,
        ),
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter({required this.points});
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = AppTheme.electric.withValues(alpha: 0.32);
    for (final o in points) {
      canvas.drawCircle(Offset(o.dx * size.width, o.dy * size.height), 1.3, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => false;
}
