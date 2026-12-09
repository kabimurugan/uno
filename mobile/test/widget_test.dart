import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:card_game/anim/motion.dart';
import 'package:card_game/fx_prefs.dart';
import 'package:card_game/main.dart';
import 'package:card_game/net/session.dart';
import 'package:card_game/net/session_scope.dart';
import 'package:card_game/screens/home_screen.dart';
import 'package:card_game/screens/join_room_screen.dart';
import 'package:card_game/screens/settings_sheet.dart';
import 'package:card_game/screens/splash_screen.dart';
import 'package:card_game/theme/app_theme.dart';
import 'package:card_game/widgets/game_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('splash shows brand then can reach home', (tester) async {
    FxPrefs.reduced.value = true;
    addTearDown(() => FxPrefs.reduced.value = false);

    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(CardGameApp(session: GameSession()));
    await tester.pump();
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.text(AppTheme.brand), findsWidgets);

    await tester.pump(const Duration(milliseconds: 2000));
    await tester.pump(); // avoid pumpAndSettle — ambient animations may loop
    expect(find.byType(HomeScreen), findsOneWidget);
    expect(find.text('Create Room'), findsOneWidget);
    expect(find.text('Join Room'), findsOneWidget);
  });

  testWidgets('home validates empty player name when connected', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final session = GameSession();
    session.connected = true;
    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: MaterialApp(theme: AppTheme.dark(), home: const HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    await tester.tap(find.text('Create Room'));
    await tester.pump();

    expect(find.text('Enter a player name'), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('join room validates short codes', (tester) async {
    FxPrefs.reduced.value = true;
    addTearDown(() => FxPrefs.reduced.value = false);

    await tester.binding.setSurfaceSize(const Size(900, 500));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      SessionScope(
        session: GameSession(),
        child: MaterialApp(
          theme: AppTheme.dark(),
          home: const JoinRoomScreen(playerName: 'Ada'),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 700));

    await tester.tap(find.text('Join Room').last);
    await tester.pump();

    expect(find.text('Enter a 5-character room code'), findsOneWidget);
  });

  testWidgets('reduced effects disables active pulse ticker', (tester) async {
    FxPrefs.reduced.value = true;
    addTearDown(() => FxPrefs.reduced.value = false);

    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: const Scaffold(
          body: ActivePulse(
            active: true,
            child: SizedBox(width: 80, height: 40),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('settings sheet fits small landscape without overflow', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(640, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: TextButton(
                onPressed: () => showSettingsSheet(context),
                child: const Text('Open settings'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open settings'));
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Master sound'), findsOneWidget);
    expect(find.text('Reduced motion'), findsOneWidget);
    expect(find.text('Graphics quality'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('narrow landscape home keeps primary actions', (tester) async {
    await tester.binding.setSurfaceSize(const Size(640, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final session = GameSession();
    session.connected = true;
    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: MaterialApp(theme: AppTheme.dark(), home: const HomeScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 700));

    expect(find.text('Create Room'), findsOneWidget);
    expect(find.text('Join Room'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('game card paints number and wild variants', (tester) async {
    await tester.binding.setSurfaceSize(const Size(400, 300));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              GameCard(data: CardData.number(SuitColor.red, 7)),
              GameCard(data: CardData.wild()),
              GameCard(faceUp: false, data: CardData.number(SuitColor.blue, 1)),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(GameCard), findsNWidgets(3));
    expect(find.bySemanticsLabel('red 7'), findsOneWidget);
    expect(find.bySemanticsLabel('Wild'), findsOneWidget);
    expect(find.bySemanticsLabel('Card back'), findsOneWidget);
  });
}
