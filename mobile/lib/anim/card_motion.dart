import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';

/// Fan-shaped interactive hand with vertical swipe-to-play, tap selection,
/// responsive sizing, and staggered dealing reveal.
class FanHand extends StatelessWidget {
  const FanHand({
    super.key,
    required this.cards,
    required this.selectedId,
    required this.playableIds,
    required this.onSelect,
    this.onInvalidTap,
    this.onCardDragStart,
    this.onCardDragUpdate,
    this.onCardDragEnd,
    this.draggingCardId,
    this.hiddenCardId,
    this.drawnCardId,
    this.maxVisibleCount,
    this.highlightPlayable = true,
  });

  final List<({String id, CardData data})> cards;
  final String? selectedId;
  final Set<String> playableIds;
  final ValueChanged<String> onSelect;
  final ValueChanged<String>? onInvalidTap;
  final void Function(String id, CardData data, Offset globalPos)?
      onCardDragStart;
  final void Function(Offset globalPos, Offset delta)? onCardDragUpdate;
  final void Function(Offset velocity)? onCardDragEnd;
  final String? draggingCardId;
  final String? hiddenCardId;
  final String? drawnCardId;
  final int? maxVisibleCount;
  final bool highlightPlayable;

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final narrow = MediaQuery.sizeOf(context).width < 700 || screenH < 390;
    final handHeight = narrow ? 104.0 : 126.0;

    final baseCards = hiddenCardId == null
        ? cards
        : cards.where((c) => c.id != hiddenCardId).toList();
    final visibleCards =
        maxVisibleCount == null || maxVisibleCount! >= baseCards.length
        ? baseCards
        : baseCards.take(maxVisibleCount!.clamp(0, baseCards.length)).toList();

    if (visibleCards.isEmpty) return SizedBox(height: handHeight);

    return LayoutBuilder(
      builder: (context, constraints) {
        final n = visibleCards.length;
        final maxCardW = narrow ? 54.0 : 64.0;
        final minCardW = 44.0;
        final availW = constraints.maxWidth - 16;
        final idealW = (availW / math.max(n, 4) * 1.15).clamp(minCardW, maxCardW);
        final cardW = n > 11 ? (narrow ? 48.0 : 56.0) : idealW;
        final overlapGap = n <= 6 ? 6.0 : (n <= 10 ? 2.0 : -8.0);
        final spread = n > 1 ? (n > 10 ? 0.032 : 0.048) : 0.0;
        final totalContentW = n * cardW + (n - 1) * overlapGap;
        final useCenter = totalContentW <= availW;

        Widget buildCard(int index) {
          final item = visibleCards[index];
          final mid = (n - 1) / 2;
          final angle = FxPrefs.reduced.value ? 0.0 : (index - mid) * spread;
          final archY = FxPrefs.reduced.value
              ? 0.0
              : ((index - mid).abs() * (n > 8 ? 0.9 : 1.4));
          final playable = playableIds.contains(item.id);
          final selected = selectedId == item.id;
          final isNew = drawnCardId != null && drawnCardId == item.id;
          final isDragging = draggingCardId == item.id;

          return Transform.translate(
            offset: Offset(
              0,
              archY + (selected ? -10 : (playable && highlightPlayable ? -3 : 0)),
            ),
            child: Transform.rotate(
              angle: angle,
              alignment: Alignment.bottomCenter,
              child: GestureDetector(
                onVerticalDragStart: onCardDragStart == null
                    ? null
                    : (d) => onCardDragStart!(
                        item.id,
                        item.data,
                        d.globalPosition,
                      ),
                onVerticalDragUpdate: onCardDragUpdate == null
                    ? null
                    : (d) => onCardDragUpdate!(d.globalPosition, d.delta),
                onVerticalDragEnd: onCardDragEnd == null
                    ? null
                    : (d) => onCardDragEnd!(d.velocity.pixelsPerSecond),
                onVerticalDragCancel: onCardDragEnd == null
                    ? null
                    : () => onCardDragEnd!(Offset.zero),
                child: Opacity(
                  opacity: isDragging ? 0.15 : 1.0,
                  child: GameCard(
                    width: cardW,
                    data: item.data,
                    selected: selected,
                    playable: playable && highlightPlayable,
                    dimmed:
                        highlightPlayable && playableIds.isNotEmpty && !playable,
                    badgeText: isNew ? 'NEW' : null,
                    onTap: () {
                      if (highlightPlayable &&
                          !playable &&
                          onInvalidTap != null) {
                        onInvalidTap!(item.id);
                        return;
                      }
                      onSelect(item.id);
                    },
                  ),
                ),
              ),
            ),
          );
        }

        if (useCenter) {
          return SizedBox(
            height: handHeight,
            child: Center(
              child: Padding(
                padding: const EdgeInsets.only(top: 18),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < n; i++)
                      Padding(
                        padding: EdgeInsets.only(
                          right: i < n - 1 ? math.max(0, overlapGap) : 0,
                        ),
                        child: buildCard(i),
                      ),
                  ],
                ),
              ),
            ),
          );
        }

        return SizedBox(
          height: handHeight,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.only(left: 10, right: 10, top: 18),
            itemCount: n,
            itemBuilder: (context, index) {
              return Align(
                widthFactor: overlapGap < 0 ? 0.84 : null,
                alignment: Alignment.bottomCenter,
                child: Padding(
                  padding: EdgeInsets.only(
                    right: overlapGap > 0 && index < n - 1 ? overlapGap : 0,
                  ),
                  child: buildCard(index),
                ),
              );
            },
          ),
        );
      },
    );
  }
}

