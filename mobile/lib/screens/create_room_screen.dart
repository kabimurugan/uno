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
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: AppTheme.text,
                ),
                const SizedBox(width: 4),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Create Room',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      'Host: ${widget.playerName}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.gold,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: GlassPanel(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Table Capacity',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const Spacer(),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.gold.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(
                                    AppTheme.radiusPill,
                                  ),
                                  border: Border.all(
                                    color: AppTheme.gold.withValues(alpha: 0.6),
                                  ),
                                ),
                                child: Text(
                                  '$_limit players',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(color: AppTheme.electricSoft),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final preset in const [2, 3, 4, 6, 8, 10])
                                ChoiceChip(
                                  label: Text('$preset'),
                                  selected: _limit == preset,
                                  onSelected: _busy
                                      ? null
                                      : (_) => setState(() => _limit = preset),
                                  selectedColor: AppTheme.gold.withValues(
                                    alpha: 0.25,
                                  ),
                                  backgroundColor: AppTheme.navyDeep,
                                  side: BorderSide(
                                    color: _limit == preset
                                        ? AppTheme.gold
                                        : AppTheme.bevelTop,
                                  ),
                                  labelStyle: TextStyle(
                                    color: _limit == preset
                                        ? AppTheme.electricSoft
                                        : AppTheme.textDim,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              activeTrackColor: AppTheme.gold,
                              inactiveTrackColor: AppTheme.bevelTop,
                              thumbColor: AppTheme.electricSoft,
                            ),
                            child: Slider(
                              min: 2,
                              max: 10,
                              divisions: 8,
                              value: _limit.toDouble(),
                              label: '$_limit',
                              onChanged: _busy
                                  ? null
                                  : (v) => setState(() => _limit = v.round()),
                            ),
                          ),
                          const Divider(color: AppTheme.outline, height: 18),
                          Text(
                            'Classic 108-card deck · 7 cards dealt · Wild Draw Four challenge enabled',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          if (_error != null) ...[
                            const SizedBox(height: 8),
                            Text(
                              _error!,
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppTheme.danger),
                            ),
                          ],
                          const SizedBox(height: 14),
                          NeonButton(
                            label: _busy ? 'Creating…' : 'Create Room',
                            icon: Icons.add_circle_outline_rounded,
                            expand: true,
                            enabled: !_busy,
                            onPressed: _create,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
