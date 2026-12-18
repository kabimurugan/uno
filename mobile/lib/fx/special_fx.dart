import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';
import 'particles.dart';

enum SpecialFxKind {
  none,
  skip,
  reverse,
  draw2,
  wild,
  wild4,
  uno,
  catchUno,
  win,
}

/// Non-blocking 2D special-card & callout banner overlay.
class SpecialFxOverlay extends StatefulWidget {
  const SpecialFxOverlay({
    super.key,
    required this.kind,
    this.label,
    this.accentColor,
    this.onDone,
  });

  final SpecialFxKind kind;
  final String? label;
  final Color? accentColor;
  final VoidCallback? onDone;

  @override
  State<SpecialFxOverlay> createState() => _SpecialFxOverlayState();
}

class _SpecialFxOverlayState extends State<SpecialFxOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: FxPrefs.allowHeavyFx ? 900 : 600),
  )..forward();

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.kind == SpecialFxKind.none) return const SizedBox.shrink();

    final color =
        widget.accentColor ??
        switch (widget.kind) {
          SpecialFxKind.skip => AppTheme.warn,
          SpecialFxKind.reverse => AppTheme.cardBlue,
          SpecialFxKind.draw2 => AppTheme.danger,
          SpecialFxKind.wild => AppTheme.gold,
          SpecialFxKind.wild4 => AppTheme.gold,
          SpecialFxKind.uno => AppTheme.gold,
          SpecialFxKind.catchUno => AppTheme.danger,
          SpecialFxKind.win => AppTheme.gold,
          SpecialFxKind.none => AppTheme.gold,
        };

    final title =
        widget.label ??
        switch (widget.kind) {
          SpecialFxKind.skip => 'SKIP!',
          SpecialFxKind.reverse => 'REVERSE!',
          SpecialFxKind.draw2 => '+2 DRAW!',
          SpecialFxKind.wild => 'WILD!',
          SpecialFxKind.wild4 => '+4 WILD!',
          SpecialFxKind.uno => 'UNO!',
          SpecialFxKind.catchUno => 'CAUGHT! +2',
          SpecialFxKind.win => 'VICTORY!',
          SpecialFxKind.none => '',
        };

    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = Curves.easeOutCubic.transform(_c.value);
            final fadeOut = t < 0.72 ? 1.0 : (1.0 - (t - 0.72) / 0.28);
            final shake =
                FxPrefs.allowHeavyFx &&
                    (widget.kind == SpecialFxKind.wild4 ||
                        widget.kind == SpecialFxKind.uno ||
                        widget.kind == SpecialFxKind.catchUno)
                ? (1 - t) * 5 * ((_c.value * 44).floor().isEven ? 1 : -1)
                : 0.0;

            return Transform.translate(
              offset: Offset(shake, 0),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (FxPrefs.particleBudget > 0)
                    ParticleBurst(
                      color: color,
                      confetti:
                          widget.kind == SpecialFxKind.uno ||
                          widget.kind == SpecialFxKind.win ||
                          widget.kind == SpecialFxKind.wild,
                      count: FxPrefs.particleBudget,
                    ),
                  CustomPaint(
                    painter: _SpecialVectorPainter(
                      kind: widget.kind,
                      t: t,
                      color: color,
                    ),
                    size: Size.infinite,
                  ),
                  Center(
                    child: Opacity(
                      opacity: fadeOut.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale:
                            0.7 +
                            Curves.easeOutBack.transform(
                                  (t * 1.35).clamp(0.0, 1.0),
                                ) *
                                0.35,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 24,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0xF2252E42), Color(0xF5121722)],
                            ),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusPill,
                            ),
                            border: Border.all(color: color, width: 2),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.65),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Text(
                            title,
                            style: Theme.of(context).textTheme.displayLarge
                                ?.copyWith(
                                  fontSize: widget.kind == SpecialFxKind.uno
                                      ? 40
                                      : 30,
                                  letterSpacing: 3.5,
                                  color: color,
                                  shadows: const [
                                    Shadow(
                                      color: Color(0xAA000000),
                                      offset: Offset(0, 2),
                                      blurRadius: 4,
                                    ),
                                  ],
                                ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SpecialVectorPainter extends CustomPainter {
  _SpecialVectorPainter({
    required this.kind,
    required this.t,
    required this.color,
  });

  final SpecialFxKind kind;
  final double t;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final alpha = (1 - t).clamp(0.0, 1.0);

    final ringRadius = 32 + t * size.shortestSide * 0.42;
    canvas.drawCircle(
      c,
      ringRadius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1 - t) * 4 + 1
        ..color = color.withValues(alpha: alpha * 0.45),
    );

    if (kind == SpecialFxKind.skip) {
      final slashLen = size.shortestSide * 0.34 * math.min(1.0, t * 1.6);
      canvas.drawLine(
        c - Offset(slashLen, -slashLen * 0.7),
        c + Offset(slashLen, -slashLen * 0.7),
        Paint()
          ..color = color.withValues(alpha: alpha * 0.65)
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round,
      );
    } else if (kind == SpecialFxKind.reverse) {
      final arcR = 54 + t * 28;
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..color = color.withValues(alpha: alpha * 0.68);
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: arcR),
        t * math.pi * 2,
        math.pi * 0.75,
        false,
        paint,
      );
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: arcR),
        t * math.pi * 2 + math.pi,
        math.pi * 0.75,
        false,
        paint,
      );
    } else if (kind == SpecialFxKind.wild || kind == SpecialFxKind.wild4) {
      const suits = [
        AppTheme.cardRed,
        AppTheme.cardBlue,
        AppTheme.cardGreen,
        AppTheme.cardYellow,
      ];
      for (var i = 0; i < 4; i++) {
        final a = t * 1.4 + i * math.pi / 2;
        final pos = c + Offset(math.cos(a), math.sin(a)) * (45 + t * 66);
        canvas.drawCircle(
          pos,
          9 * (1 - t * 0.5),
          Paint()..color = suits[i].withValues(alpha: alpha * 0.75),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SpecialVectorPainter old) =>
      old.t != t || old.kind != kind || old.color != color;
}
