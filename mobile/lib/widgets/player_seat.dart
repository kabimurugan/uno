import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';
import 'game_card.dart';

/// Places opponent seats along the left/top/right edges of the table.
List<Alignment> seatAlignments(int opponentCount) {
  if (opponentCount <= 0) return const [];
  if (opponentCount == 1) return const [Alignment(0, -0.90)];
  if (opponentCount == 2) {
    return const [Alignment(-0.82, -0.45), Alignment(0.82, -0.45)];
  }
  if (opponentCount == 3) {
    // Classic 4-player layout matching the reference screenshot:
    // Left opponent, Top-Right/Top opponent, Right opponent.
    return const [
      Alignment(-0.92, -0.35),
      Alignment(0.08, -0.92),
      Alignment(0.92, -0.35),
    ];
  }
  return List.generate(opponentCount, (i) {
    final t = i / (opponentCount - 1);
    final x = -0.92 + t * 1.84;
    final y = -0.92 + math.sin(t * math.pi) * 0.25;
    return Alignment(x.clamp(-0.96, 0.96), y.clamp(-0.96, -0.42));
  });
}

/// Comic-arcade player seat with square framed portrait, bold nameplate,
/// starburst active-turn glow, card-count box, and fanned UNO card backs.
class PlayerSeat extends StatelessWidget {
  const PlayerSeat({
    super.key,
    required this.name,
    required this.cardCount,
    this.avatarIndex = 0,
    this.isActive = false,
    this.isHost = false,
    this.isYou = false,
    this.saidUno = false,
    this.isCatchable = false,
    this.onCatch,
    this.connected = true,
    this.compact = false,
    this.showMiniCards = true,
    this.fanAngle = 0,
  });

  final String name;
  final int cardCount;
  final int avatarIndex;
  final bool isActive;
  final bool isHost;
  final bool isYou;
  final bool saidUno;
  final bool isCatchable;
  final VoidCallback? onCatch;
  final bool connected;
  final bool compact;
  final bool showMiniCards;
  final double fanAngle;

  @override
  Widget build(BuildContext context) {
    final short = name.length > 10 ? '${name.substring(0, 9)}…' : name;
    final (avatarColor, avatarIcon) =
        AppTheme.avatars[avatarIndex.abs() % AppTheme.avatars.length];

    return Opacity(
      opacity: connected ? 1 : 0.45,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ComicAvatarCard(
            name: short,
            cardCount: cardCount,
            color: avatarColor,
            icon: avatarIcon,
            isActive: isActive,
            isYou: isYou,
            saidUno: saidUno,
            isCatchable: isCatchable,
            onCatch: onCatch,
            compact: compact,
          ),
          if (showMiniCards && cardCount > 0) ...[
            const SizedBox(height: 4),
            Transform.rotate(
              angle: fanAngle,
              child: _UnoCardBackFan(
                count: cardCount,
                compact: compact,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ComicAvatarCard extends StatefulWidget {
  const _ComicAvatarCard({
    required this.name,
    required this.cardCount,
    required this.color,
    required this.icon,
    required this.isActive,
    required this.isYou,
    required this.saidUno,
    required this.isCatchable,
    required this.onCatch,
    required this.compact,
  });

  final String name;
  final int cardCount;
  final Color color;
  final IconData icon;
  final bool isActive;
  final bool isYou;
  final bool saidUno;
  final bool isCatchable;
  final VoidCallback? onCatch;
  final bool compact;

  @override
  State<_ComicAvatarCard> createState() => _ComicAvatarCardState();
}

class _ComicAvatarCardState extends State<_ComicAvatarCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 950),
  );

  @override
  void initState() {
    super.initState();
    FxPrefs.reduced.addListener(_sync);
    _sync();
  }

  @override
  void didUpdateWidget(covariant _ComicAvatarCard old) {
    super.didUpdateWidget(old);
    if (old.isActive != widget.isActive) _sync();
  }

  void _sync() {
    if (!mounted) return;
    if (widget.isActive && !FxPrefs.reduced.value) {
      if (!_pulse.isAnimating) _pulse.repeat(reverse: true);
    } else {
      _pulse
        ..stop()
        ..value = 0;
    }
  }

  @override
  void dispose() {
    FxPrefs.reduced.removeListener(_sync);
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final boxSize = widget.compact ? 34.0 : 42.0;

    final badge = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Nameplate banner (cyan/teal style matching screenshot)
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: widget.compact ? 6 : 8,
            vertical: 2,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: widget.isActive
                  ? const [Color(0xFFFFD646), Color(0xFFFF8E1C)]
                  : const [Color(0xFF1CB7D4), Color(0xFF0E6C88)],
            ),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.black, width: 1.4),
            boxShadow: const [
              BoxShadow(color: Colors.black54, offset: Offset(1, 2)),
            ],
          ),
          child: Text(
            widget.isYou ? '${widget.name} (YOU)' : widget.name,
            style: TextStyle(
              color: widget.isActive ? Colors.black : Colors.white,
              fontSize: widget.compact ? 9.5 : 10.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.3,
            ),
          ),
        ),
        const SizedBox(height: 2),
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Framed Comic Portrait
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: boxSize,
                  height: boxSize,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        widget.color,
                        Color.lerp(widget.color, Colors.black, 0.45)!,
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white,
                      width: widget.compact ? 2.0 : 2.5,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black87,
                        offset: Offset(2, 2),
                        blurRadius: 3,
                      ),
                    ],
                  ),
                  child: Icon(
                    widget.icon,
                    color: Colors.white,
                    size: widget.compact ? 20 : 24,
                  ),
                ),
                if (widget.isActive && !widget.isYou)
                  Positioned(
                    bottom: -8,
                    left: -2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1.5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD646),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: Colors.black, width: 1.2),
                      ),
                      child: const Text(
                        'PLAYING…',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 7.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                if (widget.saidUno && widget.cardCount == 1)
                  Positioned(
                    top: -6,
                    left: -6,
                    child: Transform.rotate(
                      angle: -0.18,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFD426),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.black, width: 1.3),
                        ),
                        child: const Text(
                          'UNO!',
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 8,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (widget.isCatchable && widget.onCatch != null)
                  Positioned(
                    bottom: -8,
                    left: -4,
                    child: GestureDetector(
                      onTap: widget.onCatch,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.danger,
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                        child: const Text(
                          'CATCH +2',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(width: 4),
            // Crisp Card Count Box
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: widget.compact ? 5 : 6,
                vertical: widget.compact ? 2 : 3,
              ),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: Colors.black, width: 1.5),
                boxShadow: const [
                  BoxShadow(color: Colors.black54, offset: Offset(1, 2)),
                ],
              ),
              child: Text(
                '${widget.cardCount}',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: widget.compact ? 11 : 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ],
    );

    if (!widget.isActive) return badge;

    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, child) {
        final glow = FxPrefs.reduced.value ? 0.6 : 0.45 + _pulse.value * 0.45;
        return Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            // Golden comic starburst aura behind active player
            Positioned.fill(
              child: IgnorePointer(
                child: Transform.scale(
                  scale: 1.45 + (FxPrefs.reduced.value ? 0 : _pulse.value * 0.14),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          const Color(0xFFFFF2A6).withValues(alpha: glow),
                          const Color(0xFFFF8800).withValues(alpha: glow * 0.55),
                          Colors.transparent,
                        ],
                        stops: const [0.0, 0.48, 1.0],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            child!,
          ],
        );
      },
      child: badge,
    );
  }
}

