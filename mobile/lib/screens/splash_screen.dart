import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../nav.dart';
import '../theme/app_theme.dart';
import '../widgets/game_card.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1300),
  )..forward();
  Timer? _go;

  @override
  void initState() {
    super.initState();
    _go = Timer(const Duration(milliseconds: 1800), () {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(fadeRoute(const HomeScreen()));
    });
  }

  @override
  void dispose() {
    _go?.cancel();
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -0.15),
                radius: 1.15,
                colors: [
                  Color(0xFF1D322B),
                  AppTheme.navy,
                  AppTheme.navyDeep,
                ],
                stops: [0.0, 0.58, 1.0],
              ),
            ),
          ),
          Center(
            child: AnimatedBuilder(
              animation: _c,
              builder: (context, child) {
                final t = FxPrefs.reduced.value
                    ? 1.0
                    : Curves.easeOutBack.transform(_c.value.clamp(0.0, 1.0));
                return Opacity(
                  opacity: t.clamp(0.0, 1.0),
                  child: Transform.scale(scale: 0.84 + t * 0.16, child: child),
                );
              },
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 156,
                    height: 88,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Transform.translate(
                          offset: const Offset(-30, 8),
                          child: Transform.rotate(
                            angle: -0.28,
                            child: const GameCard(
                              width: 48,
                              data: CardData.number(SuitColor.red, 7),
                            ),
                          ),
                        ),
                        Transform.translate(
                          offset: const Offset(30, 8),
                          child: Transform.rotate(
                            angle: 0.28,
                            child: const GameCard(
                              width: 48,
                              data: CardData.action(
                                SuitColor.green,
                                CardAction.reverse,
                              ),
                            ),
                          ),
                        ),
                        const GameCard(
                          width: 52,
                          glowColor: AppTheme.gold,
                          data: CardData.wildDrawFour(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppTheme.brand,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      color: AppTheme.electricSoft,
                      shadows: [
                        const Shadow(
                          color: Color(0xAA000000),
                          offset: Offset(0, 4),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.navyPanel,
                      borderRadius: BorderRadius.circular(AppTheme.radiusPill),
                      border: Border.all(
                        color: AppTheme.gold.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      'GRAND CARD TABLE',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        letterSpacing: 3.2,
                        color: AppTheme.gold,
                        fontWeight: FontWeight.w800,
                        fontSize: 10.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
