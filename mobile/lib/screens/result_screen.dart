import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../audio/volt_audio.dart';
import '../fx/particles.dart';
import '../fx_prefs.dart';
import '../nav.dart';
import '../net/session.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import 'game_screen.dart';
import 'home_screen.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key});

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1400),
  )..forward();
  GameSession? _session;
  bool _rematching = false;
  bool _playedAudio = false;
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = SessionScope.of(context);
    if (!identical(_session, session)) {
      _session?.removeListener(_onSession);
      _session = session;
      _session!.addListener(_onSession);
    }
    if (!_playedAudio) {
      _playedAudio = true;
      final res = session.result;
      final youWon =
          res?['type'] != 'abandoned' && res?['winnerId'] == session.playerId;
      if (youWon) {
        VoltAudio.win();
      } else {
        VoltAudio.lose();
      }
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSession);
    _burst.dispose();
    super.dispose();
  }

  void _onSession() {
    if (!mounted) return;
    final session = _session;
    if (session?.gameState != null &&
        session?.room?['status'] == 'playing' &&
        session?.result == null) {
      Navigator.of(context).pushReplacement(fadeRoute(const GameScreen()));
      return;
    }
    setState(() {});
  }

  Future<void> _rematch() async {
    final session = SessionScope.of(context);
    setState(() {
      _rematching = true;
      _error = null;
    });
    try {
      await session.rematch();
    } on SessionError catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _rematching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final result = session.result;
    final isAbandoned = result?['type'] == 'abandoned';
    final youWon = !isAbandoned && result?['winnerId'] == session.playerId;
    final title = isAbandoned
        ? 'MATCH ENDED'
        : (youWon ? 'VICTORY!' : 'MATCH COMPLETE');
    final subtitle = isAbandoned
        ? '${result?['reason'] ?? 'Abandoned'}'
        : '${result?['winnerName'] ?? 'Unknown'} wins!';
    final accent = isAbandoned
        ? AppTheme.danger
        : (youWon ? AppTheme.gold : AppTheme.violetSoft);

    final rawPlayers = (session.gameState?['players'] as List?) ?? const [];
    final standings = [
      for (final p in rawPlayers) Map<String, dynamic>.from(p as Map),
    ]..sort(
      (a, b) => (a['cardCount'] as int? ?? 0).compareTo(
        b['cardCount'] as int? ?? 0,
      ),
    );

    return ScreenShell(
      colorWash: accent,
      child: FadeRise(
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!isAbandoned && FxPrefs.particleBudget > 0)
              Positioned.fill(
                child: ParticleBurst(
                  color: accent,
                  confetti: youWon,
                  count: FxPrefs.particleBudget,
                  duration: const Duration(milliseconds: 1600),
                ),
              ),
            Center(
              child: SingleChildScrollView(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: GlassPanel(
                    glowColor: accent,
                    padding: const EdgeInsets.all(AppTheme.spaceMd),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        AnimatedBuilder(
                          animation: _burst,
                          builder: (context, child) {
                            final t = Curves.easeOutBack.transform(
                              _burst.value,
                            );
                            return Transform.scale(
                              scale: 0.72 + t * 0.28,
                              child: Opacity(
                                opacity: t.clamp(0.0, 1.0),
                                child: child,
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  accent,
                                  accent.withValues(alpha: 0.28),
                                  Colors.transparent,
                                ],
                                stops: const [0.15, 0.55, 1],
                              ),
                              border: Border.all(
                                color: accent.withValues(alpha: 0.65),
                                width: 1.5,
                              ),
                            ),
                            child: Icon(
                              isAbandoned
                                  ? Icons.link_off_rounded
                                  : (youWon
                                        ? Icons.emoji_events_rounded
                                        : Icons.sports_score_rounded),
                              size: 46,
                              color: AppTheme.text,
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            letterSpacing: 3.5,
                            color: accent,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(letterSpacing: 1),
                          textAlign: TextAlign.center,
                        ),
                        if (standings.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            alignment: WrapAlignment.center,
                            children: [
                              for (final p in standings)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppTheme.navyDeep.withValues(
                                      alpha: 0.78,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      AppTheme.radiusPill,
                                    ),
                                    border: Border.all(
                                      color: p['id'] == result?['winnerId']
                                          ? AppTheme.gold
                                          : AppTheme.bevelTop,
                                    ),
                                  ),
                                  child: Text(
                                    '${p['name'] ?? p['id']} · ${p['cardCount']} left',
                                    style: Theme.of(context)
                                        .textTheme
                                        .bodySmall
                                        ?.copyWith(
                                          color:
                                              p['id'] == result?['winnerId']
                                              ? AppTheme.gold
                                              : AppTheme.text,
                                          fontWeight: FontWeight.w700,
                                        ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _error!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppTheme.danger),
                            ),
                          ),
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (session.canRematch)
                              NeonButton(
                                label: _rematching
                                    ? 'Starting…'
                                    : 'Play Again',
                                icon: Icons.replay_rounded,
                                enabled: !_rematching,
                                onPressed: _rematch,
                              )
                            else if (!isAbandoned)
                              Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 10,
                                ),
                                child: Text(
                                  'Waiting for host rematch…',
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ),
                            NeonButton(
                              label: 'Home',
                              style: NeonButtonStyle.ghost,
                              icon: Icons.home_rounded,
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
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