/// Fanned UNO card backs sitting in front of each opponent around the table.
class _UnoCardBackFan extends StatelessWidget {
  const _UnoCardBackFan({required this.count, required this.compact});
  final int count;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final shown = math.min(count, 7);
    final cw = compact ? 18.0 : 24.0;
    final step = compact ? 8.5 : 11.5;
    final ch = cw / AppTheme.cardAspect;

    return SizedBox(
      width: (shown - 1) * step + cw + 8,
      height: ch + 6,
      child: Stack(
        alignment: Alignment.center,
        children: [
          for (var i = 0; i < shown; i++)
            Positioned(
              left: i * step + 4,
              child: Transform.rotate(
                angle: (i - (shown - 1) / 2) * 0.08,
                alignment: Alignment.bottomCenter,
                child: GameCard(
                  width: cw,
                  faceUp: false,
                  data: const CardData.number(SuitColor.red, 1),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 3D isometric stacked Draw Deck resting on the upper-left side of the table.
class StackedDrawDeck extends StatelessWidget {
  const StackedDrawDeck({
    super.key,
    required this.width,
    required this.canDraw,
    this.badgeText,
    this.onTap,
  });

  final double width;
  final bool canDraw;
  final String? badgeText;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final h = width / AppTheme.cardAspect;
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // 3D stacked paper depth slab beneath the top card
          Transform.translate(
            offset: const Offset(4, 7),
            child: Container(
              width: width,
              height: h,
              decoration: BoxDecoration(
                color: const Color(0xFFD6D3C9),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black, width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Colors.black54,
                    blurRadius: 8,
                    offset: Offset(4, 6),
                  ),
                ],
              ),
            ),
          ),
          Transform.translate(
            offset: const Offset(2, 3.5),
            child: Container(
              width: width,
              height: h,
              decoration: BoxDecoration(
                color: const Color(0xFFECEAE2),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.black54, width: 1.0),
              ),
            ),
          ),
          GameCard(
            width: width,
            faceUp: false,
            glowColor: canDraw ? const Color(0xFFFFD646) : null,
            badgeText: badgeText,
            data: const CardData.number(SuitColor.blue, 1),
          ),
        ],
      ),
    );
  }
}

