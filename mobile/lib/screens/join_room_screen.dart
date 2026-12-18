import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../anim/motion.dart';
import '../nav.dart';
import '../net/session.dart';
import '../net/session_scope.dart';
import '../theme/app_theme.dart';
import '../widgets/controls.dart';
import 'lobby_screen.dart';

class JoinRoomScreen extends StatefulWidget {
  const JoinRoomScreen({super.key, required this.playerName});

  final String playerName;

  @override
  State<JoinRoomScreen> createState() => _JoinRoomScreenState();
}

class _JoinRoomScreenState extends State<JoinRoomScreen> {
  final _codeController = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final raw = (data?.text ?? '').toUpperCase().replaceAll(
      RegExp(r'[^A-Z0-9]'),
      '',
    );
    if (raw.isEmpty) return;
    final clipped = raw.length > 5 ? raw.substring(0, 5) : raw;
    _codeController.text = clipped;
    if (_error != null) setState(() => _error = null);
  }

  Future<void> _join() async {
    final code = _codeController.text.trim().toUpperCase();
    if (code.length != 5) {
      setState(() => _error = 'Enter a 5-character room code');
      return;
    }
    if (!RegExp(r'^[A-Z0-9]{5}$').hasMatch(code)) {
      setState(() => _error = 'Use letters and numbers only');
      return;
    }

    final session = SessionScope.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await session.joinRoom(code: code, name: widget.playerName);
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
                      'Join Room',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      'Player: ${widget.playerName}',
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
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: GlassPanel(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          NeonField(
                            controller: _codeController,
                            label: '5-Character Room Code',
                            hint: 'ABCD1',
                            maxLength: 5,
                            errorText: _error,
                            textCapitalization: TextCapitalization.characters,
                            keyboardType: TextInputType.visiblePassword,
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(
                                  letterSpacing: 8,
                                  color: AppTheme.electricSoft,
                                ),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[A-Za-z0-9]'),
                              ),
                              UpperCaseTextFormatter(),
                            ],
                            suffix: IconButton(
                              tooltip: 'Paste code',
                              onPressed: _paste,
                              icon: const Icon(
                                Icons.content_paste_rounded,
                                size: 18,
                                color: AppTheme.gold,
                              ),
                            ),
                            onChanged: (_) {
                              if (_error != null) {
                                setState(() => _error = null);
                              }
                            },
                          ),
                          const SizedBox(height: 16),
                          NeonButton(
                            label: _busy ? 'Joining…' : 'Join Room',
                            icon: Icons.login_rounded,
                            expand: true,
                            enabled: !_busy,
                            onPressed: _join,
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

class UpperCaseTextFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    return newValue.copyWith(text: newValue.text.toUpperCase());
  }
}
