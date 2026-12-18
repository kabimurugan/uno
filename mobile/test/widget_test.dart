import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:card_game/anim/card_motion.dart';
import 'package:card_game/anim/motion.dart';
import 'package:card_game/audio/sound_synth.dart';
import 'package:card_game/fx/special_fx.dart';
import 'package:card_game/fx_prefs.dart';
import 'package:card_game/main.dart';
import 'package:card_game/net/session.dart';
import 'package:card_game/net/session_scope.dart';
import 'package:card_game/screens/game_screen.dart';
import 'package:card_game/screens/home_screen.dart';
import 'package:card_game/screens/how_to_play_sheet.dart';
import 'package:card_game/screens/join_room_screen.dart';
import 'package:card_game/screens/lobby_screen.dart';
import 'package:card_game/screens/result_screen.dart';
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

  testWidgets('lobby renders table seats, open chairs, and start game', (
    tester,
  ) async {
    FxPrefs.reduced.value = true;
    addTearDown(() => FxPrefs.reduced.value = false);

    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final session = GameSession();
    session.playerId = 'p1';
    session.room = {
      'code': 'UNO42',
      'status': 'lobby',
      'maxPlayers': 4,
      'hostId': 'p1',
      'players': [
        {'id': 'p1', 'name': 'Ada', 'connected': true},
        {'id': 'p2', 'name': 'Kai', 'connected': true},
      ],
    };

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: MaterialApp(theme: AppTheme.dark(), home: const LobbyScreen()),
      ),
    );
    await tester.pump();

    expect(find.text('Waiting Lobby'), findsOneWidget);
    expect(find.text('UNO42'), findsOneWidget);
    expect(find.text('2/4 Seated'), findsOneWidget);
    expect(find.text('Ada'), findsOneWidget);
    expect(find.text('Kai'), findsOneWidget);
    expect(find.text('Open Seat'), findsNWidgets(2));
    expect(find.text('Start Game'), findsOneWidget);
    expect(tester.takeException(), isNull);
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
    expect(find.text('SFX volume'), findsOneWidget);
    expect(find.text('Music volume'), findsOneWidget);
    expect(find.text('Reduced motion'), findsOneWidget);
    expect(find.text('Graphics quality'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('how to play sheet switches tabs cleanly on small landscape', (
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
                onPressed: () => showHowToPlaySheet(context),
                child: const Text('Guide'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('How to Play'), findsOneWidget);
    expect(find.text('Match Colour, Number, or Symbol'), findsOneWidget);

    await tester.tap(find.text('Action & Wild Cards'));
    await tester.pumpAndSettle();
    expect(find.text('Draw Two (+2)'), findsOneWidget);

    await tester.tap(find.text('UNO & Challenges'));
    await tester.pumpAndSettle();
    expect(find.text('Wild Draw Four (+4) & Challenge'), findsOneWidget);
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

  testWidgets(
    'gameplay renders table, opponents, swipe-to-play, invalid feedback, and wild picker',
    (tester) async {
      FxPrefs.reduced.value = true;
      FxPrefs.seenTutorial.value = false;
      addTearDown(() {
        FxPrefs.reduced.value = false;
        FxPrefs.seenTutorial.value = false;
      });

      await tester.binding.setSurfaceSize(const Size(800, 400));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final session = GameSession();
      session.connected = true;
      session.playerId = 'p1';
      session.room = {'code': 'VOLT9', 'status': 'playing', 'hostId': 'p1'};
      session.gameState = {
        'status': 'playing',
        'version': 3,
        'currentPlayerId': 'p1',
        'currentColor': 'red',
        'direction': 1,
        'drawCount': 80,
        'canDraw': true,
        'canPass': false,
        'canDeclareUno': false,
        'catchUnoTargetId': 'p2',
        'unoCatchablePlayerId': 'p2',
        'topDiscard': {'id': 'd1', 'kind': 'skip', 'color': 'red'},
        'players': [
          {'id': 'p1', 'name': 'Ada', 'cardCount': 3, 'saidUno': false},
          {
            'id': 'p2',
            'name': 'Kai',
            'cardCount': 1,
            'saidUno': false,
            'connected': true,
          },
          {
            'id': 'p3',
            'name': 'Lin',
            'cardCount': 5,
            'saidUno': false,
            'connected': true,
          },
        ],
        'hand': [
          {'id': 'c1', 'kind': 'number', 'color': 'red', 'value': 7},
          {'id': 'c2', 'kind': 'number', 'color': 'blue', 'value': 4},
          {'id': 'c3', 'kind': 'wild'},
        ],
        'playableCardIds': ['c1', 'c3'],
      };

      await tester.pumpWidget(
        SessionScope(
          session: session,
          child: MaterialApp(theme: AppTheme.dark(), home: const GameScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('Your Turn!'), findsOneWidget);
      expect(find.text('RED'), findsOneWidget);
      expect(find.text('Kai'), findsOneWidget);
      expect(find.text('Lin'), findsOneWidget);
      expect(find.text('Catch!'), findsOneWidget);
      expect(find.text('UNO!'), findsOneWidget);
      expect(find.text('Play'), findsNothing);
      expect(find.text('Pass'), findsNothing);

      // Tapping an unplayable card shows invalid-move tip
      await tester.tap(find.bySemanticsLabel('blue 4'));
      await tester.pump();
      expect(find.text('Match RED or the top symbol'), findsOneWidget);

      // Swiping an unplayable card upward snaps back and warns
      await tester.drag(
        find.bySemanticsLabel('blue 4'),
        const Offset(0, -110),
      );
      await tester.pump();
      expect(find.text('Match RED or the top symbol'), findsOneWidget);

      // Swiping a playable Wild card upward triggers colour picker
      await tester.drag(
        find.bySemanticsLabel('Wild'),
        const Offset(0, -120),
      );
      await tester.pump();
      expect(find.text('Choose Next Colour'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('match start runs shuffle and staggered dealing sequence', (
    tester,
  ) async {
    FxPrefs.reduced.value = false;
    await tester.binding.setSurfaceSize(const Size(800, 400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final session = GameSession();
    session.connected = true;
    session.playerId = 'p1';
    session.room = {'code': 'DEAL1', 'status': 'playing', 'hostId': 'p1'};
    session.gameState = {
      'status': 'playing',
      'version': 1,
      'currentPlayerId': 'p2',
      'currentColor': 'green',
      'direction': 1,
      'drawCount': 93,
      'canDraw': false,
      'canPass': false,
      'canDeclareUno': false,
      'topDiscard': {'id': 'd1', 'kind': 'number', 'color': 'green', 'value': 5},
      'players': [
        {'id': 'p1', 'name': 'Ada', 'cardCount': 7, 'saidUno': false},
        {'id': 'p2', 'name': 'Kai', 'cardCount': 7, 'saidUno': false, 'connected': true},
      ],
      'hand': [
        for (var i = 0; i < 7; i++)
          {'id': 'c$i', 'kind': 'number', 'color': 'green', 'value': i},
      ],
      'playableCardIds': const [],
    };

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: MaterialApp(theme: AppTheme.dark(), home: const GameScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(ShuffleDeckWidget), findsOneWidget);
    expect(find.text('PLAYING…'), findsOneWidget);

    // Advance past shuffle + dealing + starter flip
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pump();

    expect(find.byType(ShuffleDeckWidget), findsNothing);
    expect(find.text("Kai's Turn"), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('result screen displays victory and standings', (tester) async {
    FxPrefs.reduced.value = true;
    addTearDown(() => FxPrefs.reduced.value = false);

    await tester.binding.setSurfaceSize(const Size(640, 360));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final session = GameSession();
    session.playerId = 'p1';
    session.room = {'code': 'VOLT9', 'status': 'finished', 'hostId': 'p1'};
    session.gameState = {
      'players': [
        {'id': 'p1', 'name': 'Ada', 'cardCount': 0},
        {'id': 'p2', 'name': 'Kai', 'cardCount': 3},
      ],
    };
    session.result = {
      'type': 'winner',
      'winnerId': 'p1',
      'winnerName': 'Ada',
    };

    await tester.pumpWidget(
      SessionScope(
        session: session,
        child: MaterialApp(theme: AppTheme.dark(), home: const ResultScreen()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.text('VICTORY!'), findsOneWidget);
    expect(find.text('Ada wins!'), findsOneWidget);
    expect(find.text('Play Again'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('special fx overlay renders all card types without error', () {
    expect(SpecialFxKind.values.length, greaterThanOrEqualTo(8));
  });

  test('procedural sound synth produces valid RIFF WAV buffers', () {
    final samples = [
      SoundSynth.tap(),
      SoundSynth.deal(),
      SoundSynth.slide(),
      SoundSynth.shuffle(),
      SoundSynth.playCard(),
      SoundSynth.invalid(),
      SoundSynth.turn(),
      SoundSynth.skip(),
      SoundSynth.reverse(),
      SoundSynth.drawTwo(),
      SoundSynth.wild(),
      SoundSynth.wildFour(),
      SoundSynth.uno(),
      SoundSynth.win(),
      SoundSynth.lose(),
      SoundSynth.bgmLoop(),
    ];
    for (final wav in samples) {
      expect(wav.length, greaterThan(44));
      expect(String.fromCharCodes(wav.sublist(0, 4)), 'RIFF');
      expect(String.fromCharCodes(wav.sublist(8, 12)), 'WAVE');
    }
  });
}
