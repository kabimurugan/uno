import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../audio/volt_audio.dart';
import '../nav.dart';
import '../net/session.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/player_seat.dart';
import 'game_screen.dart';
import 'home_screen.dart';

class LobbyScreen extends StatefulWidget {
  const LobbyScreen({super.key});

  @override
  State<LobbyScreen> createState() => _LobbyScreenState();
}

class _LobbyScreenState extends State<LobbyScreen> {
  bool _starting = false;
  String? _error;
  GameSession? _session;
  int _lastCount = 0;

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
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Room code copied'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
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
    final maxPlayers = room['maxPlayers'] as int? ?? 10;
    final players = (room['players'] as List?) ?? const [];
    final hostId = room['hostId'];

    return ScreenShell(
      child: FadeRise(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Waiting Lobby',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Spacer(),
                NeonButton(
                  label: 'Leave',
                  style: NeonButtonStyle.ghost,
                  onPressed: _leave,
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceMd),
            GlassPanel(
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Room code',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        code,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              letterSpacing: 6,
                              color: AppTheme.electricSoft,
                              shadows: AppTheme.neonGlow(
                                AppTheme.electric,
                                blur: 12,
                              ),
                            ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  NeonButton(
                    label: 'Copy',
                    style: NeonButtonStyle.secondary,
                    icon: Icons.copy_rounded,
                    onPressed: () => _copy(code),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.spaceMd),
            Text(
              'Players (${players.length}/$maxPlayers)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Expanded(
              child: GridView.builder(
                itemCount: maxPlayers,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: AppTheme.spaceSm,
                  crossAxisSpacing: AppTheme.spaceSm,
                  childAspectRatio: 2.2,
                ),
                itemBuilder: (context, index) {
                  if (index >= players.length) {
                    return Container(
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                        border: Border.all(
                          color: AppTheme.outline.withValues(alpha: 0.5),
                        ),
                      ),
                      child: Text(
                        'Open slot',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    );
                  }
                  final p = Map<String, dynamic>.from(players[index] as Map);
                  return PlayerSeat(
                    name: '${p['name']}',
                    cardCount: 0,
                    isHost: p['id'] == hostId,
                    isYou: p['id'] == session.playerId,
                    isActive: p['connected'] == true,
                    connected: p['connected'] == true,
                  );
                },
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  _error!,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: AppTheme.danger),
                ),
              ),
            if (session.isHost)
              NeonButton(
                label: _starting ? 'Starting…' : 'Start Game',
                icon: Icons.play_arrow_rounded,
                expand: true,
                enabled: session.canStart && !_starting,
                onPressed: _start,
              )
            else
              Text(
                'Waiting for host to start…',
                style: Theme.of(context).textTheme.bodySmall,
              ),
          ],
        ),
      ),
    );
  }
}
