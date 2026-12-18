import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';

enum SuitColor { red, blue, green, yellow }

enum CardAction { number, skip, reverse, drawTwo, wild, wildDrawFour }

/// Immutable playable-card model.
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
    this.glowColor,
    this.badgeText,
    this.onTap,
  });

  final CardData data;
  final double width;
  final bool faceUp;
  final bool selected;
  final bool playable;
  final bool dimmed;
  final Color? glowColor;
  final String? badgeText;
  final VoidCallback? onTap;

  double get height => width / AppTheme.cardAspect;

  @override
  Widget build(BuildContext context) {
    final card = RepaintBoundary(
      child: SizedBox(
        width: width,
        height: height,
        child: CustomPaint(
          painter: faceUp
              ? CardFacePainter(data: data)
              : const CardBackPainter(),
        ),
      ),
    );

    final highlightColor =
        glowColor ?? (selected ? AppTheme.gold : AppTheme.electricSoft);

    return Semantics(
      button: onTap != null,
      label: faceUp ? _label(data) : 'Card back',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedOpacity(
          duration: FxPrefs.reduced.value ? Duration.zero : AppTheme.durFast,
          opacity: dimmed ? 0.48 : 1,
          child: AnimatedContainer(
            duration: FxPrefs.reduced.value
                ? Duration.zero
                : AppTheme.durNormal,
            curve: AppTheme.curveSnap,
            transform: Matrix4.translationValues(
              0,
              selected ? -16 : (playable ? -5 : 0),
              0,
            ),
            transformAlignment: Alignment.center,
            decoration:
                (selected || playable || glowColor != null) &&
                    !FxPrefs.reduced.value
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(
                      AppTheme.cardRadius + 2,
                    ),
                    border: selected
                        ? Border.all(color: AppTheme.gold, width: 2.2)
                        : (playable
                              ? Border.all(
                                  color: Colors.white.withValues(alpha: 0.78),
                                  width: 1.5,
                                )
                              : null),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.52),
                        blurRadius: selected ? 14 : 8,
                        offset: const Offset(0, 6),
                      ),
                      BoxShadow(
                        color: highlightColor.withValues(
                          alpha: selected ? 0.45 : 0.25,
                        ),
                        blurRadius: selected ? 14 : 8,
                      ),
                    ],
                  )
                : null,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                card,
                if (badgeText != null)
                  Positioned(
                    top: -6,
                    right: -4,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.electricSoft, AppTheme.goldDeep],
                        ),
                        borderRadius: BorderRadius.circular(
                          AppTheme.radiusPill,
                        ),
                        border: Border.all(color: Colors.white, width: 0.8),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.45),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        badgeText!,
                        style: const TextStyle(
                          color: AppTheme.navyDeep,
                          fontSize: 8,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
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

/// Authentic UNO card face painter: crisp white border, traditional suit colours,
/// tilted white center oval, corner indices, and classic action symbols.
class CardFacePainter extends CustomPainter {
  const CardFacePainter({required this.data});

  final CardData data;

  // Classic authentic UNO palette
  static const _unoRed = Color(0xFFE32227);
  static const _unoRedDark = Color(0xFFB31217);
  static const _unoBlue = Color(0xFF0066CC);
  static const _unoBlueDark = Color(0xFF004799);
  static const _unoGreen = Color(0xFF1F9D46);
  static const _unoGreenDark = Color(0xFF126E2D);
  static const _unoYellow = Color(0xFFF6C300);
  static const _unoYellowDark = Color(0xFFD19600);
  static const _unoBlack = Color(0xFF16181E);
  static const _unoBlackDark = Color(0xFF0B0C10);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outerRadius = math.max(8.0, size.width * 0.15);
    final outer = RRect.fromRectAndRadius(rect, Radius.circular(outerRadius));

    // Drop shadow
    canvas.drawRRect(
      outer.shift(const Offset(0, 3)),
      Paint()..color = Colors.black.withValues(alpha: 0.42),
    );

    // Traditional white UNO outer border
    canvas.drawRRect(
      outer,
      Paint()..color = const Color(0xFFFCFCFA),
    );

    final pad = math.max(3.0, size.width * 0.068);
    final innerRect = rect.deflate(pad);
    final inner = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(math.max(4.5, outerRadius - pad * 0.65)),
    );

    final (light, dark) = data.isWild
        ? (_unoBlack, _unoBlackDark)
        : _unoColors(data.suit!);

    canvas.drawRRect(
      inner,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [light, dark],
        ).createShader(innerRect),
    );

    // Subtle gloss sheen on card face
    canvas.save();
    canvas.clipRRect(inner);
    canvas.drawCircle(
      Offset(size.width * 0.24, size.height * 0.16),
      size.width * 0.62,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: 0.2), Colors.transparent],
        ).createShader(
          Rect.fromCircle(
            center: Offset(size.width * 0.24, size.height * 0.16),
            radius: size.width * 0.62,
          ),
        ),
    );

    // Traditional tilted UNO white central oval
    final center = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-0.34);
    final ovalRect = Rect.fromCenter(
      center: Offset.zero,
      width: size.width * 0.78,
      height: size.height * 0.56,
    );

    if (data.isWild) {
      // Classic Wild oval is either crisp white ring around 4 quadrants or white oval
      canvas.drawOval(
        ovalRect.inflate(1.5),
        Paint()..color = Colors.white,
      );
      if (data.action == CardAction.wild) {
        _drawUnoWildOval(canvas, ovalRect);
      } else {
        canvas.drawOval(
          ovalRect,
          Paint()..color = Colors.white,
        );
      }
    } else {
      // Suit-colored card has classic white tilted oval outline with rich inner tint
      canvas.drawOval(
        ovalRect,
        Paint()..color = Colors.white,
      );
      canvas.drawOval(
        ovalRect.deflate(math.max(2.2, size.width * 0.048)),
        Paint()..color = light,
      );
    }
    canvas.restore();
    canvas.restore();

    if (data.action == CardAction.number) {
      _drawCenterNumber(canvas, center, '${data.value}', size);
      _drawCorner(canvas, size, '${data.value}', top: true);
      _drawCorner(canvas, size, '${data.value}', top: false);
    } else {
      _drawCenterAction(canvas, size, center, data.action, light);
      final sym = _cornerSymbol(data.action);
      _drawCorner(canvas, size, sym, top: true, isSymbol: true);
      _drawCorner(canvas, size, sym, top: false, isSymbol: true);
    }

    // Subtle accessibility suit pips near bottom-center
    if (!data.isWild) {
      _drawSuitMarks(canvas, size, data.suit!);
    }

    // Crisp outer card edge
    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.black.withValues(alpha: 0.25),
    );
  }

  void _drawUnoWildOval(Canvas canvas, Rect ovalRect) {
    canvas.save();
    canvas.clipPath(Path()..addOval(ovalRect));
    final cx = ovalRect.center.dx;
    final cy = ovalRect.center.dy;
    final hw = ovalRect.width;
    final hh = ovalRect.height;
    canvas.drawRect(
      Rect.fromLTWH(cx - hw, cy - hh, hw, hh),
      Paint()..color = _unoRed,
    );
    canvas.drawRect(
      Rect.fromLTWH(cx, cy - hh, hw, hh),
      Paint()..color = _unoBlue,
    );
    canvas.drawRect(
      Rect.fromLTWH(cx - hw, cy, hw, hh),
      Paint()..color = _unoYellow,
    );
    canvas.drawRect(
      Rect.fromLTWH(cx, cy, hw, hh),
      Paint()..color = _unoGreen,
    );
    canvas.restore();
  }

  void _drawCenterNumber(Canvas canvas, Offset center, String text, Size size) {
    final fontSize = size.height * 0.4;
    // Bold black UNO-style drop shadow behind white numeral
    final shadowTp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.black.withValues(alpha: 0.82),
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    shadowTp.paint(
      canvas,
      center -
          Offset(shadowTp.width / 2, shadowTp.height / 2) +
          Offset(size.width * 0.035, size.width * 0.045),
    );

    final tp = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: Colors.white,
          fontSize: fontSize,
          fontWeight: FontWeight.w900,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));

    if (text == '6' || text == '9') {
      final barW = tp.width * 0.65;
      final barY = center.dy + tp.height * 0.44;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(center.dx + 1, barY + 1.5),
            width: barW,
            height: math.max(2.0, size.height * 0.032),
          ),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.black.withValues(alpha: 0.75),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: Offset(center.dx, barY),
            width: barW,
            height: math.max(2.0, size.height * 0.032),
          ),
          const Radius.circular(2),
        ),
        Paint()..color = Colors.white,
      );
    }
  }

  void _drawCorner(
    Canvas canvas,
    Size size,
    String text, {
    required bool top,
    bool isSymbol = false,
  }) {
    final fontSize = size.width * (isSymbol ? 0.19 : 0.25);
    final style = TextStyle(
      color: Colors.white,
      fontSize: fontSize,
      fontWeight: FontWeight.w900,
      height: 1,
      shadows: [
        Shadow(
          color: Colors.black.withValues(alpha: 0.7),
          offset: const Offset(1, 1.2),
          blurRadius: 1,
        ),
      ],
    );
    final tp = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();

    final pos = Offset(size.width * 0.11, size.height * 0.08);
    canvas.save();
    if (!top) {
      canvas.translate(size.width, size.height);
      canvas.rotate(math.pi);
    }
    tp.paint(canvas, pos);
    canvas.restore();
  }

  void _drawCenterAction(
    Canvas canvas,
    Size size,
    Offset center,
    CardAction action,
    Color suitColor,
  ) {
    final strokeW = math.max(2.4, size.width * 0.08);
    switch (action) {
      case CardAction.skip:
        final r = size.width * 0.21;
        final d = r * 0.7;
        // Black drop shadow
        final sh = Paint()
          ..color = Colors.black.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round;
        canvas.drawCircle(center.translate(1.5, 2), r, sh);
        canvas.drawLine(
          center + Offset(-d + 1.5, d + 2),
          center + Offset(d + 1.5, -d + 2),
          sh,
        );

        final p = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round;
        canvas.drawCircle(center, r, p);
        canvas.drawLine(center + Offset(-d, d), center + Offset(d, -d), p);

      case CardAction.reverse:
        _drawReverseArrows(canvas, center.translate(1.5, 2), size, Colors.black.withValues(alpha: 0.65));
        _drawReverseArrows(canvas, center, size, Colors.white);

      case CardAction.drawTwo:
        _drawMiniUnoCard(
          canvas,
          center.translate(-size.width * 0.075, size.height * 0.04),
          size,
          suitColor,
          angle: -0.14,
        );
        _drawMiniUnoCard(
          canvas,
          center.translate(size.width * 0.075, -size.height * 0.04),
          size,
          suitColor,
          angle: 0.14,
        );

      case CardAction.wild:
        // Quadrant oval already drawn in center
        break;

      case CardAction.wildDrawFour:
        _drawMiniUnoCard(
          canvas,
          center.translate(-size.width * 0.13, -size.height * 0.04),
          size,
          _unoYellow,
          angle: -0.18,
          scale: 0.82,
        );
        _drawMiniUnoCard(
          canvas,
          center.translate(-size.width * 0.03, -size.height * 0.09),
          size,
          _unoRed,
          angle: -0.05,
          scale: 0.82,
        );
        _drawMiniUnoCard(
          canvas,
          center.translate(size.width * 0.04, size.height * 0.07),
          size,
          _unoBlue,
          angle: 0.08,
          scale: 0.82,
        );
        _drawMiniUnoCard(
          canvas,
          center.translate(size.width * 0.13, size.height * 0.01),
          size,
          _unoGreen,
          angle: 0.18,
          scale: 0.82,
        );

      case CardAction.number:
        break;
    }
  }

  void _drawReverseArrows(
    Canvas canvas,
    Offset center,
    Size size,
    Color color,
  ) {
    final fill = Paint()..color = color;
    final w = size.width * 0.25;
    final h = size.height * 0.072;

    void arrow(Offset o, bool right) {
      canvas.save();
      canvas.translate(o.dx, o.dy);
      canvas.rotate(-0.22);
      if (!right) canvas.rotate(math.pi);
      final p = Path()
        ..moveTo(-w * 0.55, -h * 0.35)
        ..lineTo(w * 0.15, -h * 0.35)
        ..lineTo(w * 0.15, -h * 0.95)
        ..lineTo(w * 0.65, 0)
        ..lineTo(w * 0.15, h * 0.95)
        ..lineTo(w * 0.15, h * 0.35)
        ..lineTo(-w * 0.55, h * 0.35)
        ..close();
      canvas.drawPath(p, fill);
      canvas.restore();
    }

    arrow(center.translate(-size.width * 0.02, -size.height * 0.065), true);
    arrow(center.translate(size.width * 0.02, size.height * 0.065), false);
  }

  void _drawMiniUnoCard(
    Canvas canvas,
    Offset c,
    Size size,
    Color color, {
    double angle = 0,
    double scale = 1.0,
  }) {
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(angle);
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(
        center: Offset.zero,
        width: size.width * 0.24 * scale,
        height: size.height * 0.24 * scale,
      ),
      const Radius.circular(3.2),
    );
    canvas.drawRRect(
      rect.shift(const Offset(1.2, 1.5)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );
    canvas.drawRRect(rect, Paint()..color = color);
    canvas.drawRRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white,
    );
    canvas.restore();
  }

  void _drawSuitMarks(Canvas canvas, Size size, SuitColor suit) {
    final count = switch (suit) {
      SuitColor.red => 1,
      SuitColor.blue => 2,
      SuitColor.green => 3,
      SuitColor.yellow => 4,
    };
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.9);
    final y = size.height * 0.895;
    final spacing = math.max(4.2, size.width * 0.08);
    final startX = size.width / 2 - (count - 1) * (spacing / 2);
    final r = math.max(1.4, size.width * 0.026);
    for (var i = 0; i < count; i++) {
      canvas.drawCircle(Offset(startX + i * spacing, y), r, paint);
    }
  }

  String _cornerSymbol(CardAction action) => switch (action) {
    CardAction.skip => '⊘',
    CardAction.reverse => '⇄',
    CardAction.drawTwo => '+2',
    CardAction.wild => 'W',
    CardAction.wildDrawFour => '+4',
    CardAction.number => '',
  };

  (Color, Color) _unoColors(SuitColor suit) => switch (suit) {
    SuitColor.red => (_unoRed, _unoRedDark),
    SuitColor.blue => (_unoBlue, _unoBlueDark),
    SuitColor.green => (_unoGreen, _unoGreenDark),
    SuitColor.yellow => (_unoYellow, _unoYellowDark),
  };

  @override
  bool shouldRepaint(covariant CardFacePainter oldDelegate) =>
      oldDelegate.data != data;
}

