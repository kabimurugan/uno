import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../nav.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import 'lobby_screen.dart';

class CreateRoomScreen extends StatefulWidget {
  const CreateRoomScreen({super.key, required this.playerName});

  final String playerName;

  @override
  State<CreateRoomScreen> createState() => _CreateRoomScreenState();
}

class _CreateRoomScreenState extends State<CreateRoomScreen> {
  int _limit = 4;

  String _code() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rand = Random();
    return List.generate(5, (_) => chars[rand.nextInt(chars.length)]).join();
  }

  void _create() {
    Navigator.of(context).pushReplacement(
      fadeRoute(
        LobbyScreen(
          playerName: widget.playerName,
          roomCode: _code(),
          playerLimit: _limit,
          isHost: true,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ScreenShell(
      child: FadeRise(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: AppTheme.text,
                ),
                Text(
                  'Create Room',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
              ],
            ),
            Text(
              'Playing as ${widget.playerName}',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            Expanded(
              child: Align(
                alignment: Alignment.centerLeft,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Player limit',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppTheme.spaceSm),
                      Text(
                        '$_limit players',
                        style: Theme.of(context).textTheme.displayLarge
                            ?.copyWith(
                              fontSize: 36,
                              letterSpacing: 1,
                              color: AppTheme.electricSoft,
                            ),
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: AppTheme.electric,
                          inactiveTrackColor: AppTheme.outline,
                          thumbColor: AppTheme.electricSoft,
                          overlayColor: AppTheme.electric.withValues(
                            alpha: 0.15,
                          ),
                        ),
                        child: Slider(
                          min: 2,
                          max: 10,
                          divisions: 8,
                          value: _limit.toDouble(),
                          label: '$_limit',
                          onChanged: (v) => setState(() => _limit = v.round()),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            '2',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          Text(
                            '10',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
            NeonButton(
              label: 'Create Room',
              icon: Icons.meeting_room_rounded,
              expand: true,
              onPressed: _create,
            ),
          ],
        ),
      ),
    );
  }
}
