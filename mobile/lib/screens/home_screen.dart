import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../nav.dart';
import '../net/config.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import '../widgets/game_card.dart';
import 'create_room_screen.dart';
import 'join_room_screen.dart';
import 'settings_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _nameController = TextEditingController();
  String? _nameError;

  @override
  void dispose() {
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
    Navigator.of(
      context,
    ).push(fadeRoute(JoinRoomScreen(playerName: _nameController.text.trim())));
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);

    return ScreenShell(
      topTrailing: IconButton(
        tooltip: 'Settings',
        onPressed: () => showSettingsSheet(context),
        icon: const Icon(Icons.settings_rounded, color: AppTheme.textDim),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 640;
          final cardW = narrow ? 52.0 : 64.0;

          return Row(
            children: [
              Expanded(
                flex: 5,
                child: FadeRise(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          colors: [AppTheme.electricSoft, AppTheme.violetSoft],
                        ).createShader(bounds),
                        child: Text(
                          AppTheme.brand,
                          style: Theme.of(context).textTheme.displayLarge
                              ?.copyWith(color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceXs),
                      Text(
                        'Neon multiplayer card battles',
                        style: Theme.of(context).textTheme.bodyMedium
                            ?.copyWith(color: AppTheme.textDim),
                      ),
                      const SizedBox(height: AppTheme.spaceSm),
                      _ConnectionChip(
                        connected: session.connected,
                        error: session.connectionError,
                        onRetry: () => session.connect(),
                      ),
                      const SizedBox(height: AppTheme.spaceMd),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 360),
                        child: NeonField(
                          controller: _nameController,
                          label: 'Player name',
                          hint: 'Enter your name',
                          maxLength: 16,
                          errorText: _nameError,
                          textCapitalization: TextCapitalization.words,
                          onChanged: (_) {
                            if (_nameError != null) {
                              setState(() => _nameError = null);
                            }
                          },
                        ),
                      ),
                      const SizedBox(height: AppTheme.spaceMd),
                      Wrap(
                        spacing: AppTheme.spaceSm,
                        runSpacing: AppTheme.spaceSm,
                        children: [
                          NeonButton(
                            label: 'Create Room',
                            icon: Icons.add_rounded,
                            enabled: session.connected,
                            onPressed: _goCreate,
                          ),
                          NeonButton(
                            label: 'Join Room',
                            style: NeonButtonStyle.secondary,
                            icon: Icons.login_rounded,
                            enabled: session.connected,
                            onPressed: _goJoin,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              if (!narrow) ...[
                const SizedBox(width: AppTheme.spaceLg),
                Expanded(
                  flex: 4,
                  child: FadeRise(
                    delay: const Duration(milliseconds: 120),
                    child: Align(
                      alignment: Alignment.center,
                      child: Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        alignment: WrapAlignment.center,
                        children: [
                          GameCard(
                            width: cardW,
                            data: const CardData.number(SuitColor.red, 7),
                          ),
                          GameCard(
                            width: cardW,
                            data: const CardData.action(
                              SuitColor.blue,
                              CardAction.skip,
                            ),
                          ),
                          GameCard(
                            width: cardW,
                            data: const CardData.wildDrawFour(),
                          ),
                          GameCard(
                            width: cardW,
                            faceUp: false,
                            data: const CardData.number(SuitColor.green, 0),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _ConnectionChip extends StatelessWidget {
  const _ConnectionChip({
    required this.connected,
    required this.error,
    required this.onRetry,
  });

  final bool connected;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final c = connected ? AppTheme.electricSoft : AppTheme.danger;
    return Row(
      children: [
        Icon(
          connected ? Icons.wifi_rounded : Icons.wifi_off_rounded,
          size: 16,
          color: c,
        ),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            connected
                ? 'Connected · $kServerUrl'
                : (error ?? 'Connecting to $kServerUrl…'),
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: c),
          ),
        ),
        if (!connected) ...[
          const SizedBox(width: 8),
          NeonButton(
            label: 'Retry',
            style: NeonButtonStyle.ghost,
            onPressed: onRetry,
          ),
        ],
      ],
    );
  }
}
