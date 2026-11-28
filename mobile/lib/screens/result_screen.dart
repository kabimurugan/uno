import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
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
    duration: const Duration(milliseconds: 1200),
  )..forward();
  GameSession? _session;
  bool _rematching = false;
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

    return ScreenShell(
      child: FadeRise(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedBuilder(
                  animation: _burst,
                  builder: (context, child) {
                    final t = Curves.easeOutCubic.transform(_burst.value);
                    return Transform.scale(
                      scale: 0.86 + t * 0.14,
                      child: Opacity(opacity: t, child: child),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(AppTheme.spaceLg),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: AppTheme.neonGlow(
                        isAbandoned
                            ? AppTheme.danger
                            : (youWon ? AppTheme.electric : AppTheme.violet),
                        blur: 28,
                      ),
                      gradient: RadialGradient(
                        colors: [
                          isAbandoned
                              ? AppTheme.danger
                              : (youWon ? AppTheme.electric : AppTheme.violet),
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
                      size: 56,
                      color: AppTheme.text,
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spaceLg),
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(letterSpacing: 3),
                ),
                Text(
                  subtitle,
                  style: Theme.of(context).textTheme.displayLarge
                      ?.copyWith(fontSize: 32, letterSpacing: 1),
                  textAlign: TextAlign.center,
                ),
                if (!isAbandoned)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      youWon ? 'You win' : 'You lose',
                      style: Theme.of(context).textTheme.titleMedium,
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
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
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
                    const SizedBox(width: 12),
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
    );
  }
}
