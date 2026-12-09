import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../theme/app_theme.dart';
import 'controls.dart';

/// Places opponent seats on an arc above the table for 1–9 opponents.
List<Alignment> seatAlignments(int opponentCount) {
  if (opponentCount <= 0) return const [];
  if (opponentCount == 1) return const [Alignment(0, -0.82)];
  return List.generate(opponentCount, (i) {
    final t = i / (opponentCount - 1);
    final x = -0.88 + t * 1.76;
    final y = -0.88 + math.sin(t * math.pi) * 0.28;
    return Alignment(x.clamp(-0.95, 0.95), y.clamp(-0.95, -0.32));
  });
}

class PlayerSeat extends StatelessWidget {
  const PlayerSeat({
    super.key,
    required this.name,
    required this.cardCount,
    this.isActive = false,
    this.isHost = false,
    this.isYou = false,
    this.connected = true,
    this.compact = false,
  });

  final String name;
  final int cardCount;
  final bool isActive;
  final bool isHost;
  final bool isYou;
  final bool connected;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final short = name.length > 10 ? '${name.substring(0, 9)}…' : name;
    return ActivePulse(
      active: isActive,
      child: Opacity(
        opacity: connected ? 1 : 0.45,
        child: PlayerBadge(
          name: short,
          cardCount: cardCount,
          isActive: isActive,
          isHost: isHost,
          isYou: isYou,
          compact: compact,
        ),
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
              ? Icons.keyboard_double_arrow_right_rounded
              : Icons.keyboard_double_arrow_left_rounded,
          color: AppTheme.electricSoft,
          size: 22,
          shadows: AppTheme.neonGlow(AppTheme.electric, blur: 10),
        ),
      ],
    );
  }
}