class DirectionChevrons extends StatelessWidget {
  const DirectionChevrons({super.key, required this.direction});

  final int direction;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          direction >= 0
              ? Icons.rotate_right_rounded
              : Icons.rotate_left_rounded,
          color: AppTheme.electricSoft,
          size: 20,
        ),
      ],
    );
  }
}

/// Bold curved comic-style directional arrows orbiting the center discard pile.
class TableDirectionRing extends StatefulWidget {
  const TableDirectionRing({
    super.key,
    required this.direction,
    required this.color,
    required this.width,
    required this.height,
  });

  final int direction;
  final Color color;
  final double width;
  final double height;

  @override
  State<TableDirectionRing> createState() => _TableDirectionRingState();
}

class _TableDirectionRingState extends State<TableDirectionRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 7),
  );

  @override
  void initState() {
    super.initState();
    FxPrefs.reduced.addListener(_sync);
    FxPrefs.quality.addListener(_sync);
    _sync();
  }

  void _sync() {
    if (!mounted) return;
    if (!FxPrefs.reduced.value &&
        FxPrefs.quality.value != GraphicsQuality.low) {
      if (!_spin.isAnimating) _spin.repeat();
    } else {
      _spin.stop();
    }
  }

  @override
  void dispose() {
    FxPrefs.reduced.removeListener(_sync);
    FxPrefs.quality.removeListener(_sync);
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _spin,
          builder: (context, _) {
            final phase = FxPrefs.reduced.value ? 0.0 : _spin.value;
            return CustomPaint(
              size: Size(widget.width, widget.height),
              painter: _ComicArrowsPainter(
                phase: widget.direction >= 0 ? phase : -phase,
                direction: widget.direction,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ComicArrowsPainter extends CustomPainter {
  _ComicArrowsPainter({
    required this.phase,
    required this.direction,
  });

  final double phase;
  final int direction;

  @override
  void paint(Canvas canvas, Size size) {
    final rx = size.width * 0.48;
    final ry = size.height * 0.46;
    final cx = size.width / 2;
    final cy = size.height / 2;

    // Two large bold orange-amber curved comic arrows orbiting the discard pile
    for (var i = 0; i < 2; i++) {
      final baseTheta = (phase * math.pi * 2) + i * math.pi;
      const sweep = math.pi * 0.68;

      // Build thick tapered ribbon arc
      final outerPts = <Offset>[];
      final innerPts = <Offset>[];
      const steps = 16;
      for (var s = 0; s <= steps; s++) {
        final u = s / steps;
        final theta = baseTheta + u * sweep * direction;
        final halfThick = 2.0 + u * 6.5;
        final ox = cx + (rx + halfThick) * math.cos(theta);
        final oy = cy + (ry + halfThick * 0.8) * math.sin(theta);
        final ix = cx + (rx - halfThick) * math.cos(theta);
        final iy = cy + (ry - halfThick * 0.8) * math.sin(theta);
        outerPts.add(Offset(ox, oy));
        innerPts.add(Offset(ix, iy));
      }

      // Arrowhead at the leading tip (u == 1.0)
      final tipTheta = baseTheta + sweep * direction;
      final tipPt = Offset(
        cx + rx * math.cos(tipTheta + 0.17 * direction),
        cy + ry * math.sin(tipTheta + 0.17 * direction),
      );
      final wingOut = Offset(
        cx + (rx + 18) * math.cos(tipTheta - 0.03 * direction),
        cy + (ry + 15) * math.sin(tipTheta - 0.03 * direction),
      );
      final wingIn = Offset(
        cx + (rx - 18) * math.cos(tipTheta - 0.03 * direction),
        cy + (ry - 15) * math.sin(tipTheta - 0.03 * direction),
      );

      final path = Path()..moveTo(outerPts.first.dx, outerPts.first.dy);
      for (final p in outerPts.skip(1)) {
        path.lineTo(p.dx, p.dy);
      }
      path
        ..lineTo(wingOut.dx, wingOut.dy)
        ..lineTo(tipPt.dx, tipPt.dy)
        ..lineTo(wingIn.dx, wingIn.dy);
      for (final p in innerPts.reversed) {
        path.lineTo(p.dx, p.dy);
      }
      path.close();

      // Drop shadow
      canvas.drawPath(
        path.shift(const Offset(0, 4)),
        Paint()..color = Colors.black.withValues(alpha: 0.45),
      );

      // Vibrant orange-gold fill
      canvas.drawPath(
        path,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFCF40), Color(0xFFFF7A18)],
          ).createShader(Offset.zero & size),
      );

      // Bold black comic outline
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeJoin = StrokeJoin.round
          ..color = Colors.black,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ComicArrowsPainter old) =>
      old.phase != phase || old.direction != direction;
}
