import 'package:material_ui/material_ui.dart';

import '../fx_prefs.dart';
import '../theme/app_theme.dart';
import 'particles.dart';

enum SpecialFxKind {
  none,
  skip,
  reverse,
  draw2,
  wild,
  wild4,
  uno,
  catchUno,
  win,
}

/// Full-bleed presentation overlay — never blocks hits after fade starts.
class SpecialFxOverlay extends StatefulWidget {
  const SpecialFxOverlay({
    super.key,
    required this.kind,
    this.label,
    this.onDone,
  });

  final SpecialFxKind kind;
  final String? label;
  final VoidCallback? onDone;

  @override
  State<SpecialFxOverlay> createState() => _SpecialFxOverlayState();
}

class _SpecialFxOverlayState extends State<SpecialFxOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: FxPrefs.allowHeavyFx ? 900 : 550),
  )..forward();

  @override
  void initState() {
    super.initState();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone?.call();
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.kind == SpecialFxKind.none) return const SizedBox.shrink();
    final color = switch (widget.kind) {
      SpecialFxKind.skip => AppTheme.warn,
      SpecialFxKind.reverse => AppTheme.electric,
      SpecialFxKind.draw2 => AppTheme.danger,
      SpecialFxKind.wild => AppTheme.violet,
      SpecialFxKind.wild4 => AppTheme.violetSoft,
      SpecialFxKind.uno => AppTheme.electricSoft,
      SpecialFxKind.catchUno => AppTheme.danger,
      SpecialFxKind.win => AppTheme.gold,
      SpecialFxKind.none => AppTheme.electric,
    };
    final title =
        widget.label ??
        switch (widget.kind) {
          SpecialFxKind.skip => 'SKIP',
          SpecialFxKind.reverse => 'REVERSE',
          SpecialFxKind.draw2 => '+2',
          SpecialFxKind.wild => 'WILD',
          SpecialFxKind.wild4 => '+4',
          SpecialFxKind.uno => 'UNO!',
          SpecialFxKind.catchUno => 'CAUGHT',
          SpecialFxKind.win => 'VICTORY',
          SpecialFxKind.none => '',
        };

    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _c,
        builder: (context, _) {
          final t = Curves.easeOutCubic.transform(_c.value);
          final shake =
              FxPrefs.allowHeavyFx &&
                  (widget.kind == SpecialFxKind.wild4 ||
                      widget.kind == SpecialFxKind.uno)
              ? (1 - t) * 4 * ((_c.value * 40).floor().isEven ? 1 : -1)
              : 0.0;
          return Transform.translate(
            offset: Offset(shake, 0),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (FxPrefs.particleBudget > 0)
                  ParticleBurst(color: color, count: FxPrefs.particleBudget),
                Center(
                  child: Opacity(
                    opacity: (1 - t * 0.35).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 0.7 + t * 0.45,
                      child: Text(
                        title,
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(
                              fontSize: widget.kind == SpecialFxKind.uno
                                  ? 64
                                  : 48,
                              color: color,
                              shadows: AppTheme.neonGlow(color, blur: 24),
                            ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
