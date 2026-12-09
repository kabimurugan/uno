import 'package:material_ui/material_ui.dart';

import '../anim/card_motion.dart';
import '../anim/motion.dart';
import '../audio/volt_audio.dart';
import '../fx/special_fx.dart';
import '../nav.dart';
import '../net/card_map.dart';
import '../net/session.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/game_card.dart';
import '../widgets/player_seat.dart';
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
  SpecialFxKind _fx = SpecialFxKind.none;
  String? _fxLabel;
  int _lastVersion = 0;
  int _shake = 0;
  int? _lastDirection;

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
      VoltAudio.win();
      Navigator.of(context).pushReplacement(fadeRoute(const ResultScreen()));
      return;
    }
    final state = session?.gameState;
    if (state != null) {
      final version = state['version'] as int? ?? 0;
      if (version > _lastVersion && _lastVersion > 0) {
        _reactToDelta(state);
      }
      if (_lastVersion == 0) {
        _lastDirection = state['direction'] as int?;
      }
      _lastVersion = version;
    }
    setState(() {});
  }

  void _reactToDelta(Map<String, dynamic> state) {
    final dir = state['direction'] as int?;
    if (_lastDirection != null && dir != null && dir != _lastDirection) {
      _fx = SpecialFxKind.reverse;
      _fxLabel = 'REVERSE';
      VoltAudio.special();
    }
    _lastDirection = dir;

    final top = state['topDiscard'];
    if (top is Map) {
      final kind = '${top['kind']}';
      if (kind == 'skip') {
        _fx = SpecialFxKind.skip;
        VoltAudio.special();
      } else if (kind == 'draw2') {
        _fx = SpecialFxKind.draw2;
        VoltAudio.special();
      } else if (kind == 'wild') {
        _fx = SpecialFxKind.wild;
        VoltAudio.special();
      } else if (kind == 'wild4') {
        _fx = SpecialFxKind.wild4;
        VoltAudio.special();
      }
    }
    if (state['unoCatchablePlayerId'] != null) {
      // Soft cue only — catch button already shown.
    }
  }

  Future<void> _act(Map<String, dynamic> action) async {
    final session = SessionScope.of(context);
    if (session.actionPending) return;
    final version = session.gameState?['version'];
    if (version is! int) return;
    try {
      await session.sendAction(action, expectedVersion: version);
      VoltAudio.playCard();
      setState(() {
        _selectedCardId = null;
        _showColorPicker = false;
        _pendingWildColor = null;
      });
    } on SessionError catch (e) {
      setState(() => _shake++);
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
    if (sayUno) {
      _fx = SpecialFxKind.uno;
      VoltAudio.uno();
    }
    await _act({
      'type': 'play',
      'cardId': id,
      'sayUno': sayUno,
      if (_pendingWildColor != null) 'color': colorToServer(_pendingWildColor),
    });
  }

  Future<void> _leave() async {
    final session = SessionScope.of(context);
    await session.leaveRoom();
    if (!mounted) return;
    Navigator.of(context)
        .pushAndRemoveUntil(fadeRoute(const HomeScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final state = session.gameState;
    final room = session.room;

    if (state == null) {
      return const ScreenShell(child: Center(child: _CardLoader()));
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
    final wash = AppTheme.suitColor(currentColor);
    final rtt = session.lastRttMs;
    final narrow = MediaQuery.sizeOf(context).width < 700;

    final handCards = <({String id, CardData data})>[];
    for (final c in handRaw) {
      final raw = Map<String, dynamic>.from(c as Map);
      final data = cardFromServer(raw);
      if (data != null) {
        handCards.add((id: '${raw['id']}', data: data));
      }
    }

    final opponents = players.where((p) => (p as Map)['id'] != myId).toList();
    final seats = seatAlignments(opponents.length);

    return ScreenShell(
      colorWash: wash,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      child: Stack(
        children: [
          Column(
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      session.statusBanner ??
                          (pausedFor != null
                              ? 'Paused — waiting for reconnect'
                              : (session.connected
                                    ? 'Live arena'
                                    : 'Reconnecting…')),
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),
                  DirectionChevrons(direction: direction),
                  const SizedBox(width: 6),
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: wash,
                      shape: BoxShape.circle,
                      boxShadow: AppTheme.neonGlow(wash, blur: 10),
                      border: Border.all(color: Colors.white24),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${room?['code'] ?? ''}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      letterSpacing: 2,
                      color: AppTheme.electricSoft,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    rtt == null ? 'RTT —' : 'RTT ${rtt.toStringAsFixed(0)} ms',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                  IconButton(
                    tooltip: 'Pause',
                    onPressed: () => showPauseMenu(context, onLeave: _leave),
                    icon: const Icon(Icons.pause_circle_outline_rounded),
                    color: AppTheme.text,
                  ),
                ],
              ),
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    return Stack(
                      children: [
                        for (var i = 0; i < opponents.length; i++)
                          Align(
                            alignment: seats[i],
                            child: PlayerSeat(
                              name:
                                  '${(opponents[i] as Map)['name'] ?? (opponents[i] as Map)['id']}',
                              cardCount:
                                  (opponents[i] as Map)['cardCount'] as int? ??
                                  0,
                              isActive:
                                  (opponents[i] as Map)['id'] == currentId,
                              connected:
                                  (opponents[i] as Map)['connected'] != false,
                              compact:
                                  constraints.maxWidth < 700 ||
                                  opponents.length > 6,
                            ),
                          ),
                        Align(
                          alignment: const Alignment(0, -0.08),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  GameCard(
                                    width: narrow ? 50 : 58,
                                    faceUp: false,
                                    data: const CardData.number(
                                      SuitColor.blue,
                                      1,
                                    ),
                                    onTap: canDraw && !session.actionPending
                                        ? () {
                                            VoltAudio.deal();
                                            _act({'type': 'draw'});
                                          }
                                        : null,
                                  ),
                                  Text(
                                    'Draw ${state['drawCount'] ?? ''}',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
                                  ),
                                ],
                              ),
                              const SizedBox(width: AppTheme.spaceLg),
                              Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (top != null)
                                    GameCard(width: narrow ? 50 : 58, data: top)
                                  else
                                    SizedBox(
                                      width: narrow ? 50 : 58,
                                      height:
                                          (narrow ? 50 : 58) /
                                          AppTheme.cardAspect,
                                    ),
                                  Text(
                                    'Discard',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall,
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
                            child: GlassPanel(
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
                        _fx = SpecialFxKind.uno;
                        VoltAudio.uno();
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
                      onPressed: () {
                        _fx = SpecialFxKind.catchUno;
                        VoltAudio.special();
                        _act({'type': 'catchUno', 'targetId': catchTarget});
                      },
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
                    onPressed: _leave,
                  ),
                ],
              ),
              const SizedBox(height: 4),
              CardShake(
                trigger: _shake,
                child: FanHand(
                  cards: handCards,
                  selectedId: _selectedCardId,
                  playableIds: playable,
                  highlightPlayable: currentId == myId,
                  onSelect: (id) {
                    setState(() {
                      _selectedCardId = _selectedCardId == id ? null : id;
                      _pendingWildColor = null;
                      _showColorPicker = false;
                    });
                  },
                ),
              ),
            ],
          ),
          if (_fx != SpecialFxKind.none)
            SpecialFxOverlay(
              kind: _fx,
              label: _fxLabel,
              onDone: () {
                if (mounted) {
                  setState(() {
                    _fx = SpecialFxKind.none;
                    _fxLabel = null;
                  });
                }
              },
            ),
        ],
      ),
    );
  }
}

class _CardLoader extends StatefulWidget {
  const _CardLoader();

  @override
  State<_CardLoader> createState() => _CardLoaderState();
}

class _CardLoaderState extends State<_CardLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..repeat();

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
        return Transform.rotate(
          angle: _c.value * 6.28,
          child: const GameCard(
            width: 52,
            faceUp: false,
            data: CardData.number(SuitColor.blue, 0),
          ),
        );
      },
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
    return GlassPanel(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final (suit, color) in colors)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: PressScale(
                onTap: () => onPick(suit),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    boxShadow: AppTheme.neonGlow(color, blur: 12),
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
