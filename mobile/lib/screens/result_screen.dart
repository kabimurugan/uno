import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../nav.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import 'home_screen.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.winnerName,
    required this.isLocalWinner,
  });

  final String winnerName;
  final bool isLocalWinner;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _burst = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..forward();

  @override
  void dispose() {
    _burst.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
                      boxShadow: AppTheme.neonGlow(AppTheme.violet, blur: 28),
                      gradient: const RadialGradient(
                        colors: [
                          AppTheme.violet,
                          AppTheme.electric,
                          Colors.transparent,
                        ],
                        stops: [0.15, 0.45, 1],
                      ),
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      size: 56,
                      color: AppTheme.text,
                    ),
                  ),
                ),
                const SizedBox(height: AppTheme.spaceLg),
                Text(
                  'Winner',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(letterSpacing: 3),
                ),
                Text(
                  widget.winnerName,
                  style: Theme.of(context).textTheme.displayLarge
                      ?.copyWith(fontSize: 36, letterSpacing: 2),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: AppTheme.spaceSm),
                Text(
                  widget.isLocalWinner
                      ? 'Clean sweep — rematch?'
                      : 'Good game — try again?',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppTheme.textDim),
                ),
                const SizedBox(height: AppTheme.spaceXl),
                Wrap(
                  spacing: AppTheme.spaceSm,
                  runSpacing: AppTheme.spaceSm,
                  alignment: WrapAlignment.center,
                  children: [
                    NeonButton(
                      label: 'Play Again',
                      icon: Icons.replay_rounded,
                      onPressed: () {
                        Navigator.of(context).pushAndRemoveUntil(
                          fadeRoute(const HomeScreen()),
                          (_) => false,
                        );
                      },
                    ),
                    NeonButton(
                      label: 'Return Home',
                      style: NeonButtonStyle.ghost,
                      onPressed: () {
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
