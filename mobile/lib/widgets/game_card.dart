import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';

enum SuitColor { red, blue, green, yellow }

enum CardAction { number, skip, reverse, drawTwo, wild, wildDrawFour }

/// Immutable playable-card model (UI / rendering only in Phase 2).
class CardData {
  const CardData.number(this.suit, int number)
    : value = number,
      action = CardAction.number,
      assert(number >= 0 && number <= 9);

  const CardData.action(this.suit, this.action)
    : value = null,
      assert(
        action == CardAction.skip ||
            action == CardAction.reverse ||
            action == CardAction.drawTwo,
      );

  const CardData.wild() : suit = null, action = CardAction.wild, value = null;

  const CardData.wildDrawFour()
    : suit = null,
      action = CardAction.wildDrawFour,
      value = null;

  final SuitColor? suit;
  final CardAction action;
  final int? value;

  bool get isWild =>
      action == CardAction.wild || action == CardAction.wildDrawFour;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CardData &&
          suit == other.suit &&
          action == other.action &&
          value == other.value;

  @override
  int get hashCode => Object.hash(suit, action, value);
}

class GameCard extends StatelessWidget {
  const GameCard({
    super.key,
    required this.data,
    this.width = 64,
    this.faceUp = true,
    this.selected = false,
    this.playable = false,
    this.dimmed = false,
    this.onTap,
  });

  final CardData data;
  final double width;
  final bool faceUp;
  final bool selected;
  final bool playable;
  final bool dimmed;
  final VoidCallback? onTap;

  double get height => width / AppTheme.cardAspect;

  @override
  Widget build(BuildContext context) {
    final card = SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: faceUp ? CardFacePainter(data: data) : const CardBackPainter(),
      ),
    );

    return Semantics(
      button: onTap != null,
      label: faceUp ? _label(data) : 'Card back',
      child: GestureDetector(
        onTap: onTap,
        child: Opacity(
          opacity: dimmed ? 0.45 : 1,
          child: AnimatedContainer(
            duration: FxPrefs.reduced.value
                ? Duration.zero
                : AppTheme.durNormal,
            curve: AppTheme.curveSnap,
            transform: Matrix4.translationValues(
              0,
              selected ? -12 : (playable ? -4 : 0),
              0,
            ),
            transformAlignment: Alignment.center,
            decoration: (selected || playable) && !FxPrefs.reduced.value
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      AppTheme.cardRadius + 2,
                    ),
                    boxShadow: AppTheme.neonGlow(
                      selected ? AppTheme.electric : AppTheme.violet,
                      blur: selected ? 12 : 8,
                    ),
                  )
                : null,
            child: card,
          ),
        ),
      ),
    );
  }

  static String _label(CardData data) {
    if (data.action == CardAction.wild) return 'Wild';
    if (data.action == CardAction.wildDrawFour) return 'Wild Draw Four';
    final color = data.suit!.name;
    return switch (data.action) {
      CardAction.number => '$color ${data.value}',
      CardAction.skip => '$color Skip',
      CardAction.reverse => '$color Reverse',
      CardAction.drawTwo => '$color Draw Two',
      _ => color,
    };
  }
}

class CardFacePainter extends CustomPainter {
  const CardFacePainter({required this.data});

