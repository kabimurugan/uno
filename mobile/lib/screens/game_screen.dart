import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../nav.dart';
import '../net/card_map.dart';
import '../net/session.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/game_card.dart';
import 'home_screen.dart';
import 'result_screen.dart';
import 'settings_sheet.dart';

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  GameSession? _session;
  String? _selectedCardId;
  SuitColor? _pendingWildColor;
  bool _showColorPicker = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = SessionScope.of(context);
    if (!identical(_session, session)) {
      _session?.removeListener(_onSession);
      _session = session;
      _session!.addListener(_onSession);
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSession);
    super.dispose();
  }

  void _onSession() {
    if (!mounted) return;
    final session = _session;
    if (session?.result != null) {
      Navigator.of(context).pushReplacement(fadeRoute(const ResultScreen()));
      return;
    }
    setState(() {});
  }

  Future<void> _act(Map<String, dynamic> action) async {
    final session = SessionScope.of(context);
    if (session.actionPending) return;
    final version = session.gameState?['version'];
    if (version is! int) return;
    try {
      await session.sendAction(action, expectedVersion: version);
      setState(() {
        _selectedCardId = null;
        _showColorPicker = false;
        _pendingWildColor = null;
      });
    } on SessionError catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _playSelected({bool sayUno = false}) async {
    final id = _selectedCardId;
    if (id == null) return;
    final session = SessionScope.of(context);
    final hand = (session.gameState?['hand'] as List?) ?? const [];
    Map<String, dynamic>? raw;
    for (final c in hand) {
      final m = Map<String, dynamic>.from(c as Map);
      if (m['id'] == id) {
        raw = m;
        break;
      }
    }
    if (raw == null) return;
    final kind = raw['kind'];
    if ((kind == 'wild' || kind == 'wild4') && _pendingWildColor == null) {
      setState(() => _showColorPicker = true);
      return;
    }
    await _act({
      'type': 'play',
      'cardId': id,
      'sayUno': sayUno,
      if (_pendingWildColor != null) 'color': colorToServer(_pendingWildColor),
    });
  }

  Color _colorOf(String? name) => switch (name) {
    'red' => AppTheme.cardRed,
    'blue' => AppTheme.cardBlue,
    'green' => AppTheme.cardGreen,
    'yellow' => AppTheme.cardYellow,
    _ => AppTheme.outline,
  };

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final state = session.gameState;
    final room = session.room;

    if (state == null) {
      return const ScreenShell(
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final handRaw = (state['hand'] as List?) ?? const [];
    final players = (state['players'] as List?) ?? const [];
    final playable = {
      for (final id in (state['playableCardIds'] as List? ?? const [])) '$id',
    };
    final top = cardFromServer(
      state['topDiscard'] is Map
          ? Map<String, dynamic>.from(state['topDiscard'] as Map)
          : null,
    );
    final currentId = '${state['currentPlayerId']}';
    final myId = session.playerId;
    final pending = state['pending'];
    final pausedFor = state['pausedFor'];
    final canDraw = state['canDraw'] == true;
    final canPass = state['canPass'] == true;
    final canDeclareUno = state['canDeclareUno'] == true;
    final catchTarget = state['catchUnoTargetId']?.toString();
    final direction = state['direction'] == -1 ? -1 : 1;
    final currentColor = '${state['currentColor']}';
    final rtt = session.lastRttMs;
    final narrow = MediaQuery.sizeOf(context).width < 700;

    return ScreenShell(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      child: Column(
        children: [
          Row(
            children: [
              Flexible(
                child: Text(
                  session.statusBanner ??
                      (pausedFor != null
                          ? 'Paused — waiting for reconnect'
                          : (session.connected ? 'Live' : 'Reconnecting…')),
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                direction == 1 ? Icons.redo_rounded : Icons.undo_rounded,
                size: 18,
                color: AppTheme.electricSoft,
              ),
              const SizedBox(width: 6),
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                  color: _colorOf(currentColor),
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white24),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${room?['code'] ?? ''}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(letterSpacing: 2, color: AppTheme.electricSoft),
              ),
              const Spacer(),
              Text(
                rtt == null ? 'RTT —' : 'RTT ${rtt.toStringAsFixed(0)} ms',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              IconButton(
                tooltip: 'Menu',
                onPressed: () => showSettingsSheet(context),
                icon: const Icon(Icons.pause_circle_outline_rounded),
                color: AppTheme.text,
              ),
            ],
          ),
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final opponents = players
                    .where((p) => (p as Map)['id'] != myId)
                    .toList();
                return Stack(
                  children: [
                    for (var i = 0; i < opponents.length; i++)
                      _opponentAt(
                        context,
                        Map<String, dynamic>.from(opponents[i] as Map),
                        i,
                        opponents.length,
                        currentId,
                        constraints.biggest,
                      ),
                    Align(
                      alignment: const Alignment(0, -0.1),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GameCard(
                                width: narrow ? 48 : 56,
                                faceUp: false,
                                data: const CardData.number(SuitColor.blue, 1),
                                onTap: canDraw && !session.actionPending
                                    ? () => _act({'type': 'draw'})
                                    : null,
                              ),
                              Text(
                                'Draw ${state['drawCount'] ?? ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                          const SizedBox(width: AppTheme.spaceLg),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (top != null)
                                GameCard(width: narrow ? 48 : 56, data: top)
                              else
                                SizedBox(
                                  width: narrow ? 48 : 56,
                                  height:
                                      (narrow ? 48 : 56) / AppTheme.cardAspect,
                                ),
                              Text(
                                'Discard',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (_showColorPicker)
                      Align(
                        alignment: Alignment.center,
                        child: _ColorPicker(
                          onPick: (c) {
                            setState(() {
                              _pendingWildColor = c;
                              _showColorPicker = false;
                            });
                            _playSelected();
                          },
                        ),
                      ),
                    if (pending is Map &&
                        pending['type'] == 'chooseColor' &&
                        pending['playerId'] == myId)
                      Align(
                        alignment: Alignment.center,
                        child: _ColorPicker(
                          onPick: (c) => _act({
                            'type': 'chooseColor',
                            'color': colorToServer(c),
                          }),
                        ),
                      ),
                    if (pending is Map &&
                        pending['type'] == 'challengeWd4' &&
                        pending['playerId'] == myId)
                      Align(
                        alignment: Alignment.center,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            NeonButton(
                              label: 'Accept (+4)',
                              onPressed: session.actionPending
                                  ? null
                                  : () => _act({
                                      'type': 'challengeWd4',
                                      'challenge': false,
                                    }),
                            ),
                            const SizedBox(width: 8),
                            NeonButton(
                              label: 'Challenge',
                              style: NeonButtonStyle.secondary,
                              onPressed: session.actionPending
                                  ? null
                                  : () => _act({
                                      'type': 'challengeWd4',
                                      'challenge': true,
                                    }),
                            ),
                          ],
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
          Row(
            children: [
              NeonButton(
                label: 'UNO',
                style: NeonButtonStyle.secondary,
                enabled:
                    !session.actionPending &&
                    (_selectedCardId != null || canDeclareUno),
                onPressed: () async {
                  if (_selectedCardId != null) {
                    await _playSelected(sayUno: true);
                  } else {
                    await _act({'type': 'declareUno'});
                  }
                },
              ),
              if (catchTarget != null) ...[
                const SizedBox(width: 8),
                NeonButton(
                  label: 'Catch',
                  style: NeonButtonStyle.danger,
                  enabled: !session.actionPending,
                  onPressed: () =>
                      _act({'type': 'catchUno', 'targetId': catchTarget}),
                ),
              ],
              const SizedBox(width: 8),
              NeonButton(
                label: 'Play',
                enabled:
                    _selectedCardId != null &&
                    playable.contains(_selectedCardId) &&
                    !session.actionPending,
                onPressed: () => _playSelected(),
              ),
              const SizedBox(width: 8),
              NeonButton(
                label: 'Pass',
                style: NeonButtonStyle.ghost,
                enabled: canPass && !session.actionPending,
                onPressed: () => _act({'type': 'pass'}),
              ),
              const Spacer(),
              NeonButton(
                label: 'Home',
                style: NeonButtonStyle.ghost,
                onPressed: () async {
                  await session.leaveRoom();
                  if (!context.mounted) return;
                  Navigator.of(context).pushAndRemoveUntil(
                    fadeRoute(const HomeScreen()),
                    (_) => false,
                  );
                },
              ),
            ],
          ),
          const SizedBox(height: 4),
          SizedBox(
            height: narrow ? 100 : 118,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: handRaw.length,
              separatorBuilder: (_, _) =>
                  SizedBox(width: handRaw.length > 12 ? 2 : 6),
              itemBuilder: (context, index) {
                final raw = Map<String, dynamic>.from(handRaw[index] as Map);
                final data = cardFromServer(raw);
                if (data == null) return const SizedBox.shrink();
                final id = '${raw['id']}';
                final isPlayable = playable.contains(id);
                return Align(
                  alignment: Alignment.bottomCenter,
                  child: GameCard(
                    width: handRaw.length > 14 ? 44 : (narrow ? 48 : 56),
                    data: data,
                    selected: _selectedCardId == id,
                    playable: isPlayable && currentId == myId,
                    dimmed:
                        playable.isNotEmpty && currentId == myId && !isPlayable,
                    onTap: () => setState(() {
                      _selectedCardId = _selectedCardId == id ? null : id;
                      _pendingWildColor = null;
                      _showColorPicker = false;
                    }),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _opponentAt(
    BuildContext context,
    Map<String, dynamic> player,
    int slot,
    int total,
    String currentId,
    Size size,
  ) {
    final t = total == 1 ? 0.5 : slot / (total - 1);
    final x = -0.85 + t * 1.7;
    final y = -0.85 + math.sin(t * math.pi) * 0.25;
    final name = '${player['name'] ?? player['id']}';
    final short = name.length > 10 ? '${name.substring(0, 9)}…' : name;
    return Align(
      alignment: Alignment(x.clamp(-0.95, 0.95), y.clamp(-0.95, -0.35)),
      child: PlayerBadge(
        name: short,
        cardCount: player['cardCount'] as int? ?? 0,
        isActive: player['id'] == currentId,
        compact: size.width < 700 || total > 6,
      ),
    );
  }
}

class _ColorPicker extends StatelessWidget {
  const _ColorPicker({required this.onPick});
  final ValueChanged<SuitColor> onPick;

  @override
  Widget build(BuildContext context) {
    const colors = [
      (SuitColor.red, AppTheme.cardRed),
      (SuitColor.blue, AppTheme.cardBlue),
      (SuitColor.green, AppTheme.cardGreen),
      (SuitColor.yellow, AppTheme.cardYellow),
    ];
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppTheme.navyPanel,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: AppTheme.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (suit, color) in colors)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: PressScale(
                onTap: () => onPick(suit),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
