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
                  'Join Room',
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
                        maxWidth: 420,
                      ),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: GlassPanel(
                          child: NeonField(
                            controller: _codeController,
                            label: 'Room code',
                            hint: 'ABCD1',
                            maxLength: 5,
                            errorText: _error,
                            textCapitalization: TextCapitalization.characters,
                            keyboardType: TextInputType.visiblePassword,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[A-Za-z0-9]'),
                              ),
                              UpperCaseTextFormatter(),
                            ],
                            onChanged: (_) {
                              if (_error != null) {
                                setState(() => _error = null);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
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
