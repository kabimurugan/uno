import 'dart:async';
import 'dart:math' as math;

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
import 'how_to_play_sheet.dart';
import 'join_room_screen.dart';
import 'settings_sheet.dart';

/// High-class 2D lobby home — sculpted profile bar, hero table showcase, and tactile match panel.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin {
  late final TextEditingController _nameController = TextEditingController(
    text: FxPrefs.playerName.value,
  );
  String? _nameError;
  late final AnimationController _ambient = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 6),
  );

  @override
  void initState() {
    super.initState();
    FxPrefs.reduced.addListener(_syncAmbient);
    _syncAmbient();
  }

  void _syncAmbient() {
    if (!mounted) return;
    if (!FxPrefs.reduced.value) {
      if (!_ambient.isAnimating) _ambient.repeat(reverse: true);
    } else {
      _ambient.stop();
    }
  }

  @override
  void dispose() {
    FxPrefs.reduced.removeListener(_syncAmbient);
    _ambient.dispose();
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
    final name = _nameController.text.trim();
    unawaited(FxPrefs.setPlayerName(name));
    Navigator.of(context).push(
      fadeRoute(CreateRoomScreen(playerName: name)),
    );
  }

  void _goJoin() {
    final error = _validateName();
    setState(() => _nameError = error);
    if (error != null) return;
    final name = _nameController.text.trim();
    unawaited(FxPrefs.setPlayerName(name));
    Navigator.of(context).push(
      fadeRoute(JoinRoomScreen(playerName: name)),
    );
  }

  void _showAvatarPicker() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF151B27),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppTheme.radiusLg),
        ),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppTheme.spaceLg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Choose Emblem',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 14),
                ValueListenableBuilder<int>(
                  valueListenable: FxPrefs.avatarIndex,
                  builder: (context, selected, _) {
                    return Wrap(
                      spacing: 14,
                      runSpacing: 12,
                      children: [
                        for (var i = 0; i < AppTheme.avatars.length; i++)
                          PressScale(
                            onTap: () {
                              FxPrefs.setAvatarIndex(i);
                              Navigator.pop(context);
                            },
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected == i
                                      ? AppTheme.gold
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: AvatarBadge(
                                avatarIndex: i,
                                radius: 22,
                                active: selected == i,
                              ),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = SessionScope.of(context);
    final connected = session.connected;

    return ScreenShell(
      colorWash: AppTheme.tableFeltInner,
      padding: const EdgeInsets.symmetric(
        horizontal: AppTheme.spaceMd,
        vertical: AppTheme.spaceSm,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final short = constraints.maxHeight < 410;
          final split = constraints.maxWidth >= 660;

          return Column(
            children: [
              // AAA Top Header Bar
              Row(
                children: [
                  ValueListenableBuilder<int>(
                    valueListenable: FxPrefs.avatarIndex,
                    builder: (context, avatarIdx, _) {
                      return PressScale(
                        onTap: _showAvatarPicker,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFF252E42), Color(0xFF171D2B)],
                            ),
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMd,
                            ),
                            border: Border.all(color: AppTheme.bevelTop),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AvatarBadge(avatarIndex: avatarIdx, radius: 13),
                              const SizedBox(width: 8),
                              Text(
                                _nameController.text.trim().isEmpty
                                    ? 'Guest Player'
                                    : _nameController.text.trim(),
                                style: Theme.of(context).textTheme.bodySmall
                                    ?.copyWith(
                                      color: AppTheme.text,
                                      fontWeight: FontWeight.w700,
                                    ),
                              ),
                              const SizedBox(width: 5),
                              const Icon(
                                Icons.edit_rounded,
                                size: 12,
                                color: AppTheme.gold,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 8),
                  _HomeStatusPill(
                    connected: connected,
                    error: session.connectionError,
                    serverUrl: kServerUrl,
                    onRetry: () => session.connect(),
                  ),
                  const Spacer(),
                  _HeaderIconPill(
                    icon: Icons.menu_book_rounded,
                    label: short ? null : 'Rules',
                    tooltip: 'How to Play',
                    onTap: () => showHowToPlaySheet(context),
                  ),
                  const SizedBox(width: 8),
                  _HeaderIconPill(
                    icon: Icons.settings_rounded,
                    tooltip: 'Settings',
                    onTap: () => showSettingsSheet(context),
                  ),
                ],
              ),

              Expanded(
                child: FadeRise(
                  child: Center(
                    child: SingleChildScrollView(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 880),
                        child: split
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    flex: 5,
                                    child: _HeroShowcase(
                                      ambient: _ambient,
                                      short: short,
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    flex: 5,
                                    child: _ActionCard(
                                      controller: _nameController,
                                      errorText: _nameError,
                                      connected: connected,
                                      connectionError: session.connectionError,
                                      short: short,
                                      onNameChanged: () {
                                        if (_nameError != null) {
                                          setState(() => _nameError = null);
                                        }
                                      },
                                      onCreate: _goCreate,
                                      onJoin: _goJoin,
                                    ),
                                  ),
                                ],
                              )
                            : ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 420),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    _CompactBrandHeader(short: short),
                                    const SizedBox(height: 10),
                                    _ActionCard(
                                      controller: _nameController,
                                      errorText: _nameError,
                                      connected: connected,
                                      connectionError: session.connectionError,
                                      short: short,
                                      onNameChanged: () {
                                        if (_nameError != null) {
                                          setState(() => _nameError = null);
                                        }
                                      },
                                      onCreate: _goCreate,
                                      onJoin: _goJoin,
                                    ),
                                  ],
                                ),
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

class _HeroShowcase extends StatelessWidget {
  const _HeroShowcase({required this.ambient, required this.short});

  final AnimationController ambient;
  final bool short;

  @override
  Widget build(BuildContext context) {
    final cardW = short ? 54.0 : 64.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: ambient,
          builder: (context, child) {
            final dy = FxPrefs.reduced.value
                ? 0.0
                : math.sin(ambient.value * math.pi) * 4.0;
            return Transform.translate(offset: Offset(0, dy), child: child);
          },
          child: SizedBox(
            height: short ? 112 : 138,
            width: 240,
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Subtle warm pedestal disk behind cards
                Container(
                  width: 170,
                  height: 70,
                  margin: const EdgeInsets.only(top: 46),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    gradient: RadialGradient(
                      colors: [
                        AppTheme.gold.withValues(alpha: 0.24),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(-54, 14),
                  child: Transform.rotate(
                    angle: -0.34,
                    child: GameCard(
                      width: cardW,
                      data: const CardData.number(SuitColor.red, 7),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(-18, 4),
                  child: Transform.rotate(
                    angle: -0.11,
                    child: GameCard(
                      width: cardW,
                      data: const CardData.action(
                        SuitColor.blue,
                        CardAction.skip,
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(18, 4),
                  child: Transform.rotate(
                    angle: 0.11,
                    child: GameCard(
                      width: cardW,
                      data: const CardData.action(
                        SuitColor.green,
                        CardAction.reverse,
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: const Offset(54, 14),
                  child: Transform.rotate(
                    angle: 0.34,
                    child: GameCard(
                      width: cardW,
                      glowColor: AppTheme.gold,
                      data: const CardData.wildDrawFour(),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          AppTheme.brand,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            fontSize: short ? 38 : 48,
            color: AppTheme.electricSoft,
            letterSpacing: 8,
            shadows: const [
              Shadow(
                color: Color(0xBB000000),
                offset: Offset(0, 4),
                blurRadius: 10,
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.navyPanel,
            borderRadius: BorderRadius.circular(AppTheme.radiusPill),
            border: Border.all(color: AppTheme.gold.withValues(alpha: 0.4)),
          ),
          child: Text(
            'CLASSIC 108 · 2–10 PLAYERS',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppTheme.gold,
              fontWeight: FontWeight.w800,
              fontSize: 10.5,
              letterSpacing: 1.6,
            ),
          ),
        ),
      ],
    );
  }
}

class _CompactBrandHeader extends StatelessWidget {
  const _CompactBrandHeader({required this.short});
  final bool short;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const GameCard(
          width: 30,
          data: CardData.number(SuitColor.red, 7),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppTheme.brand,
              style: Theme.of(context).textTheme.displayLarge?.copyWith(
                fontSize: short ? 30 : 38,
                color: AppTheme.electricSoft,
              ),
            ),
            Text(
              'Grand Card Table',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.controller,
    required this.errorText,
    required this.connected,
    required this.connectionError,
    required this.short,
    required this.onNameChanged,
    required this.onCreate,
    required this.onJoin,
  });

  final TextEditingController controller;
  final String? errorText;
  final bool connected;
  final String? connectionError;
  final bool short;
  final VoidCallback onNameChanged;
  final VoidCallback onCreate;
  final VoidCallback onJoin;

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      padding: EdgeInsets.all(short ? 14 : 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.style_rounded,
                size: 18,
                color: AppTheme.gold,
              ),
              const SizedBox(width: 8),
              Text(
                'MATCH LOBBY',
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppTheme.electricSoft,
                  letterSpacing: 1.4,
                ),
              ),
            ],
          ),
          SizedBox(height: short ? 10 : 14),
          NeonField(
            controller: controller,
            label: 'Player Name',
            hint: 'Enter your name',
            prefixIcon: Icons.person_rounded,
            maxLength: 16,
            errorText: errorText,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => onNameChanged(),
          ),
          SizedBox(height: short ? 12 : 16),
          NeonButton(
            label: 'Create Room',
            icon: Icons.add_circle_outline_rounded,
            compact: short,
            expand: true,
            enabled: connected,
            onPressed: onCreate,
          ),
          const SizedBox(height: 8),
          NeonButton(
            label: 'Join Room',
            style: NeonButtonStyle.secondary,
            icon: Icons.login_rounded,
            compact: short,
            expand: true,
            enabled: connected,
            onPressed: onJoin,
          ),
          if (!connected && connectionError != null) ...[
            const SizedBox(height: 8),
            Text(
              connectionError!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.danger,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _HeaderIconPill extends StatelessWidget {
  const _HeaderIconPill({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.label,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: PressScale(
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: label != null ? 11 : 9,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF252E42), Color(0xFF171D2B)],
            ),
            borderRadius: BorderRadius.circular(AppTheme.radiusMd),
            border: Border.all(color: AppTheme.bevelTop),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 17, color: AppTheme.electricSoft),
              if (label != null) ...[
                const SizedBox(width: 6),
                Text(
                  label!,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.text,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeStatusPill extends StatelessWidget {
  const _HomeStatusPill({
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
    final color = connected ? AppTheme.emerald : AppTheme.danger;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppTheme.navyPanel,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            connected ? Icons.circle : Icons.cloud_off_rounded,
            size: connected ? 8 : 13,
            color: color,
          ),
          const SizedBox(width: 6),
          Text(
            connected ? 'Online' : (error != null ? 'Offline' : 'Connecting…'),
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: color,
              fontWeight: FontWeight.w700,
              fontSize: 11,
            ),
          ),
          if (!connected) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onRetry,
              child: Text(
                'Retry',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.gold,
                  fontWeight: FontWeight.w800,
                  fontSize: 11,
                  decoration: TextDecoration.underline,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
