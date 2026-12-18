import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'audio/volt_audio.dart';
import 'fx_prefs.dart';
import 'net/session.dart';
import 'net/session_scope.dart';
import 'screens/splash_screen.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  await FxPrefs.load();
  unawaited(VoltAudio.init());

  final session = GameSession();
  // Connect in background so splash can animate immediately.
  unawaited(session.connect());

  runApp(CardGameApp(session: session));
}

class CardGameApp extends StatelessWidget {
  const CardGameApp({super.key, required this.session});

  final GameSession session;

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      session: session,
      child: MaterialApp(
        title: AppTheme.brand,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.dark(),
        home: const SplashScreen(),
      ),
    );
  }
}
