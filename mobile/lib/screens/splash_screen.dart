import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../fx/arena_backdrop.dart';
import '../fx/particles.dart';
import '../fx_prefs.dart';
import '../nav.dart';
import '../theme/app_theme.dart';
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
    duration: const Duration(milliseconds: 1400),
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
      body: ArenaBackdrop(
        intensity: 1.2,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (!FxPrefs.reduced.value) const AmbientSparks(seed: 11),
            Center(
              child: AnimatedBuilder(
                animation: _c,
                builder: (context, child) {
                  final t = Curves.easeOutBack.transform(_c.value.clamp(0, 1));
                  return Opacity(
                    opacity: t.clamp(0.0, 1.0),
                    child: Transform.scale(scale: 0.7 + t * 0.3, child: child),
                  );
                },
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      AppTheme.brand,
                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        shadows: AppTheme.neonGlow(AppTheme.electric, blur: 28),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'MULTIplayer ARENA',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        letterSpacing: 4,
                        color: AppTheme.electricSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