  final CardData data;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppTheme.cardRadius),
    );

    final fill = data.isWild
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppTheme.cardWildA, AppTheme.cardWildB],
          ).createShader(Offset.zero & size)
        : null;

    final paint = Paint()
      ..style = PaintingStyle.fill
      ..color = data.isWild ? Colors.transparent : _suitColor(data.suit!);
    if (fill != null) paint.shader = fill;

    // Drop shadow slab for depth
    canvas.drawRRect(
      r.shift(const Offset(0, 2.5)),
      Paint()..color = Colors.black.withValues(alpha: 0.35),
    );
    canvas.drawRRect(r, paint);

    // Specular rim
    canvas.drawRRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.28),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.25),
          ],
          stops: const [0, 0.45, 1],
        ).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // Inner white oval panel for readability
    final inset = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.12,
        size.height * 0.14,
        size.width * 0.76,
        size.height * 0.72,
      ),
      const Radius.circular(AppTheme.cardRadius * 2.2),
    );
    canvas.drawRRect(inset, Paint()..color = AppTheme.cardFace);

    // Subtle depth edge
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppTheme.cardInk.withValues(alpha: 0.35),
    );

    final center = Offset(size.width / 2, size.height / 2);
    final accent = data.isWild ? AppTheme.violet : _suitColor(data.suit!);

    if (data.action == CardAction.number) {
      _drawValue(canvas, center, '${data.value}', accent, size);
      _drawCorner(canvas, size, '${data.value}', top: true);
      _drawCorner(canvas, size, '${data.value}', top: false);
    } else {
      _drawAction(canvas, size, center, data.action, accent);
      _drawCorner(
        canvas,
        size,
        _symbol(data.action),
        top: true,
        isSymbol: true,
      );
      _drawCorner(
        canvas,
        size,
        _symbol(data.action),
        top: false,
        isSymbol: true,
      );
    }

    // Colour-independent suit mark (dots) for accessibility
    if (!data.isWild) {
      _drawSuitMarks(canvas, size, data.suit!);
    }
  }

  void _drawValue(
    Canvas canvas,
    Offset center,
    String text,
    Color color,
    Size size,
  ) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: size.height * 0.42,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  void _drawCorner(
    Canvas canvas,
    Size size,
    String text, {
    required bool top,
    bool isSymbol = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: AppTheme.cardFace,
          fontSize: size.width * (isSymbol ? 0.22 : 0.26),
          fontWeight: FontWeight.w800,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();

    canvas.save();
    if (top) {
      tp.paint(canvas, Offset(size.width * 0.08, size.height * 0.04));
    } else {
      canvas.translate(size.width, size.height);
      canvas.rotate(math.pi);
      tp.paint(canvas, Offset(size.width * 0.08, size.height * 0.04));
    }
    canvas.restore();
  }

  void _drawAction(
    Canvas canvas,
    Size size,
    Offset center,
    CardAction action,
    Color color,
  ) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.07
      ..strokeCap = StrokeCap.round;

    switch (action) {
      case CardAction.skip:
        canvas.drawCircle(center, size.width * 0.22, paint);
        canvas.drawLine(
          center + Offset(-size.width * 0.16, size.width * 0.16),
          center + Offset(size.width * 0.16, -size.width * 0.16),
          paint,
        );
      case CardAction.reverse:
        final path = Path()
          ..addArc(
            Rect.fromCenter(
              center: center.translate(0, -size.height * 0.04),
              width: size.width * 0.42,
              height: size.width * 0.42,
            ),
            -0.2,
            math.pi * 1.2,
          );
        canvas.drawPath(path, paint);
        canvas.drawPath(
          Path()..addArc(
            Rect.fromCenter(
              center: center.translate(0, size.height * 0.04),
              width: size.width * 0.42,
              height: size.width * 0.42,
            ),
            math.pi - 0.2,
            math.pi * 1.2,
          ),
          paint,
        );
      case CardAction.drawTwo:
        _drawMiniRect(
          canvas,
          center.translate(-size.width * 0.1, 0),
          size,
          color,
        );
        _drawMiniRect(
          canvas,
          center.translate(size.width * 0.1, size.height * 0.04),
          size,
          color,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '+2',
            style: TextStyle(
              color: color,
              fontSize: size.width * 0.28,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, center - Offset(tp.width / 2, size.height * 0.28));
      case CardAction.wild:
        _drawWildWheel(canvas, center, size.width * 0.28);
      case CardAction.wildDrawFour:
        _drawWildWheel(
          canvas,
          center.translate(0, size.height * 0.06),
          size.width * 0.24,
        );
        final tp = TextPainter(
          text: TextSpan(
            text: '+4',
            style: TextStyle(
              color: AppTheme.violet,
              fontSize: size.width * 0.28,
              fontWeight: FontWeight.w900,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, center - Offset(tp.width / 2, size.height * 0.28));
      case CardAction.number:
        break;
    }
  }

  void _drawMiniRect(Canvas canvas, Offset c, Size size, Color color) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: c,
        width: size.width * 0.22,
        height: size.height * 0.2,
      ),
      const Radius.circular(3),
    );
    canvas.drawRRect(rect, Paint()..color = color.withValues(alpha: 0.9));
  }

  void _drawWildWheel(Canvas canvas, Offset center, double radius) {
    const colors = [
      AppTheme.cardRed,
      AppTheme.cardBlue,
      AppTheme.cardGreen,
      AppTheme.cardYellow,
    ];
    for (var i = 0; i < 4; i++) {
      final path = Path()
        ..moveTo(center.dx, center.dy)
        ..arcTo(
          Rect.fromCircle(center: center, radius: radius),
          -math.pi / 2 + i * math.pi / 2,
          math.pi / 2,
          false,
        )
        ..close();
      canvas.drawPath(path, Paint()..color = colors[i]);
    }
  }

  void _drawSuitMarks(Canvas canvas, Size size, SuitColor suit) {
    final count = switch (suit) {
      SuitColor.red => 1,
      SuitColor.blue => 2,
      SuitColor.green => 3,
      SuitColor.yellow => 4,
    };
    final paint = Paint()..color = AppTheme.cardInk.withValues(alpha: 0.55);
    final y = size.height * 0.86;
    final startX = size.width / 2 - (count - 1) * 3.5;
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(Offset(startX + i * 7, y), 2.2, paint);
    }
  }

  String _symbol(CardAction action) => switch (action) {
    CardAction.skip => '⊘',
    CardAction.reverse => '⇄',
    CardAction.drawTwo => '+2',
    CardAction.wild => '★',
    CardAction.wildDrawFour => '+4',
    CardAction.number => '',
  };

  Color _suitColor(SuitColor suit) => switch (suit) {
    SuitColor.red => AppTheme.cardRed,
    SuitColor.blue => AppTheme.cardBlue,
    SuitColor.green => AppTheme.cardGreen,
    SuitColor.yellow => AppTheme.cardYellow,
  };

  @override
  bool shouldRepaint(covariant CardFacePainter oldDelegate) =>
      oldDelegate.data != data;
}

