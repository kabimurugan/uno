import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../fx_prefs.dart';
import '../nav.dart';
import '../net/config.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/game_card.dart';
import 'create_room_screen.dart';
import 'join_room_screen.dart';
import 'settings_sheet.dart';

/// Simple, centered game-home — brand + name + play actions on one “table”.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  final _nameController = TextEditingController();
  String? _nameError;
  late final AnimationController _glow = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );

  @override
  void initState() {
    super.initState();
    if (!FxPrefs.reduced.value) _glow.repeat(reverse: true);
  }

  @override
  void dispose() {
    _glow.dispose();
    _nameController.dispose();
    super.dispose();
  }

  String? _validateName() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return 'Enter a player name';
    if (name.length < 2) return 'Name must be at least 2 characters';
    if (name.length > 16) return 'Name must be 16 characters or fewer';
    return null;
  }

  void _goCreate() {
    final error = _validateName();
    setState(() => _nameError = error);
    if (error != null) return;
    Navigator.of(context).push(
      fadeRoute(CreateRoomScreen(playerName: _nameController.text.trim())),
    );
  }

  void _goJoin() {
    final error = _validateName();
    setState(() => _nameError = error);
    if (error != null) return;
    Navigator.of(context).push(
      fadeRoute(JoinRoomScreen(playerName: _nameController.text.trim())),
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final connected = session.connected;

    return ScreenShell(
      colorWash: AppTheme.electric.withValues(alpha: 0.55),
      topTrailing: IconButton(
        tooltip: 'Settings',
        onPressed: () => showSettingsSheet(context),
        icon: const Icon(Icons.settings_rounded, color: AppTheme.textDim),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final short = constraints.maxHeight < 380;
          return Stack(
            alignment: Alignment.center,
            children: [
              // Soft “home table” so the screen feels grounded
              IgnorePointer(
                child: AnimatedBuilder(
                  animation: _glow,
                  builder: (context, _) {
                    final pulse = FxPrefs.reduced.value
                        ? 0.55
                        : 0.45 + _glow.value * 0.2;
                    return CustomPaint(
                      size: Size(constraints.maxWidth, constraints.maxHeight),
                      painter: _HomeTablePainter(intensity: pulse),
                    );
                  },
                ),
              ),
              // Quiet card accents behind the panel (not a second column)
              if (constraints.maxWidth >= 700)
                const IgnorePointer(child: _HomeCardAura()),

              FadeRise(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 440),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              AppTheme.brand,
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .displayLarge
                                  ?.copyWith(
                                    fontSize: short ? 40 : 56,
                                    letterSpacing: 12,
                                    shadows: AppTheme.neonGlow(
                                      AppTheme.electric,
                                      blur: 26,
                                    ),
                                  ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Your table. Your rules. Real players.',
                              textAlign: TextAlign.center,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(color: AppTheme.textDim),
                            ),
                            SizedBox(height: short ? 14 : 22),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.fromLTRB(
                                18,
                                short ? 14 : 18,
                                18,
                                short ? 14 : 18,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xE60A1024),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: AppTheme.electric.withValues(
                                    alpha: 0.28,
                                  ),
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.electric.withValues(
                                      alpha: 0.12,
                                    ),
                                    blurRadius: 28,
                                    spreadRadius: 2,
                                  ),
                                  const BoxShadow(
                                    color: Color(0x88000000),
                                    blurRadius: 20,
                                    offset: Offset(0, 10),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  NeonField(
                                    controller: _nameController,
                                    label: 'Your name',
                                    hint: 'Type a name to play',
                                    maxLength: 16,
                                    errorText: _nameError,
                                    textCapitalization:
                                        TextCapitalization.words,
                                    onChanged: (_) {
                                      if (_nameError != null) {
                                        setState(() => _nameError = null);
                                      }
                                    },
                                  ),
                                  const SizedBox(height: 14),
                                  NeonButton(
                                    label: 'Create Room',
                                    icon: Icons.bolt_rounded,
                                    expand: true,
                                    enabled: connected,
                                    onPressed: _goCreate,
                                  ),
                                  const SizedBox(height: 10),
                                  NeonButton(
                                    label: 'Join Room',
                                    style: NeonButtonStyle.secondary,
                                    icon: Icons.meeting_room_rounded,
                                    expand: true,
                                    enabled: connected,
                                    onPressed: _goJoin,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            _HomeStatus(
                              connected: connected,
                              error: session.connectionError,
                              serverUrl: kServerUrl,
                              onRetry: () => session.connect(),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _HomeStatus extends StatelessWidget {
  const _HomeStatus({
    required this.connected,
    required this.error,
    required this.serverUrl,
    required this.onRetry,
  });

  final bool connected;
  final String? error;
  final String serverUrl;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final color = connected ? AppTheme.electricSoft : AppTheme.danger;
    final text = connected
        ? 'Online'
        : (error ?? 'Connecting…');
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          connected ? Icons.circle : Icons.error_outline_rounded,
          size: connected ? 8 : 14,
          color: color,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            connected ? '$text · $serverUrl' : text,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: color,
                  fontSize: 11,
                ),
          ),
        ),
        if (!connected) ...[
          const SizedBox(width: 8),
          TextButton(
            onPressed: onRetry,
            child: const Text('Retry'),
          ),
        ],
      ],
    );
  }
}

class _HomeTablePainter extends CustomPainter {
  _HomeTablePainter({required this.intensity});
  final double intensity;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.52);
    final oval = Rect.fromCenter(
      center: center,
      width: size.width * 0.72,
      height: size.height * 0.42,
    );
    canvas.drawOval(
      oval,
      Paint()
        ..shader = RadialGradient(
          colors: [
            AppTheme.electric.withValues(alpha: 0.16 * intensity),
            AppTheme.violet.withValues(alpha: 0.06 * intensity),
            Colors.transparent,
          ],
          stops: const [0, 0.45, 1],
        ).createShader(oval),
    );
    canvas.drawOval(
      oval.inflate(8),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = AppTheme.electric.withValues(alpha: 0.18 * intensity),
    );
  }

  @override
  bool shouldRepaint(covariant _HomeTablePainter old) =>
      old.intensity != intensity;
}

class _HomeCardAura extends StatelessWidget {
  const _HomeCardAura();

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(
          left: 28,
          bottom: 36,
          child: Transform.rotate(
            angle: -0.35,
            child: Opacity(
              opacity: 0.35,
              child: GameCard(
                width: 54,
                data: const CardData.number(SuitColor.red, 7),
              ),
            ),
          ),
        ),
        Positioned(
          right: 36,
          bottom: 44,
          child: Transform.rotate(
            angle: 0.28,
            child: Opacity(
              opacity: 0.35,
              child: GameCard(
                width: 54,
                data: const CardData.wildDrawFour(),
              ),
            ),
          ),
        ),
        Positioned(
          right: 80,
          top: 28,
          child: Transform.rotate(
            angle: 0.18,
            child: Opacity(
              opacity: 0.22,
              child: GameCard(
                width: 48,
                faceUp: false,
                data: const CardData.number(SuitColor.blue, 1),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
