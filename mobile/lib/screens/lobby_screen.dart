import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../nav.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import 'game_screen.dart';
import 'home_screen.dart';

class LobbyScreen extends StatelessWidget {
  const LobbyScreen({
    super.key,
    required this.playerName,
    required this.roomCode,
    required this.playerLimit,
    required this.isHost,
  });

  final String playerName;
  final String roomCode;
  final int playerLimit;
  final bool isHost;

  void _copy(BuildContext context) {
    Clipboard.setData(ClipboardData(text: roomCode));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Room code copied'),
        duration: Duration(seconds: 1),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _leave(BuildContext context) {
    Navigator.of(context)
        .pushAndRemoveUntil(fadeRoute(const HomeScreen()), (_) => false);
  }

  void _start(BuildContext context) {
    Navigator.of(context).pushReplacement(
      fadeRoute(
        GameScreen(
          playerName: playerName,
          roomCode: roomCode,
          playerLimit: playerLimit,
          isHost: isHost,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // UI prototype: only the local player occupies a seat.
    final seats = List<String?>.filled(playerLimit, null);
    seats[0] = playerName;

    return ScreenShell(
      child: FadeRise(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Waiting Lobby',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Spacer(),
                NeonButton(
                  label: 'Leave',
                  style: NeonButtonStyle.ghost,
                  onPressed: () => _leave(context),
                ),
              ],
            ),
            const SizedBox(height: AppTheme.spaceMd),
            Container(
              padding: const EdgeInsets.all(AppTheme.spaceMd),
              decoration: BoxDecoration(
                color: AppTheme.navyPanel.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(AppTheme.radiusMd),
                border: Border.all(color: AppTheme.outline),
              ),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Room code',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      Text(
                        roomCode,
                        style: Theme.of(context).textTheme.headlineMedium
                            ?.copyWith(
                              letterSpacing: 4,
                              color: AppTheme.electricSoft,
                            ),
                      ),
                    ],
                  ),
                  const Spacer(),
                  NeonButton(
                    label: 'Copy',
                    style: NeonButtonStyle.secondary,
                    icon: Icons.copy_rounded,
                    onPressed: () => _copy(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppTheme.spaceMd),
            Text(
              'Players (${seats.whereType<String>().length}/$playerLimit)',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: AppTheme.spaceSm),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final cols = constraints.maxWidth > 700
                      ? 5
                      : constraints.maxWidth > 480
                      ? 4
                      : 3;
                  return GridView.builder(
                    itemCount: playerLimit,
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: cols,
                      mainAxisSpacing: AppTheme.spaceSm,
                      crossAxisSpacing: AppTheme.spaceSm,
                      childAspectRatio: 2.6,
                    ),
                    itemBuilder: (context, index) {
                      final name = seats[index];
                      if (name == null) {
                        return Container(
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(
                              AppTheme.radiusMd,
                            ),
                            border: Border.all(color: AppTheme.outline),
                          ),
                          child: Text(
                            'Open slot',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        );
                      }
                      return PlayerBadge(
                        name: name,
                        cardCount: 0,
                        isHost: isHost && index == 0,
                        isYou: index == 0,
                      );
                    },
                  );
                },
              ),
            ),
            if (isHost)
              NeonButton(
                label: 'Start Game',
                icon: Icons.play_arrow_rounded,
                expand: true,
                onPressed: () => _start(context),
              )
            else
              Text(
                'Waiting for host to start…',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            if (!isHost) ...[
              const SizedBox(height: AppTheme.spaceSm),
              // Prototype affordance so join flow can still preview the game UI.
              NeonButton(
                label: 'Preview Table (UI only)',
                style: NeonButtonStyle.ghost,
                expand: true,
                onPressed: () => _start(context),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
