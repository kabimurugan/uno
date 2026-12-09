import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';

/// Lightweight burst particles (budgeted by [FxPrefs.particleBudget]).
class ParticleBurst extends StatefulWidget {
  const ParticleBurst({
    super.key,
    required this.color,
    this.count,
    this.duration = const Duration(milliseconds: 900),
  });

  final Color color;
  final int? count;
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
    final rng = math.Random(7);
    _particles = List.generate(n, (i) {
      final a = rng.nextDouble() * math.pi * 2;
      final sp = 40 + rng.nextDouble() * 90;
      return _P(
        dx: math.cos(a) * sp,
        dy: math.sin(a) * sp,
        size: 2 + rng.nextDouble() * 3,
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
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_c.value);
          return CustomPaint(
            painter: _BurstPainter(
              particles: _particles,
              t: t,
              color: widget.color,
            ),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _P {
  _P({required this.dx, required this.dy, required this.size});
  final double dx;
  final double dy;
  final double size;
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({
    required this.particles,
    required this.t,
    required this.color,
  });

  final List<_P> particles;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width / 2, size.height / 2);
    final paint = Paint()..color = color.withValues(alpha: (1 - t) * 0.85);
    for (final p in particles) {
      canvas.drawCircle(
        origin + Offset(p.dx * t, p.dy * t),
        p.size * (1 - t * 0.4),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BurstPainter old) => old.t != t;
}

/// Soft ambient spark field for high quality home/splash.
class AmbientSparks extends StatelessWidget {
  const AmbientSparks({super.key, this.seed = 3});

  final int seed;

  @override
  Widget build(BuildContext context) {
    final n = FxPrefs.particleBudget;
    if (n == 0) return const SizedBox.shrink();
    final rng = math.Random(seed);
    return IgnorePointer(
      child: CustomPaint(
        painter: _SparkPainter(
          points: List.generate(
            math.min(n, 24),
            (_) => Offset(rng.nextDouble(), rng.nextDouble()),
          ),
        ),
        size: Size.infinite,
      ),
    );
  }
}

class _SparkPainter extends CustomPainter {
  _SparkPainter({required this.points});
  final List<Offset> points;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = AppTheme.electric.withValues(alpha: 0.35);
    for (final o in points) {
      canvas.drawCircle(Offset(o.dx * size.width, o.dy * size.height), 1.2, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SparkPainter old) => false;
}
