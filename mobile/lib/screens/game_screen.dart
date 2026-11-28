import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../nav.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/game_card.dart';
import 'home_screen.dart';
import 'result_screen.dart';
import 'settings_sheet.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.playerName,
    required this.roomCode,
    required this.playerLimit,
    required this.isHost,
  });

  final String playerName;
  final String roomCode;
  final int playerLimit;
  final bool isHost;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final List<CardData> _hand;
  late final List<_Seat> _seats;
  int? _selected;
  bool _showFrontDiscard = true;
  int _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    _hand = const [
      CardData.number(SuitColor.red, 3),
      CardData.number(SuitColor.blue, 9),
      CardData.action(SuitColor.green, CardAction.skip),
      CardData.action(SuitColor.yellow, CardAction.reverse),
      CardData.action(SuitColor.red, CardAction.drawTwo),
      CardData.wild(),
      CardData.number(SuitColor.blue, 0),
    ];
    _seats = _buildSeats(widget.playerName, widget.playerLimit);
  }

  List<_Seat> _buildSeats(String you, int limit) {
    final names = [
      you,
      'Nova',
      'Rex',
      'Mira',
      'Kai',
      'Lune',
      'Ash',
      'Vera',
      'Jett',
      'Orin',
    ];
    return List.generate(limit, (i) {
      return _Seat(
        name: names[i],
        cards: i == 0 ? _hand.length : 5 + (i % 4),
        isYou: i == 0,
        isHost: widget.isHost && i == 0,
      );
    });
  }

  void _toggleSelect(int index) {
    setState(() => _selected = _selected == index ? null : index);
  }

  void _flipDiscard() {
    setState(() => _showFrontDiscard = !_showFrontDiscard);
  }

  void _declareUno() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('UNO declared (UI preview)'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _pauseMenu() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.navyPanel,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLg),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                NeonButton(
                  label: 'Settings',
                  style: NeonButtonStyle.secondary,
                  expand: true,
                  onPressed: () {
                    Navigator.pop(context);
                    showSettingsSheet(this.context);
                  },
                ),
                const SizedBox(height: AppTheme.spaceSm),
                NeonButton(
                  label: 'Preview Result Screen',
                  expand: true,
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.of(this.context).pushReplacement(
                      fadeRoute(
                        ResultScreen(
                          winnerName: widget.playerName,
                          isLocalWinner: true,
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: AppTheme.spaceSm),
                NeonButton(
                  label: 'Return Home',
                  style: NeonButtonStyle.danger,
                  expand: true,
                  onPressed: () {
                    Navigator.pop(context);
                    Navigator.of(this.context).pushAndRemoveUntil(
                      fadeRoute(const HomeScreen()),
                      (_) => false,
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScreenShell(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      child: Column(
        children: [
          _TopBar(roomCode: widget.roomCode, onPause: _pauseMenu),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  children: [
                    _OpponentRing(
                      seats: _seats,
                      activeIndex: _activeIndex,
                      size: constraints.biggest,
                    ),
                    Align(
                      alignment: const Alignment(0, -0.15),
                      child: _Piles(
                        showFront: _showFrontDiscard,
                        onFlip: _flipDiscard,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          _ActionRow(
            onUno: _declareUno,
            onEndTurnPreview: () {
              setState(() {
                _activeIndex = (_activeIndex + 1) % _seats.length;
              });
            },
          ),
          const SizedBox(height: AppTheme.spaceXs),
          _HandStrip(
            cards: _hand,
            selected: _selected,
            onSelect: _toggleSelect,
          ),
        ],
      ),
    );
  }
}

class _Seat {
  const _Seat({
    required this.name,
    required this.cards,
    required this.isYou,
    required this.isHost,
  });

  final String name;
  final int cards;
  final bool isYou;
  final bool isHost;
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.roomCode, required this.onPause});

  final String roomCode;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTheme.spaceSm + 2,
              vertical: AppTheme.spaceXs + 2,
            ),
            decoration: BoxDecoration(
              color: AppTheme.navyPanel,
              borderRadius: BorderRadius.circular(AppTheme.radiusSm),
              border: Border.all(color: AppTheme.outline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.wifi_off_rounded,
                  size: 14,
                  color: AppTheme.textDim,
                ),
                const SizedBox(width: AppTheme.spaceXs + 2),
                Flexible(
                  child: Text(
                    'UI preview · not connected',
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: AppTheme.spaceSm),
        Text(
          roomCode,
          style: Theme.of(context).textTheme.bodySmall
              ?.copyWith(letterSpacing: 2, color: AppTheme.electricSoft),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppTheme.spaceSm + 2,
            vertical: AppTheme.spaceXs + 2,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            border: Border.all(color: AppTheme.outline),
          ),
          child: Text('Timer —', style: Theme.of(context).textTheme.bodySmall),
        ),
        IconButton(
          tooltip: 'Pause',
          onPressed: onPause,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          icon: const Icon(Icons.pause_circle_outline_rounded),
          color: AppTheme.text,
        ),
      ],
    );
  }
}

class _Piles extends StatelessWidget {
  const _Piles({required this.showFront, required this.onFlip});

  final bool showFront;
  final VoidCallback onFlip;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GameCard(
              width: 58,
              faceUp: false,
              data: CardData.number(SuitColor.blue, 1),
            ),
            const SizedBox(height: 4),
            Text('Draw', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
        const SizedBox(width: AppTheme.spaceLg),
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PressScale(
              onTap: onFlip,
              child: CardFlip(
                showFront: showFront,
                front: const GameCard(
                  width: 58,
                  data: CardData.number(SuitColor.yellow, 5),
                ),
                back: const GameCard(
                  width: 58,
                  faceUp: false,
                  data: CardData.number(SuitColor.yellow, 5),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text('Discard', style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ],
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.onUno, required this.onEndTurnPreview});

  final VoidCallback onUno;
  final VoidCallback onEndTurnPreview;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        NeonButton(
          label: 'UNO',
          style: NeonButtonStyle.secondary,
          onPressed: onUno,
        ),
        const Spacer(),
        NeonButton(
          label: 'Next turn (preview)',
          style: NeonButtonStyle.ghost,
          onPressed: onEndTurnPreview,
        ),
      ],
    );
  }
}

class _HandStrip extends StatelessWidget {
  const _HandStrip({
    required this.cards,
    required this.selected,
    required this.onSelect,
  });

  final List<CardData> cards;
  final int? selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 118,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final cardW = math.max(
            AppTheme.cardMinWidth,
            math.min(62.0, constraints.maxWidth / 8.5),
          );
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: cards.length,
            separatorBuilder: (_, _) =>
                const SizedBox(width: AppTheme.spaceXs + 2),
            itemBuilder: (context, index) {
              return Align(
                alignment: Alignment.bottomCenter,
                child: GameCard(
                  key: ValueKey(index),
                  width: cardW,
                  data: cards[index],
                  selected: selected == index,
                  onTap: () => onSelect(index),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _OpponentRing extends StatelessWidget {
  const _OpponentRing({
    required this.seats,
    required this.activeIndex,
    required this.size,
  });

  final List<_Seat> seats;
  final int activeIndex;
  final Size size;

  @override
  Widget build(BuildContext context) {
    // Seat 0 is local player (hand strip); others around the table.
    final opponents = <int>[for (var i = 1; i < seats.length; i++) i];
    if (opponents.isEmpty) return const SizedBox.shrink();

    return Stack(
      children: [
        for (var i = 0; i < opponents.length; i++)
          _positionedSeat(
            context,
            index: opponents[i],
            slot: i,
            total: opponents.length,
          ),
      ],
    );
  }

  Widget _positionedSeat(
    BuildContext context, {
    required int index,
    required int slot,
    required int total,
  }) {
    final seat = seats[index];
    // Spread opponents along the top arc using relative alignments.
    final t = total == 1 ? 0.5 : slot / (total - 1);
    final x = -0.85 + t * 1.7;
    final y = -0.85 + math.sin(t * math.pi) * 0.25;

    return Align(
      alignment: Alignment(x.clamp(-0.95, 0.95), y.clamp(-0.95, -0.35)),
      child: PlayerBadge(
        name: seat.name,
        cardCount: seat.cards,
        isHost: seat.isHost,
        isYou: seat.isYou,
        isActive: index == activeIndex,
        compact: size.width < 700 || total > 6,
      ),
    );
  }
}
