import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';

/// Arena backdrop: supports both the dark lounge (Home/Lobby) and the bold
/// colour-reactive comic-arcade table surface (Gameplay).
class ArenaBackdrop extends StatelessWidget {
  const ArenaBackdrop({
    super.key,
    this.colorWash,
    this.intensity = 1,
    this.showTable = true,
    this.arcadeTable = false,
    this.child,
  });

  final Color? colorWash;
  final double intensity;
  final bool showTable;
  final bool arcadeTable;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final targetWash = colorWash ?? AppTheme.gold;
    return TweenAnimationBuilder<Color?>(
      duration: FxPrefs.reduced.value ? Duration.zero : AppTheme.durNormal,
      tween: ColorTween(begin: targetWash, end: targetWash),
      builder: (context, wash, _) {
        final effectiveWash = wash ?? targetWash;
        return DecoratedBox(
          decoration: const BoxDecoration(
            gradient: RadialGradient(
              center: Alignment(0, -0.2),
              radius: 1.25,
              colors: [
                Color(0xFF1F2737),
                AppTheme.navy,
                AppTheme.navyDeep,
              ],
              stops: [0.0, 0.58, 1.0],
            ),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              RepaintBoundary(
                child: CustomPaint(
                  painter: arcadeTable
                      ? _ArcadeTablePainter(wash: effectiveWash)
                      : _LoungeTablePainter(
                          intensity: intensity,
                          wash: effectiveWash,
                          showTable: showTable,
                        ),
                ),
              ),
              ?child,
            ],
          ),
        );
      },
    );
  }
}

/// Bold comic-arcade reactive table matching the active UNO suit colour with
/// radial speed-lines, swirl energy, and deep corner vignette.
class _ArcadeTablePainter extends CustomPainter {
  _ArcadeTablePainter({required this.wash});

  final Color wash;

  @override
  void paint(Canvas canvas, Size size) {
    final full = Offset.zero & size;
    final center = Offset(size.width * 0.5, size.height * 0.46);
    final bright = Color.lerp(wash, Colors.white, 0.14)!;
    final deep = Color.lerp(wash, Colors.black, 0.58)!;
    final darkEdge = Color.lerp(wash, Colors.black, 0.86)!;

    // Vivid radial suit surface fading to dark vignette corners
    canvas.drawRect(
      full,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.06),
          radius: 0.92,
          colors: [bright, wash, deep, darkEdge],
          stops: const [0.0, 0.36, 0.72, 1.0],
        ).createShader(full),
    );

    // Subtle concentric swirl rings in center
    final swirlPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.black.withValues(alpha: 0.16);
    for (var i = 1; i <= 4; i++) {
      canvas.drawOval(
        Rect.fromCenter(
          center: center,
          width: size.shortestSide * (0.28 * i),
          height: size.shortestSide * (0.2 * i),
        ),
        swirlPaint,
      );
    }

    // Comic speed-lines radiating outward from table center
    final rayPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.24)
      ..strokeCap = StrokeCap.round;
    const rayCount = 36;
    final innerR = size.shortestSide * 0.28;
    final outerR = size.longestSide * 0.82;
    for (var i = 0; i < rayCount; i++) {
      final a = (i / rayCount) * math.pi * 2;
      rayPaint.strokeWidth = i.isEven ? 2.2 : 1.1;
      final r0 = innerR + (i % 3) * 26;
      canvas.drawLine(
        center + Offset(math.cos(a) * r0, math.sin(a) * r0 * 0.72),
        center + Offset(math.cos(a) * outerR, math.sin(a) * outerR * 0.72),
        rayPaint,
      );
    }

    // Subtle outer table rim vignette
    canvas.drawRect(
      full,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.05),
          radius: 1.05,
          colors: [
            Colors.transparent,
            Colors.black.withValues(alpha: 0.55),
          ],
          stops: const [0.58, 1.0],
        ).createShader(full),
    );
  }

  @override
  bool shouldRepaint(covariant _ArcadeTablePainter old) => old.wash != wash;
}

class _LoungeTablePainter extends CustomPainter {
  _LoungeTablePainter({
    required this.intensity,
    required this.wash,
    required this.showTable,
  });

  final double intensity;
  final Color wash;
  final bool showTable;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final cy = size.height * 0.45;
    final full = Offset.zero & size;

    canvas.drawRect(
      full,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.15),
          radius: 0.95,
          colors: [
            wash.withValues(alpha: 0.12 * intensity),
            const Color(0xFF192233).withValues(alpha: 0.28),
            Colors.black.withValues(alpha: 0.35),
          ],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(full),
    );

    if (!showTable) return;

    final tableRect = Rect.fromCenter(
      center: Offset(cx, cy),
      width: size.width * 0.78,
      height: size.height * 0.58,
    );
    final outerRRect = RRect.fromRectAndRadius(
      tableRect.inflate(16),
      Radius.circular(tableRect.height * 0.55),
    );
    final feltRRect = RRect.fromRectAndRadius(
      tableRect,
      Radius.circular(tableRect.height * 0.5),
    );

    canvas.drawRRect(
      outerRRect.shift(const Offset(0, 10)),
      Paint()..color = Colors.black.withValues(alpha: 0.58),
    );

    canvas.drawRRect(
      outerRRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF3E2920), AppTheme.tableWood, AppTheme.tableWoodDark],
        ).createShader(outerRRect.outerRect),
    );

    canvas.drawRRect(
      outerRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = AppTheme.gold.withValues(alpha: 0.32),
    );

    canvas.drawRRect(
      feltRRect,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(0, -0.1),
          radius: 0.85,
          colors: [
            Color.lerp(AppTheme.tableFeltInner, wash, 0.12)!,
            AppTheme.tableFelt,
            const Color(0xFF0A211A),
          ],
          stops: const [0.0, 0.62, 1.0],
        ).createShader(tableRect),
    );

    canvas.drawRRect(
      feltRRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..color = Colors.black.withValues(alpha: 0.35),
    );

    canvas.drawRRect(
      feltRRect.deflate(10),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppTheme.gold.withValues(alpha: 0.28),
    );

    canvas.drawCircle(
      Offset(cx, cy),
      size.shortestSide * 0.17,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = AppTheme.gold.withValues(alpha: 0.14),
    );
  }

  @override
  bool shouldRepaint(covariant _LoungeTablePainter old) =>
      old.intensity != intensity ||
      old.wash != wash ||
      old.showTable != showTable;
}