class CardBackPainter extends CustomPainter {
  const CardBackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(AppTheme.cardRadius),
    );

    canvas.drawRRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [AppTheme.cardBackA, AppTheme.cardBackB, AppTheme.cardBackC],
        ).createShader(Offset.zero & size),
    );

    final inset = RRect.fromRectAndRadius(
      Rect.fromLTWH(
        size.width * 0.08,
        size.height * 0.08,
        size.width * 0.84,
        size.height * 0.84,
      ),
      const Radius.circular(AppTheme.cardRadius - 2),
    );
    canvas.drawRRect(
      inset,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = AppTheme.electric.withValues(alpha: 0.7),
    );

    // Neon diamond motif
    final c = Offset(size.width / 2, size.height / 2);
    final path = Path()
      ..moveTo(c.dx, c.dy - size.height * 0.18)
      ..lineTo(c.dx + size.width * 0.22, c.dy)
      ..lineTo(c.dx, c.dy + size.height * 0.18)
      ..lineTo(c.dx - size.width * 0.22, c.dy)
      ..close();
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = AppTheme.violet,
    );
    canvas.drawCircle(
      c,
      size.width * 0.08,
      Paint()..color = AppTheme.electric.withValues(alpha: 0.85),
    );

    final brand = TextPainter(
      text: TextSpan(
        text: AppTheme.brand,
        style: TextStyle(
          color: AppTheme.text.withValues(alpha: 0.9),
          fontSize: size.width * 0.18,
          fontWeight: FontWeight.w800,
          letterSpacing: 2,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    brand.paint(
      canvas,
      Offset((size.width - brand.width) / 2, size.height * 0.72),
    );
  }

  @override
  bool shouldRepaint(covariant CardBackPainter oldDelegate) => false;
}
