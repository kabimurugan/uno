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
  String? _error;

  @override
  void initState() {
    super.initState();
    VoltAudio.win();
  }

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
    final title = isAbandoned ? 'Match ended' : 'Winner';
    final subtitle = isAbandoned
        ? '${result?['reason'] ?? 'Abandoned'}'
        : '${result?['winnerName'] ?? 'Unknown'}';
    final youWon = !isAbandoned && result?['winnerId'] == session.playerId;
    final accent = isAbandoned
        ? AppTheme.danger
        : (youWon ? AppTheme.gold : AppTheme.violet);

    return ScreenShell(
      colorWash: accent,
      child: FadeRise(
        child: LayoutBuilder(
          builder: (context, constraints) {
            return SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                  maxWidth: 520,
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    if (!isAbandoned && FxPrefs.particleBudget > 0)
                      SizedBox(
                        height: 280,
                        child: ParticleBurst(
                          color: AppTheme.gold,
                          count: FxPrefs.particleBudget,
                        ),
                      ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        AnimatedBuilder(
                          animation: _burst,
                          builder: (context, child) {
                            final t = Curves.easeOutBack.transform(
                              _burst.value,
                            );
                            return Transform.scale(
                              scale: 0.75 + t * 0.25,
                              child: Opacity(
                                opacity: t.clamp(0, 1),
                                child: child,
                              ),
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.all(AppTheme.spaceLg),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: AppTheme.neonGlow(accent, blur: 32),
                              gradient: RadialGradient(
                                colors: [
                                  accent,
                                  AppTheme.electric,
                                  Colors.transparent,
                                ],
                                stops: const [0.15, 0.45, 1],
                              ),
                            ),
                            child: Icon(
                              isAbandoned
                                  ? Icons.link_off_rounded
                                  : Icons.emoji_events_rounded,
                              size: 64,
                              color: AppTheme.text,
                            ),
                          ),
                        ),
                        const SizedBox(height: AppTheme.spaceLg),
                        Text(
                          title,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(letterSpacing: 4),
                        ),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.displayLarge
                              ?.copyWith(fontSize: 34, letterSpacing: 2),
                          textAlign: TextAlign.center,
                        ),
                        if (!isAbandoned)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              youWon ? 'You win' : 'You lose',
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(color: accent),
                            ),
                          ),
                        if (_error != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              _error!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppTheme.danger),
                            ),
                          ),
                        const SizedBox(height: AppTheme.spaceXl),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            if (session.canRematch)
                              NeonButton(
                                label: _rematching ? 'Starting…' : 'Rematch',
                                icon: Icons.replay_rounded,
                                enabled: !_rematching,
                                onPressed: _rematch,
                              )
                            else
                              Text(
                                'Waiting for host rematch…',
                                style: Theme.of(context).textTheme.bodySmall,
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
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
