import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';

/// Fan-shaped interactive hand with selection lift.
class FanHand extends StatelessWidget {
  const FanHand({
    super.key,
    required this.cards,
    required this.selectedId,
    required this.playableIds,
    required this.onSelect,
    this.highlightPlayable = true,
  });

  final List<({String id, CardData data})> cards;
  final String? selectedId;
  final Set<String> playableIds;
  final ValueChanged<String> onSelect;
  final bool highlightPlayable;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) return const SizedBox(height: 110);
    final n = cards.length;
    final narrow = MediaQuery.sizeOf(context).width < 700;
    final baseW = n > 14 ? 44.0 : (narrow ? 50.0 : 58.0);
    final spread = (n > 1) ? (n > 12 ? 0.045 : 0.055) : 0.0;

    return SizedBox(
      height: narrow ? 108 : 124,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: n,
        itemBuilder: (context, index) {
          final item = cards[index];
          final mid = (n - 1) / 2;
          final angle = FxPrefs.reduced.value ? 0.0 : (index - mid) * spread;
          final playable = playableIds.contains(item.id);
          final selected = selectedId == item.id;
          return Transform.translate(
            offset: Offset(
              0,
              selected ? -14 : (playable && highlightPlayable ? -5 : 0),
            ),
            child: Transform.rotate(
              angle: angle,
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: EdgeInsets.only(right: n > 12 ? 2 : 5),
                child: GameCard(
                  width: baseW,
                  data: item.data,
                  selected: selected,
                  playable: playable && highlightPlayable,
                  dimmed:
                      highlightPlayable && playableIds.isNotEmpty && !playable,
                  onTap: () => onSelect(item.id),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Simple flight tween for draw/play presentation (non-blocking).
class FlyingCard extends StatelessWidget {
  const FlyingCard({
    super.key,
    required this.data,
    required this.progress,
    required this.from,
    required this.to,
  });

  final CardData data;
  final double progress;
  final Offset from;
  final Offset to;

  @override
  Widget build(BuildContext context) {
    final t = Curves.easeInOutCubic.transform(progress.clamp(0.0, 1.0));
    final pos = Offset.lerp(from, to, t)!;
    return Positioned(
      left: pos.dx,
      top: pos.dy,
      child: Opacity(
        opacity: 1 - t * 0.15,
        child: Transform.rotate(
          angle: t * 0.4,
          child: GameCard(width: 48, data: data),
        ),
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
            (1 - _c.value) * 6 * ((_c.value * 16).floor().isEven ? 1 : -1);
        return Transform.translate(offset: Offset(dx, 0), child: child);
      },
      child: widget.child,
    );
  }
}