/// Iconic UNO card back: crisp white border, deep charcoal-black face,
/// tilted crimson oval, and bold yellow-gold tilted "UNO" wordmark.
class CardBackPainter extends CustomPainter {
  const CardBackPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final outerRadius = math.max(8.0, size.width * 0.15);
    final outer = RRect.fromRectAndRadius(rect, Radius.circular(outerRadius));

    canvas.drawRRect(
      outer.shift(const Offset(0, 3)),
      Paint()..color = Colors.black.withValues(alpha: 0.45),
    );

    // Classic white border
    canvas.drawRRect(outer, Paint()..color = const Color(0xFFFCFCFA));

    final pad = math.max(3.0, size.width * 0.068);
    final innerRect = rect.deflate(pad);
    final inner = RRect.fromRectAndRadius(
      innerRect,
      Radius.circular(math.max(4.5, outerRadius - pad * 0.65)),
    );

    canvas.drawRRect(
      inner,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E2028), Color(0xFF0E0F14)],
        ).createShader(innerRect),
    );

    final c = Offset(size.width / 2, size.height / 2);
    canvas.save();
    canvas.translate(c.dx, c.dy);
    canvas.rotate(-0.34);

    final oval = Rect.fromCenter(
      center: Offset.zero,
      width: size.width * 0.78,
      height: size.height * 0.56,
    );
    canvas.drawOval(
      oval,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFE62429), Color(0xFFA81216)],
        ).createShader(oval),
    );
    canvas.drawOval(
      oval,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, size.width * 0.022)
        ..color = Colors.white.withValues(alpha: 0.85),
    );

    final unoShadow = TextPainter(
      text: TextSpan(
        text: 'UNO',
        style: TextStyle(
          color: Colors.black.withValues(alpha: 0.85),
          fontSize: size.width * 0.25,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    unoShadow.paint(
      canvas,
      Offset(-unoShadow.width / 2 + 1.5, -unoShadow.height / 2 + 1.8),
    );

    final uno = TextPainter(
      text: TextSpan(
        text: 'UNO',
        style: TextStyle(
          color: const Color(0xFFFFD426),
          fontSize: size.width * 0.25,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.5,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    uno.paint(canvas, Offset(-uno.width / 2, -uno.height / 2));

    canvas.restore();

    canvas.drawRRect(
      outer,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8
        ..color = Colors.black.withValues(alpha: 0.25),
    );
  }

  @override
  bool shouldRepaint(covariant CardBackPainter oldDelegate) => false;
}