/// Animated riffle-shuffle deck shown at the start of a match.
class ShuffleDeckWidget extends StatefulWidget {
  const ShuffleDeckWidget({super.key, required this.width});
  final double width;

  @override
  State<ShuffleDeckWidget> createState() => _ShuffleDeckWidgetState();
}

class _ShuffleDeckWidgetState extends State<ShuffleDeckWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 460),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        final t = Curves.easeInOutCubic.transform(_c.value);
        final split = math.sin(t * math.pi) * (widget.width * 0.42);
        return SizedBox(
          width: widget.width * 1.9,
          height: widget.width / AppTheme.cardAspect + 8,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Transform.translate(
                offset: Offset(-split, -t * 3),
                child: Transform.rotate(
                  angle: -0.08 * math.sin(t * math.pi),
                  child: GameCard(
                    width: widget.width,
                    faceUp: false,
                    data: const CardData.number(SuitColor.blue, 1),
                  ),
                ),
              ),
              Transform.translate(
                offset: Offset(split, t * 3),
                child: Transform.rotate(
                  angle: 0.08 * math.sin(t * math.pi),
                  child: GameCard(
                    width: widget.width,
                    faceUp: false,
                    data: const CardData.number(SuitColor.red, 1),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Flight specification for smooth card transitions across the arena.
class CardFlightSpec {
  CardFlightSpec({
    required this.id,
    required this.data,
    required this.from,
    required this.to,
    this.faceUp = true,
    this.delay = Duration.zero,
    this.duration = const Duration(milliseconds: 220),
  });

  final int id;
  final CardData data;
  final Alignment from;
  final Alignment to;
  final bool faceUp;
  final Duration delay;
  final Duration duration;
}

/// Animated flying card across fractional arena coordinates (non-blocking).
class FlyingCardWidget extends StatefulWidget {
  const FlyingCardWidget({
    super.key,
    required this.spec,
    required this.areaSize,
    required this.onComplete,
  });

  final CardFlightSpec spec;
  final Size areaSize;
  final VoidCallback onComplete;

  @override
  State<FlyingCardWidget> createState() => _FlyingCardWidgetState();
}

class _FlyingCardWidgetState extends State<FlyingCardWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: widget.spec.duration,
  );
  bool _started = false;

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onComplete();
    });
    if (widget.spec.delay == Duration.zero) {
      _started = true;
      _c.forward();
    } else {
      Future<void>.delayed(widget.spec.delay, () {
        if (!mounted) return;
        setState(() => _started = true);
        _c.forward();
      });
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_started) return const SizedBox.shrink();
    final startPx = widget.spec.from.alongSize(widget.areaSize);
    final endPx = widget.spec.to.alongSize(widget.areaSize);
    const cardW = 48.0;

    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final t = Curves.easeOutQuart.transform(_c.value);
        final arcLift = math.sin(t * math.pi) * 20;
        final pos =
            Offset.lerp(startPx, endPx, t)! - Offset(cardW / 2, 34 + arcLift);
        final scale = 0.86 + math.sin(t * math.pi) * 0.2;
        final angle = (1 - t) * -0.22 + t * 0.1;
        return Positioned(
          left: pos.dx,
          top: pos.dy,
          child: IgnorePointer(
            child: Opacity(
              opacity:
                  (1.0 - (t > 0.85 ? (t - 0.85) * 4 : 0.0)).clamp(0.0, 1.0),
              child: Transform.rotate(
                angle: angle,
                child: Transform.scale(scale: scale, child: child),
              ),
            ),
          ),
        );
      },
      child: GameCard(
        width: cardW,
        faceUp: widget.spec.faceUp,
        data: widget.spec.data,
      ),
    );
  }
}

class CardShake extends StatefulWidget {
  const CardShake({super.key, required this.child, required this.trigger});

  final Widget child;
  final int trigger;

  @override
  State<CardShake> createState() => _CardShakeState();
}

class _CardShakeState extends State<CardShake>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: AppTheme.durNormal,
  );

  @override
  void didUpdateWidget(covariant CardShake oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.trigger != widget.trigger && widget.trigger > 0) {
      _c.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, child) {
        final dx =
            (1 - _c.value) * 7 * ((_c.value * 18).floor().isEven ? 1 : -1);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
