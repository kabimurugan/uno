import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../audio/volt_audio.dart';
import '../fx_prefs.dart';
import '../nav.dart';
import '../net/session.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/game_card.dart';
import 'game_screen.dart';
import 'home_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen>
    with SingleTickerProviderStateMixin {
  bool _starting = false;
  bool _copied = false;
  String? _error;
  GameSession? _session;
  int _lastCount = 0;
  Timer? _copyReset;

  late final AnimationController _waitAnim = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 3),
  );

  @override
  void initState() {
    super.initState();
    FxPrefs.reduced.addListener(_syncWaitAnim);
    _syncWaitAnim();
  }

  void _syncWaitAnim() {
    if (!mounted) return;
    if (!FxPrefs.reduced.value) {
      if (!_waitAnim.isAnimating) _waitAnim.repeat(reverse: true);
    } else {
      _waitAnim.stop();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = SessionScope.of(context);
    if (!identical(_session, session)) {
      _session?.removeListener(_onSession);
      _session = session;
      _session!.addListener(_onSession);
      _lastCount = ((session.room?['players'] as List?) ?? const []).length;
    }
  }

  @override
  void dispose() {
    FxPrefs.reduced.removeListener(_syncWaitAnim);
    _waitAnim.dispose();
    _copyReset?.cancel();
    _session?.removeListener(_onSession);
    super.dispose();
  }

  void _onSession() {
    if (!mounted) return;
    final session = _session;
    if (session == null) return;
    final players = (session.room?['players'] as List?) ?? const [];
    if (players.length != _lastCount) {
      if (players.length > _lastCount) VoltAudio.join();
      _lastCount = players.length;
    }
    if (session.gameState != null && session.room?['status'] == 'playing') {
      Navigator.of(context).pushReplacement(fadeRoute(const GameScreen()));
      return;
    }
    setState(() {});
  }

  Future<void> _copy(String code) async {
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    setState(() => _copied = true);
    _copyReset?.cancel();
    _copyReset = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  Future<void> _leave() async {
    final session = SessionScope.of(context);
    session.removeListener(_onSession);
    await session.leaveRoom();
    if (!mounted) return;
    Navigator.of(context)
        .pushAndRemoveUntil(fadeRoute(const HomeScreen()), (_) => false);
  }

  Future<void> _start() async {
    final session = SessionScope.of(context);
    setState(() {
      _starting = true;
      _error = null;
    });
    try {
      await session.startGame();
    } on SessionError catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _starting = false);
    }
  }

  /// Distributes seats around the card table perimeter: slot 0 at bottom, others around top/sides.
  List<Alignment> _tableSeatAlignments(int totalSlots) {
    if (totalSlots <= 1) return const [Alignment(0, 0.92)];
    final result = <Alignment>[const Alignment(0, 0.94)];
    final others = totalSlots - 1;
    for (var i = 0; i < others; i++) {
      final t = others == 1 ? 0.5 : i / (others - 1);
      // Sweep from left-bottom-ish (-0.94, 0.1) over top arc to right (0.94, 0.1)
      final angle = math.pi * (0.96 - t * 0.92);
      final x = math.cos(angle) * 0.92;
      final y = -math.sin(angle) * 0.88 - 0.04;
      result.add(Alignment(x.clamp(-0.96, 0.96), y.clamp(-0.95, 0.35)));
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final room = session.room;
    if (room == null) {
      return ScreenShell(
        child: Center(
          child: NeonButton(
            label: 'Return Home',
            onPressed: () => Navigator.of(
              context,
            ).pushAndRemoveUntil(fadeRoute(const HomeScreen()), (_) => false),
          ),
        ),
      );
    }

    final code = '${room['code']}';
    final maxPlayers = (room['maxPlayers'] as int? ?? 4).clamp(2, 10);
    final rawPlayers = (room['players'] as List?) ?? const [];
    final hostId = room['hostId'];
    final myId = session.playerId;

    // Order so "you" sit at bottom seat 0, followed by the remaining players.
    final players = <Map<String, dynamic>>[];
    Map<String, dynamic>? me;
    for (final item in rawPlayers) {
      final m = Map<String, dynamic>.from(item as Map);
      if (m['id'] == myId) {
        me = m;
      } else {
        players.add(m);
      }
    }
    if (me != null) players.insert(0, me);

    final seatPositions = _tableSeatAlignments(maxPlayers);
    final narrow = MediaQuery.sizeOf(context).width < 700 ||
        MediaQuery.sizeOf(context).height < 390;
    final roomFull = players.length >= maxPlayers;
    final waitLabel = roomFull
        ? 'All players seated — Ready to deal!'
        : (players.length < 2
              ? 'Waiting for players (${players.length}/$maxPlayers)…'
              : 'Waiting for more players (${players.length}/$maxPlayers)…');

    return ScreenShell(
      colorWash: AppTheme.tableFeltInner,
      padding: EdgeInsets.symmetric(
        horizontal: narrow ? AppTheme.spaceSm : AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      child: FadeRise(
        child: Column(
          children: [
            // Header row
            Row(
              children: [
                Text(
                  'Waiting Lobby',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.navyPanel,
                    borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                    border: Border.all(
                      color: AppTheme.gold.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Text(
                    '${players.length}/$maxPlayers Seated',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.electricSoft,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const Spacer(),
                NeonButton(
                  label: 'Leave',
                  compact: true,
                  style: NeonButtonStyle.ghost,
                  icon: Icons.exit_to_app_rounded,
                  onPressed: _leave,
                ),
              ],
            ),
            const SizedBox(height: 4),

            // Card Table Stage with Seats Around Perimeter & Center Control Hub
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      // All maxPlayers seats around the table
                      for (var i = 0; i < maxPlayers; i++)
                        Align(
                          alignment: seatPositions[i],
                          child: _LobbySeatTile(
                            key: ValueKey(
                              i < players.length
                                  ? 'p-${players[i]['id']}'
                                  : 'open-$i',
                            ),
                            player: i < players.length ? players[i] : null,
                            isHost: i < players.length &&
                                players[i]['id'] == hostId,
                            isYou: i < players.length &&
                                players[i]['id'] == myId,
                            compact: narrow || maxPlayers > 6,
                            waitAnim: _waitAnim,
                          ),
                        ),

                      // Center Table Hub: Animated UNO Deck + Room Code + Start Button
                      Align(
                        alignment: const Alignment(0, -0.02),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: narrow ? 320 : 390,
                          ),
                          child: GlassPanel(
                            glowColor: AppTheme.gold,
                            padding: EdgeInsets.symmetric(
                              horizontal: narrow ? 14 : 18,
                              vertical: narrow ? 10 : 14,
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    // Mini animated UNO waiting deck
                                    AnimatedBuilder(
                                      animation: _waitAnim,
                                      builder: (context, child) {
                                        final tilt = FxPrefs.reduced.value
                                            ? 0.0
                                            : (_waitAnim.value - 0.5) * 0.14;
                                        return Transform.rotate(
                                          angle: tilt,
                                          child: child,
                                        );
                                      },
                                      child: SizedBox(
                                        width: narrow ? 44 : 52,
                                        height: narrow ? 46 : 56,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            Transform.rotate(
                                              angle: -0.18,
                                              child: GameCard(
                                                width: narrow ? 30 : 34,
                                                faceUp: false,
                                                data: const CardData.number(
                                                  SuitColor.blue,
                                                  1,
                                                ),
                                              ),
                                            ),
                                            Transform.rotate(
                                              angle: 0.15,
                                              child: GameCard(
                                                width: narrow ? 30 : 34,
                                                faceUp: false,
                                                data: const CardData.number(
                                                  SuitColor.red,
                                                  1,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'ROOM CODE',
                                          style: Theme.of(context)
                                              .textTheme
                                              .bodySmall
                                              ?.copyWith(
                                                fontSize: 9.5,
                                                letterSpacing: 1.4,
                                              ),
                                        ),
                                        Text(
                                          code,
                                          style: Theme.of(context)
                                              .textTheme
                                              .headlineMedium
                                              ?.copyWith(
                                                fontSize: narrow ? 20 : 24,
                                                letterSpacing: 5,
                                                color: AppTheme.electricSoft,
                                              ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(width: 12),
                                    NeonButton(
                                      label: _copied ? 'Copied' : 'Copy',
                                      compact: true,
                                      style: _copied
                                          ? NeonButtonStyle.primary
                                          : NeonButtonStyle.secondary,
                                      icon: _copied
                                          ? Icons.check_rounded
                                          : Icons.copy_rounded,
                                      onPressed: () => _copy(code),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  waitLabel,
                                  textAlign: TextAlign.center,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: roomFull
                                            ? AppTheme.emerald
                                            : AppTheme.text,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 6),
                                  Text(
                                    _error!,
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(color: AppTheme.danger),
                                  ),
                                ],
                                const SizedBox(height: 10),
                                if (session.isHost)
                                  NeonButton(
                                    label: _starting
                                        ? 'Dealing Cards…'
                                        : (session.canStart
                                              ? 'Start Game'
                                              : 'Need 2+ Players'),
                                    icon: Icons.play_arrow_rounded,
                                    compact: narrow,
                                    expand: true,
                                    enabled: session.canStart && !_starting,
                                    onPressed: _start,
                                  )
                                else
                                  Container(
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 8,
                                      horizontal: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppTheme.navyDeep.withValues(
                                        alpha: 0.75,
                                      ),
                                      borderRadius: BorderRadius.circular(
                                        AppTheme.radiusMd,
                                      ),
                                      border: Border.all(
                                        color: AppTheme.bevelTop,
                                      ),
                                    ),
                                    child: Text(
                                      'Waiting for host to start the game…',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodySmall
                                          ?.copyWith(
                                            color: AppTheme.electricSoft,
                                            fontWeight: FontWeight.w700,
                                          ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LobbySeatTile extends StatelessWidget {
  const _LobbySeatTile({
    super.key,
    required this.player,
    required this.isHost,
    required this.isYou,
    required this.compact,
    required this.waitAnim,
  });

  final Map<String, dynamic>? player;
  final bool isHost;
  final bool isYou;
  final bool compact;
  final AnimationController waitAnim;

  @override
  Widget build(BuildContext context) {
    if (player == null) {
      return AnimatedBuilder(
        animation: waitAnim,
        builder: (context, child) {
          final alpha = FxPrefs.reduced.value
              ? 0.55
              : 0.4 + waitAnim.value * 0.25;
          return Opacity(opacity: alpha, child: child);
        },
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            color: AppTheme.navyDeep.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
              color: AppTheme.bevelTop.withValues(alpha: 0.6),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.chair_alt_rounded,
                size: compact ? 14 : 16,
                color: AppTheme.textDim,
              ),
              const SizedBox(width: 6),
              Text(
                'Open Seat',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  fontSize: compact ? 10 : 11,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final connected = player!['connected'] == true;
    final name = '${player!['name'] ?? player!['id']}';
    final shortName = name.length > 12 ? '${name.substring(0, 11)}…' : name;
    final avatarIdx = isYou
        ? FxPrefs.avatarIndex.value
        : '${player!['id']}'.hashCode;

    return TweenAnimationBuilder<double>(
      duration: FxPrefs.reduced.value ? Duration.zero : AppTheme.durNormal,
      curve: AppTheme.curveSnap,
      tween: Tween(begin: 0.8, end: 1.0),
      builder: (context, scale, child) {
        return Transform.scale(scale: scale, child: child);
      },
      child: Opacity(
        opacity: connected ? 1 : 0.55,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 8 : 11,
            vertical: compact ? 5 : 7,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF283247), Color(0xFF171D2B)],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(
              color: isYou ? AppTheme.gold : AppTheme.bevelTop,
              width: isYou ? 1.6 : 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.45),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AvatarBadge(
                    avatarIndex: avatarIdx,
                    radius: compact ? 12 : 14,
                    active: connected,
                  ),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: connected ? AppTheme.emerald : AppTheme.warn,
                        shape: BoxShape.circle,
                        border: Border.all(color: AppTheme.navyDeep, width: 1.2),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(width: compact ? 6 : 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        shortName,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.text,
                          fontWeight: FontWeight.w800,
                          fontSize: compact ? 10.5 : 12,
                        ),
                      ),
                      if (isHost) ...[
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.workspace_premium_rounded,
                          size: 13,
                          color: AppTheme.gold,
                        ),
                      ],
                    ],
                  ),
                  Text(
                    !connected
                        ? 'Reconnecting'
                        : (isHost
                              ? (isYou ? 'HOST · YOU' : 'HOST')
                              : (isYou ? 'READY · YOU' : 'READY')),
                    style: TextStyle(
                      color: connected ? AppTheme.emerald : AppTheme.warn,
                      fontSize: compact ? 8.5 : 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
