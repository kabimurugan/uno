import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../anim/card_motion.dart';
import '../audio/volt_audio.dart';
import '../fx/special_fx.dart';
import '../fx_prefs.dart';
import '../nav.dart';
import '../net/card_map.dart';
import '../net/session.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/game_card.dart';
import '../widgets/player_seat.dart';
import 'home_screen.dart';
import 'how_to_play_sheet.dart';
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
  String? _submittingCardId;
  SuitColor? _pendingWildColor;
  bool _showColorPicker = false;
  SpecialFxKind _fx = SpecialFxKind.none;
  String? _fxLabel;
  Color? _fxColor;
  String? _inlineTip;
  Timer? _tipTimer;
  Timer? _autoPassTimer;

  // Shuffle & staggered dealing state
  bool _isShuffling = false;
  bool _revealStarter = true;
  int? _dealtHandLimit;
  final List<Timer> _dealTimers = [];

  // Swipe / drag-to-table gesture state
  final GlobalKey _stackKey = GlobalKey();
  final GlobalKey _discardKey = GlobalKey();
  String? _draggingCardId;
  CardData? _draggingCardData;
  Offset? _dragStartGlobal;
  Offset? _dragCurrentGlobal;
  double _dragTilt = 0;

  int _lastVersion = 0;
  int _shake = 0;
  int? _lastDirection;
  String? _lastTopDiscardId;
  String? _lastCurrentPlayerId;
  final Map<String, int> _lastOpponentCounts = {};
  Set<String> _lastHandIds = {};
  final List<CardData> _discardStack = [];

  int _flightSeq = 0;
  final List<CardFlightSpec> _flights = [];

  static const _deckAlign = Alignment(-0.46, -0.34);
  static const _discardAlign = Alignment(0.0, -0.02);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = SessionScope.of(context);
    if (!identical(_session, session)) {
      _session?.removeListener(_onSession);
      _session = session;
      _session!.addListener(_onSession);
      if (session.gameState != null && _lastVersion == 0) {
        _bootstrapInitialState(session.gameState!);
      }
    }
  }

  @override
  void dispose() {
    _cancelDealTimers();
    _autoPassTimer?.cancel();
    _tipTimer?.cancel();
    _session?.removeListener(_onSession);
    super.dispose();
  }

  void _cancelDealTimers() {
    for (final t in _dealTimers) {
      t.cancel();
    }
    _dealTimers.clear();
  }

  void _finishDealImmediately() {
    _cancelDealTimers();
    _isShuffling = false;
    _revealStarter = true;
    _dealtHandLimit = null;
  }

  void _bootstrapInitialState(Map<String, dynamic> state) {
    _lastVersion = state['version'] as int? ?? 0;
    _lastDirection = state['direction'] as int?;
    _lastCurrentPlayerId = state['currentPlayerId']?.toString();
    final topRaw = state['topDiscard'];
    if (topRaw is Map) {
      _lastTopDiscardId = topRaw['id']?.toString();
    }
    _lastHandIds = _extractHandIds(state);
    _captureOpponentCounts(state);

    if (!FxPrefs.reduced.value && _lastVersion <= 2) {
      _runDealingSequence(state);
    }
  }

  void _runDealingSequence(Map<String, dynamic> state) {
    _cancelDealTimers();
    final myId = _session?.playerId;
    final players = (state['players'] as List?) ?? const [];
    final opponents = players.where((p) => (p as Map)['id'] != myId).toList();
    final seatPos = seatAlignments(opponents.length);
    final handCount = ((state['hand'] as List?) ?? const []).length.clamp(1, 7);

    _isShuffling = true;
    _revealStarter = false;
    _dealtHandLimit = 0;
    VoltAudio.shuffle();

    _dealTimers.add(
      Timer(const Duration(milliseconds: 480), () {
        if (!mounted) return;
        setState(() => _isShuffling = false);

        var step = 0;
        for (var round = 0; round < handCount; round++) {
          final myDelay = step * 55;
          _dealTimers.add(
            Timer(Duration(milliseconds: myDelay), () {
              if (!mounted) return;
              _spawnFlight(
                data: const CardData.number(SuitColor.blue, 1),
                from: _deckAlign,
                to: const Alignment(0, 0.92),
                faceUp: false,
                duration: const Duration(milliseconds: 220),
              );
              VoltAudio.deal();
              setState(() {
                _dealtHandLimit = math.min(round + 1, handCount);
              });
            }),
          );
          step++;

          for (var i = 0; i < opponents.length; i++) {
            final oppDelay = step * 55;
            final targetSeat = seatPos[i];
            _dealTimers.add(
              Timer(Duration(milliseconds: oppDelay), () {
                if (!mounted) return;
                _spawnFlight(
                  data: const CardData.number(SuitColor.red, 1),
                  from: _deckAlign,
                  to: targetSeat,
                  faceUp: false,
                  duration: const Duration(milliseconds: 220),
                );
              }),
            );
            step++;
          }
        }

        final finishMs = step * 55 + 240;
        _dealTimers.add(
          Timer(Duration(milliseconds: finishMs), () {
            if (!mounted) return;
            setState(() {
              _revealStarter = true;
              _dealtHandLimit = null;
            });
            if (state['currentPlayerId'] == myId) {
              VoltAudio.turn();
              _showTip('Your Turn! Drag a card onto the table');
            }
          }),
        );
      }),
    );
  }

  Set<String> _extractHandIds(Map<String, dynamic> state) {
    final hand = (state['hand'] as List?) ?? const [];
    return {for (final c in hand) '${(c as Map)['id']}'};
  }

  void _captureOpponentCounts(Map<String, dynamic> state) {
    final myId = _session?.playerId;
    final players = (state['players'] as List?) ?? const [];
    _lastOpponentCounts.clear();
    for (final p in players) {
      final m = p as Map;
      final id = '${m['id']}';
      if (id != myId) {
        _lastOpponentCounts[id] = m['cardCount'] as int? ?? 0;
      }
    }
  }

  void _spawnFlight({
    required CardData data,
    required Alignment from,
    required Alignment to,
    bool faceUp = true,
    Duration delay = Duration.zero,
    Duration duration = const Duration(milliseconds: 340),
  }) {
    if (FxPrefs.reduced.value) return;
    if (_flights.length >= 16) _flights.removeAt(0);
    setState(() {
      _flights.add(
        CardFlightSpec(
          id: ++_flightSeq,
          data: data,
          from: from,
          to: to,
          faceUp: faceUp,
          delay: delay,
          duration: duration,
        ),
      );
    });
  }

  void _onSession() {
    if (!mounted) return;
    final session = _session;
    if (session?.result != null) {
      _finishDealImmediately();
      _autoPassTimer?.cancel();
      final won =
          session!.result?['type'] != 'abandoned' &&
          session.result?['winnerId'] == session.playerId;
      if (won) {
        VoltAudio.win();
      } else {
        VoltAudio.lose();
      }
      Navigator.of(context).pushReplacement(fadeRoute(const ResultScreen()));
      return;
    }
    final state = session?.gameState;
    if (state != null) {
      final version = state['version'] as int? ?? 0;
      if (_lastVersion == 0) {
        _bootstrapInitialState(state);
      } else if (version > _lastVersion) {
        _finishDealImmediately();
        _reactToDelta(state);
        _lastVersion = version;
      }
      _scheduleAutoPassIfUnplayable(state);
    }
    setState(() {});
  }

  /// Removes the need for a Pass button:
  /// - If you drew a card that CANNOT be played, automatically pass turn after card lands.
  /// - If you drew a playable card, highlight it to drag-play (or tap Deck to keep & pass).
  void _scheduleAutoPassIfUnplayable(Map<String, dynamic> state) {
    _autoPassTimer?.cancel();
    final session = _session;
    if (session == null) return;
    final myId = session.playerId;
    final isMyTurn = state['currentPlayerId'] == myId;
    final canPass = state['canPass'] == true;
    final playable = (state['playableCardIds'] as List?) ?? const [];

    if (isMyTurn && canPass && playable.isEmpty && state['pending'] == null) {
      final waitMs = FxPrefs.reduced.value ? 120 : 540;
      _autoPassTimer = Timer(Duration(milliseconds: waitMs), () {
        if (!mounted) return;
        final latest = _session?.gameState;
        if (latest == null) return;
        if (latest['currentPlayerId'] == myId &&
            latest['canPass'] == true &&
            ((latest['playableCardIds'] as List?) ?? const []).isEmpty) {
          _act({'type': 'pass'});
        }
      });
    } else if (isMyTurn && canPass && playable.isNotEmpty) {
      _showTip('Drawn card is playable! Drag it to play or tap Deck to skip');
    }
  }

  void _reactToDelta(Map<String, dynamic> state) {
    final myId = _session?.playerId;
    final players = (state['players'] as List?) ?? const [];
    final opponents = players.where((p) => (p as Map)['id'] != myId).toList();
    final seatPos = seatAlignments(opponents.length);

    final dir = state['direction'] as int?;
    if (_lastDirection != null && dir != null && dir != _lastDirection) {
      _fx = SpecialFxKind.reverse;
      _fxLabel = 'REVERSE!';
      _fxColor = AppTheme.warn;
      VoltAudio.reverse();
    }
    _lastDirection = dir;

    final topRaw = state['topDiscard'];
    if (topRaw is Map) {
      final topId = topRaw['id']?.toString();
      final topData = cardFromServer(Map<String, dynamic>.from(topRaw));
      if (topId != null && topId != _lastTopDiscardId) {
        if (_lastTopDiscardId != null && topData != null) {
          _discardStack.add(topData);
          if (_discardStack.length > 4) _discardStack.removeAt(0);

          if (_lastCurrentPlayerId != null && _lastCurrentPlayerId != myId) {
            final oppIdx = opponents.indexWhere(
              (o) => '${(o as Map)['id']}' == _lastCurrentPlayerId,
            );
            if (oppIdx >= 0 && oppIdx < seatPos.length) {
              _spawnFlight(
                data: topData,
                from: seatPos[oppIdx],
                to: _discardAlign,
              );
            }
          }
        }
        _lastTopDiscardId = topId;

        final kind = '${topRaw['kind']}';
        final chosenColor = AppTheme.suitColor('${state['currentColor']}');
        if (kind == 'skip') {
          _fx = SpecialFxKind.skip;
          _fxLabel = 'SKIP!';
          _fxColor = AppTheme.warn;
          VoltAudio.skip();
        } else if (kind == 'reverse') {
          _fx = SpecialFxKind.reverse;
          _fxLabel = 'REVERSE!';
          _fxColor = AppTheme.warn;
          VoltAudio.reverse();
        } else if (kind == 'draw2') {
          _fx = SpecialFxKind.draw2;
          _fxLabel = '+2 DRAW!';
          _fxColor = AppTheme.danger;
          VoltAudio.drawTwo();
        } else if (kind == 'wild') {
          _fx = SpecialFxKind.wild;
          _fxLabel = 'WILD → ${AppTheme.suitLabel('${state['currentColor']}')}';
          _fxColor = chosenColor;
          VoltAudio.wild();
        } else if (kind == 'wild4') {
          _fx = SpecialFxKind.wild4;
          _fxLabel = '+4 WILD!';
          _fxColor = AppTheme.gold;
          VoltAudio.wildFour();
        } else if (_lastCurrentPlayerId != myId) {
          VoltAudio.playCard();
        }
      }
    }

    final nextHandIds = _extractHandIds(state);
    final myDrawnCount = nextHandIds.length - _lastHandIds.length;
    if (myDrawnCount > 0) {
      final count = math.min(myDrawnCount, 6);
      for (var k = 0; k < count; k++) {
        _spawnFlight(
          data: const CardData.number(SuitColor.blue, 1),
          from: _deckAlign,
          to: const Alignment(0, 0.92),
          faceUp: false,
          delay: Duration(milliseconds: k * 85),
        );
      }
      VoltAudio.deal();
    }
    _lastHandIds = nextHandIds;

    for (var i = 0; i < opponents.length; i++) {
      final m = opponents[i] as Map;
      final id = '${m['id']}';
      final count = m['cardCount'] as int? ?? 0;
      final prevCount = _lastOpponentCounts[id] ?? count;
      final delta = count - prevCount;
      if (delta > 0 && i < seatPos.length) {
        final animCount = math.min(delta, 6);
        for (var k = 0; k < animCount; k++) {
          _spawnFlight(
            data: const CardData.number(SuitColor.blue, 1),
            from: _deckAlign,
            to: seatPos[i],
            faceUp: false,
            delay: Duration(milliseconds: k * 85),
            duration: const Duration(milliseconds: 280),
          );
        }
      }
    }
    _captureOpponentCounts(state);

    final nextTurn = state['currentPlayerId']?.toString();
    if (nextTurn != _lastCurrentPlayerId && state['pending'] == null) {
      if (nextTurn == myId) {
        VoltAudio.turn();
        _showTip('Your Turn!');
      } else if (nextTurn != null) {
        for (final p in players) {
          final m = p as Map;
          if ('${m['id']}' == nextTurn) {
            _showTip("${m['name'] ?? nextTurn}'s Turn");
            break;
          }
        }
      }
    }
    _lastCurrentPlayerId = nextTurn;
  }

  void _showTip(String msg) {
    _tipTimer?.cancel();
    setState(() => _inlineTip = msg);
    _tipTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _inlineTip = null);
    });
  }

  Future<void> _act(Map<String, dynamic> action) async {
    final session = SessionScope.of(context);
    if (session.actionPending) return;
    final version = session.gameState?['version'];
    if (version is! int) return;
    try {
      await session.sendAction(action, expectedVersion: version);
      if (action['type'] == 'play') {
        VoltAudio.playCard();
      }
      if (!mounted) return;
      setState(() {
        _selectedCardId = null;
        _submittingCardId = null;
        _showColorPicker = false;
        _pendingWildColor = null;
      });
    } on SessionError catch (e) {
      VoltAudio.invalid();
      if (!mounted) return;
      setState(() {
        _submittingCardId = null;
        _shake++;
      });
      _showTip(e.message);
    }
  }

  Future<void> _playCardById(
    String id, {
    bool sayUno = false,
    Alignment? fromAlign,
  }) async {
    final session = SessionScope.of(context);
    if (session.actionPending || _submittingCardId != null) return;
    _autoPassTimer?.cancel();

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
      setState(() {
        _selectedCardId = id;
        _showColorPicker = true;
      });
      return;
    }

    _submittingCardId = id;
    final cardData = cardFromServer(raw);
    if (cardData != null) {
      _spawnFlight(
        data: cardData,
        from: fromAlign ?? const Alignment(0, 0.85),
        to: _discardAlign,
      );
    }

    if (sayUno) {
      setState(() {
        _fx = SpecialFxKind.uno;
        _fxLabel = 'UNO!';
        _fxColor = AppTheme.gold;
      });
      VoltAudio.uno();
    }
    await _act({
      'type': 'play',
      'cardId': id,
      'sayUno': sayUno,
      if (_pendingWildColor != null) 'color': colorToServer(_pendingWildColor),
    });
  }

  // Gesture-driven drag-to-table handlers
  void _onDragStart(String id, CardData data, Offset globalPos) {
    if (_submittingCardId != null) return;
    VoltAudio.slide();
    setState(() {
      _draggingCardId = id;
      _draggingCardData = data;
      _dragStartGlobal = globalPos;
      _dragCurrentGlobal = globalPos;
      _dragTilt = 0;
      _selectedCardId = id;
    });
  }

  void _onDragUpdate(Offset globalPos, Offset delta) {
    if (_draggingCardId == null) return;
    setState(() {
      _dragCurrentGlobal = globalPos;
      _dragTilt = (delta.dx * 0.025).clamp(-0.28, 0.28);
    });
  }

  void _onDragEnd(
    Offset velocity,
    Set<String> playable,
    bool isMyTurn,
    bool canPass,
    String currentColor,
  ) {
    final id = _draggingCardId;
    final start = _dragStartGlobal;
    final end = _dragCurrentGlobal;
    if (id == null || start == null || end == null) {
      setState(() {
        _draggingCardId = null;
        _draggingCardData = null;
      });
      return;
    }

    final dy = end.dy - start.dy;
    final overDiscard = _isNearDiscard(end);
    final swipedToPlay = dy < -52 || velocity.dy < -380 || overDiscard;
    final fromAlign = _globalToStackAlignment(end);

    setState(() {
      _draggingCardId = null;
      _draggingCardData = null;
      _dragStartGlobal = null;
      _dragCurrentGlobal = null;
      _dragTilt = 0;
    });

    if (!swipedToPlay) return;

    if (!isMyTurn) {
      VoltAudio.invalid();
      setState(() => _shake++);
      _showTip('Wait for your turn');
      return;
    }
    if (!playable.contains(id)) {
      VoltAudio.invalid();
      setState(() => _shake++);
      _showTip(
        canPass
            ? 'Only your drawn card (NEW) can be played'
            : 'Match ${AppTheme.suitLabel(currentColor)} or the top symbol',
      );
      return;
    }

    _playCardById(id, fromAlign: fromAlign);
  }

  bool _isNearDiscard(Offset globalPos) {
    final box = _discardKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    final topLeft = box.localToGlobal(Offset.zero);
    final rect = (topLeft & box.size).inflate(60);
    return rect.contains(globalPos);
  }

  Alignment _globalToStackAlignment(Offset globalPos) {
    final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return const Alignment(0, 0.5);
    final local = box.globalToLocal(globalPos);
    final ax = ((local.dx / box.size.width) * 2 - 1).clamp(-0.9, 0.9);
    final ay = ((local.dy / box.size.height) * 2 - 1).clamp(-0.9, 0.9);
    return Alignment(ax, ay);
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

    if (state == null) {
      return const ScreenShell(arcadeTable: true, child: Center(child: _CardLoader()));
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
    final isMyTurn = currentId == myId;
    final pending = state['pending'];
    final pausedFor = state['pausedFor'];
    final canDraw = state['canDraw'] == true;
    final canPass = state['canPass'] == true;
    final canDeclareUno = state['canDeclareUno'] == true;
    final catchTarget = state['catchUnoTargetId']?.toString();
    final drawnCardId = state['drawnCardId']?.toString();
    final unoCatchableId = state['unoCatchablePlayerId']?.toString();
    final direction = state['direction'] == -1 ? -1 : 1;
    final currentColor = '${state['currentColor']}';
    final wash = AppTheme.suitColor(currentColor);
    final mediaSize = MediaQuery.sizeOf(context);
    final narrow = mediaSize.width < 700 || mediaSize.height < 390;

    final handCards = <({String id, CardData data})>[];
    for (final c in handRaw) {
      final raw = Map<String, dynamic>.from(c as Map);
      final data = cardFromServer(raw);
      if (data != null) {
        handCards.add((id: '${raw['id']}', data: data));
      }
    }

    Map<String, dynamic>? myPlayer;
    String activeName = 'Player';
    for (final p in players) {
      final m = p as Map;
      if (m['id'] == myId) myPlayer = Map<String, dynamic>.from(m);
      if (m['id'] == currentId) activeName = '${m['name'] ?? m['id']}';
    }
    final myName = '${myPlayer?['name'] ?? 'You'}';
    final mySaidUno = myPlayer?['saidUno'] == true;

    final opponents = players.where((p) => (p as Map)['id'] != myId).toList();
    final seats = seatAlignments(opponents.length);
    final pileW = narrow ? 54.0 : 66.0;

    final turnText = _isShuffling
        ? 'Shuffling Deck…'
        : (!_revealStarter
              ? 'Dealing Cards…'
              : (pausedFor != null
                    ? 'Paused — reconnecting'
                    : (pending is Map && pending['playerId'] == myId
                          ? (pending['type'] == 'chooseColor'
                                ? 'Choose Wild Colour'
                                : 'Respond to Wild +4!')
                          : (isMyTurn ? 'Your Turn!' : "$activeName's Turn"))));

    final isDragging = _draggingCardId != null;
    final dragIsPlayable =
        isDragging && isMyTurn && playable.contains(_draggingCardId);

    Offset? floatingDragLocal;
    if (isDragging && _dragCurrentGlobal != null) {
      final box = _stackKey.currentContext?.findRenderObject() as RenderBox?;
      if (box != null && box.hasSize) {
        floatingDragLocal = box.globalToLocal(_dragCurrentGlobal!);
      }
    }

    return ScreenShell(
      arcadeTable: true,
      colorWash: wash,
      padding: EdgeInsets.symmetric(
        horizontal: narrow ? AppTheme.spaceXs : AppTheme.spaceSm,
        vertical: AppTheme.spaceXs,
      ),
      child: Stack(
        key: _stackKey,
        clipBehavior: Clip.none,
        children: [
          // Minimalist Top Corner Chrome (UNO crest + Turn/Suit pill on left, Rules/Pause on right)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Row(
              children: [
                // Compact UNO badge
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE32227),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.white, width: 1.5),
                    boxShadow: const [
                      BoxShadow(color: Colors.black54, offset: Offset(1, 2)),
                    ],
                  ),
                  child: const Text(
                    'UNO',
                    style: TextStyle(
                      color: Color(0xFFFFD426),
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Turn pill
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: isMyTurn
                        ? const Color(0xFFFFD646)
                        : Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    border: Border.all(
                      color: isMyTurn ? Colors.black : Colors.white38,
                      width: 1.4,
                    ),
                  ),
                  child: Text(
                    turnText,
                    style: TextStyle(
                      color: isMyTurn ? Colors.black : Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                // Active suit swatch
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    border: Border.all(color: Colors.white54, width: 1.2),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: wash,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.2),
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        AppTheme.suitLabel(currentColor),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: 'How to Play',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showHowToPlaySheet(context),
                  icon: const Icon(
                    Icons.help_outline_rounded,
                    size: 20,
                    color: Colors.white,
                  ),
                ),
                IconButton(
                  tooltip: 'Pause',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => showPauseMenu(context, onLeave: _leave),
                  icon: const Icon(
                    Icons.pause_circle_outline_rounded,
                    size: 22,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),

          // Main Table Stage
          Positioned.fill(
            top: 34,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // Opponents arranged around Left / Top / Right edges with fanned backs
                    for (var i = 0; i < opponents.length; i++)
                      Align(
                        alignment: seats[i],
                        child: PlayerSeat(
                          name:
                              '${(opponents[i] as Map)['name'] ?? (opponents[i] as Map)['id']}',
                          cardCount:
                              (opponents[i] as Map)['cardCount'] as int? ?? 0,
                          avatarIndex: '${(opponents[i] as Map)['id']}'.hashCode,
                          isActive: (opponents[i] as Map)['id'] == currentId,
                          saidUno: (opponents[i] as Map)['saidUno'] == true,
                          isCatchable:
                              unoCatchableId != null &&
                              (opponents[i] as Map)['id'] == unoCatchableId,
                          onCatch: catchTarget != null && !session.actionPending
                              ? () {
                                  setState(() {
                                    _fx = SpecialFxKind.catchUno;
                                    _fxLabel = 'CAUGHT! +2';
                                    _fxColor = AppTheme.danger;
                                  });
                                  VoltAudio.special();
                                  _act({
                                    'type': 'catchUno',
                                    'targetId': catchTarget,
                                  });
                                }
                              : null,
                          connected:
                              (opponents[i] as Map)['connected'] != false,
                          compact: narrow || opponents.length > 4,
                          showMiniCards: opponents.length <= 5,
                          fanAngle: seats[i].x < -0.5
                              ? 0.24
                              : (seats[i].x > 0.5 ? -0.24 : 0.0),
                        ),
                      ),

                    // Thick 3D Draw Deck placed on upper-left of the table
                    Align(
                      alignment: _deckAlign,
                      child: _isShuffling
                          ? ShuffleDeckWidget(width: pileW * 0.86)
                          : StackedDrawDeck(
                              width: pileW * 0.84,
                              canDraw: canDraw || canPass,
                              badgeText: canDraw
                                  ? 'DRAW'
                                  : (canPass && isMyTurn ? 'END TURN' : null),
                              onTap: session.actionPending
                                  ? null
                                  : () {
                                      if (canDraw) {
                                        VoltAudio.deal();
                                        _act({'type': 'draw'});
                                      } else if (canPass && isMyTurn) {
                                        _act({'type': 'pass'});
                                      } else if (isMyTurn) {
                                        _showTip('Cannot draw right now');
                                      }
                                    },
                            ),
                    ),

                    // Huge Curved Comic Direction Arrows around center Discard Pile
                    Align(
                      alignment: _discardAlign,
                      child: TableDirectionRing(
                        direction: direction,
                        color: wash,
                        width: narrow ? 205 : 260,
                        height: narrow ? 132 : 164,
                      ),
                    ),

                    // Messy Fanned Center Discard Pile (Drop target for drag-to-play)
                    Align(
                      alignment: _discardAlign,
                      child: Container(
                        key: _discardKey,
                        padding: const EdgeInsets.all(6),
                        decoration: isDragging
                            ? BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: dragIsPlayable
                                      ? const Color(0xFFFFD646)
                                      : Colors.white,
                                  width: 2.5,
                                ),
                                color: (dragIsPlayable
                                        ? const Color(0xFFFFD646)
                                        : AppTheme.danger)
                                    .withValues(alpha: 0.25),
                              )
                            : null,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            for (
                              var i = 0;
                              i < math.min(_discardStack.length, 3);
                              i++
                            )
                              Transform.translate(
                                offset: Offset(
                                  (i - 1) * 5.0,
                                  (i.isEven ? 4.0 : -4.0),
                                ),
                                child: Transform.rotate(
                                  angle: (i - 1) * 0.28,
                                  child: Opacity(
                                    opacity: 0.85,
                                    child: GameCard(
                                      width: pileW,
                                      data: _discardStack[i],
                                    ),
                                  ),
                                ),
                              ),
                            if (_revealStarter && top != null)
                              AnimatedSwitcher(
                                duration: FxPrefs.reduced.value
                                    ? Duration.zero
                                    : AppTheme.durNormal,
                                transitionBuilder: (child, anim) {
                                  return ScaleTransition(
                                    scale: Tween(begin: 1.24, end: 1.0)
                                        .animate(anim),
                                    child: FadeTransition(
                                      opacity: anim,
                                      child: child,
                                    ),
                                  );
                                },
                                child: Transform.rotate(
                                  key: ValueKey(
                                    _lastTopDiscardId ?? top.hashCode,
                                  ),
                                  angle: -0.09,
                                  child: GameCard(
                                    width: pileW,
                                    data: top,
                                  ),
                                ),
                              )
                            else
                              SizedBox(
                                width: pileW,
                                height: pileW / AppTheme.cardAspect,
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Non-blocking flying cards
                    for (final f in _flights)
                      FlyingCardWidget(
                        key: ValueKey(f.id),
                        spec: f,
                        areaSize: constraints.biggest,
                        onComplete: () {
                          if (!mounted) return;
                          setState(() {
                            _flights.removeWhere((x) => x.id == f.id);
                          });
                        },
                      ),

                    // Bottom-Left: Your Comic Avatar Portrait with Active Turn Starburst
                    Align(
                      alignment: const Alignment(-0.96, 0.94),
                      child: PlayerSeat(
                        name: myName,
                        cardCount: handCards.length,
                        avatarIndex: FxPrefs.avatarIndex.value,
                        isActive: isMyTurn,
                        isYou: true,
                        saidUno: mySaidUno,
                        compact: narrow,
                        showMiniCards: false,
                      ),
                    ),

                    // Bottom-Center: Gesture-Only Fanned Card Hand (NO Play/Pass buttons!)
                    Align(
                      alignment: const Alignment(0, 1.02),
                      child: Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: narrow ? 90 : 126,
                        ),
                        child: CardShake(
                          trigger: _shake,
                          child: FanHand(
                            cards: handCards,
                            selectedId: _selectedCardId,
                            playableIds: playable,
                            drawnCardId: drawnCardId,
                            maxVisibleCount: _dealtHandLimit,
                            draggingCardId: _draggingCardId,
                            highlightPlayable: isMyTurn,
                            onCardDragStart: _onDragStart,
                            onCardDragUpdate: _onDragUpdate,
                            onCardDragEnd: (vel) => _onDragEnd(
                              vel,
                              playable,
                              isMyTurn,
                              canPass,
                              currentColor,
                            ),
                            onInvalidTap: (_) {
                              VoltAudio.invalid();
                              setState(() => _shake++);
                              _showTip(
                                canPass
                                    ? 'Only your drawn card (NEW) can be played'
                                    : 'Match ${AppTheme.suitLabel(currentColor)} or the top symbol',
                              );
                            },
                            onSelect: (id) {
                              VoltAudio.tap();
                              if (_selectedCardId == id &&
                                  playable.contains(id) &&
                                  !session.actionPending &&
                                  _submittingCardId == null) {
                                _playCardById(id);
                                return;
                              }
                              setState(() {
                                _selectedCardId =
                                    _selectedCardId == id ? null : id;
                                _pendingWildColor = null;
                                _showColorPicker = false;
                              });
                            },
                          ),
                        ),
                      ),
                    ),

                    // Bottom-Right: UNO! & Catch! shout buttons only
                    Align(
                      alignment: const Alignment(0.96, 0.90),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          if (catchTarget != null) ...[
                            NeonButton(
                              label: 'Catch!',
                              compact: true,
                              style: NeonButtonStyle.danger,
                              icon: Icons.flash_on_rounded,
                              enabled: !session.actionPending,
                              onPressed: () {
                                setState(() {
                                  _fx = SpecialFxKind.catchUno;
                                  _fxLabel = 'CAUGHT! +2';
                                  _fxColor = AppTheme.danger;
                                });
                                VoltAudio.special();
                                _act({
                                  'type': 'catchUno',
                                  'targetId': catchTarget,
                                });
                              },
                            ),
                            const SizedBox(height: 6),
                          ],
                          NeonButton(
                            label: 'UNO!',
                            compact: narrow,
                            style: NeonButtonStyle.gold,
                            icon: Icons.campaign_rounded,
                            enabled:
                                !session.actionPending &&
                                _submittingCardId == null &&
                                ((_selectedCardId != null &&
                                        playable.contains(_selectedCardId) &&
                                        handCards.length == 2) ||
                                    canDeclareUno),
                            onPressed: () async {
                              if (_selectedCardId != null &&
                                  playable.contains(_selectedCardId) &&
                                  handCards.length == 2) {
                                await _playCardById(
                                  _selectedCardId!,
                                  sayUno: true,
                                );
                              } else {
                                setState(() {
                                  _fx = SpecialFxKind.uno;
                                  _fxLabel = 'UNO!';
                                  _fxColor = AppTheme.gold;
                                });
                                VoltAudio.uno();
                                await _act({'type': 'declareUno'});
                              }
                            },
                          ),
                        ],
                      ),
                    ),

                    // Inline status/invalid-move toast
                    if (_inlineTip != null)
                      Align(
                        alignment: const Alignment(0, 0.44),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusPill,
                            ),
                            border: Border.all(
                              color: const Color(0xFFFFD646),
                              width: 1.5,
                            ),
                          ),
                          child: Text(
                            _inlineTip!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),

                    // Wild Color Picker
                    if (_showColorPicker)
                      Align(
                        alignment: Alignment.center,
                        child: _ColorPicker(
                          onCancel: () =>
                              setState(() => _showColorPicker = false),
                          onPick: (c) {
                            final id = _selectedCardId;
                            setState(() {
                              _pendingWildColor = c;
                              _showColorPicker = false;
                            });
                            if (id != null) _playCardById(id);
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
                          glowColor: AppTheme.gold,
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'Wild Draw Four!',
                                style: Theme.of(context).textTheme.titleMedium
                                    ?.copyWith(color: AppTheme.electricSoft),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Called ${AppTheme.suitLabel('${pending['calledColor']}')}. Challenge if you think they had that colour!',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(color: AppTheme.text),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  NeonButton(
                                    label: 'Accept (+4)',
                                    compact: true,
                                    onPressed: session.actionPending
                                        ? null
                                        : () => _act({
                                            'type': 'challengeWd4',
                                            'challenge': false,
                                          }),
                                  ),
                                  const SizedBox(width: 10),
                                  NeonButton(
                                    label: 'Challenge',
                                    compact: true,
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
                            ],
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),

          // Floating card following finger during drag-to-table gesture
          if (isDragging &&
              _draggingCardData != null &&
              floatingDragLocal != null)
            Positioned(
              left: floatingDragLocal.dx - 32,
              top: floatingDragLocal.dy - 54,
              child: IgnorePointer(
                child: Transform.rotate(
                  angle: _dragTilt,
                  child: Transform.scale(
                    scale: 1.14,
                    child: GameCard(
                      width: 64,
                      glowColor: dragIsPlayable
                          ? const Color(0xFFFFD646)
                          : AppTheme.danger,
                      data: _draggingCardData!,
                    ),
                  ),
                ),
              ),
            ),

          if (_fx != SpecialFxKind.none)
            SpecialFxOverlay(
              kind: _fx,
              label: _fxLabel,
              accentColor: _fxColor,
              onDone: () {
                if (mounted) {
                  setState(() {
                    _fx = SpecialFxKind.none;
                    _fxLabel = null;
                    _fxColor = null;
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            return Transform.rotate(
              angle: _c.value * math.pi * 2,
              child: const GameCard(
                width: 56,
                faceUp: false,
                data: CardData.number(SuitColor.blue, 0),
              ),
            );
          },
        ),
        const SizedBox(height: 12),
        const Text(
          'Shuffling deck…',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
      ],
    );
  }
}

class _ColorPicker extends StatelessWidget {
  const _ColorPicker({required this.onPick, this.onCancel});
  final ValueChanged<SuitColor> onPick;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    const colors = [
      (SuitColor.red, Color(0xFFE32227), 'RED'),
      (SuitColor.blue, Color(0xFF0066CC), 'BLUE'),
      (SuitColor.green, Color(0xFF1F9D46), 'GREEN'),
      (SuitColor.yellow, Color(0xFFF6C300), 'YELLOW'),
    ];
    return GlassPanel(
      glowColor: AppTheme.gold,
      padding: const EdgeInsets.all(14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Choose Next Colour',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (onCancel != null) ...[
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: onCancel,
                  child: const Icon(
                    Icons.close_rounded,
                    size: 18,
                    color: AppTheme.textDim,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (suit, color, label) in colors)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: GestureDetector(
                    onTap: () => onPick(suit),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 2.2),
                            boxShadow: const [
                              BoxShadow(
                                color: Colors.black54,
                                blurRadius: 8,
                                offset: Offset(0, 3),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          label,
                          style: const TextStyle(
                            color: AppTheme.text,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
