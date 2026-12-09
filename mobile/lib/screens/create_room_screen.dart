import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../nav.dart';
import '../net/session.dart';
import '../net/session_scope.dart';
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
  bool _busy = false;
  String? _error;

  Future<void> _create() async {
    final session = SessionScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await session.createRoom(name: widget.playerName, maxPlayers: _limit);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(fadeRoute(const LobbyScreen()));
    } on SessionError catch (e) {
      setState(() => _error = e.message);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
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
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return SingleChildScrollView(
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight,
                        maxWidth: 520,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GlassPanel(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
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
                                      fontSize: 40,
                                      letterSpacing: 2,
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
                                  onChanged: _busy
                                      ? null
                                      : (v) =>
                                            setState(() => _limit = v.round()),
                                ),
                              ),
                              if (_error != null)
                                Text(
                                  _error!,
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppTheme.danger),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            NeonButton(
              label: _busy ? 'Creating…' : 'Create Room',
              icon: Icons.bolt_rounded,
              expand: true,
              enabled: !_busy,
              onPressed: _create,
            ),
          ],
        ),
      ),
    );
  }
}
