import 'package:cricketmania/app/theme.dart';
import 'package:cricketmania/core/data/teams_data.dart';
import 'package:cricketmania/core/enums.dart';
import 'package:cricketmania/core/models.dart';
import 'package:cricketmania/screens/achievements_screen.dart';
import 'package:cricketmania/screens/app_shell.dart';
import 'package:cricketmania/screens/career_screen.dart';
import 'package:cricketmania/screens/cosmetics_screen.dart';
import 'package:cricketmania/screens/daily_challenge_screen.dart';
import 'package:cricketmania/screens/gameplay_screen.dart';
import 'package:cricketmania/screens/main_menu_screen.dart';
import 'package:cricketmania/screens/match_config_screen.dart';
import 'package:cricketmania/screens/mode_select_screen.dart';
import 'package:cricketmania/screens/profiles_screen.dart';
import 'package:cricketmania/screens/settings_screen.dart';
import 'package:cricketmania/screens/tournament_screen.dart';
import 'package:cricketmania/screens/tutorial_screen.dart';
import 'package:cricketmania/services/game_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) => MaterialApp(theme: CMTheme.build(), home: child);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'all nine match configurations mount at 320px and pause on backgrounding',
    (tester) async {
      tester.view.physicalSize = const Size(320, 690);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final store = GameStore();
      await store.init();
      await store.updateSettings((s) {
        s.sfxEnabled = false;
        s.hapticsEnabled = false;
        s.reducedMotion = true;
      });
      for (final mode in GameMode.values) {
        final chasing =
            mode == GameMode.chaseMaster || mode == GameMode.dailyChallenge;
        await tester.pumpWidget(
          _wrap(
            GameplayScreen(
              key: ValueKey(mode),
              store: store,
              config: MatchConfig(
                matchId: mode.name,
                mode: mode,
                maxOvers: 1,
                maxWickets: mode == GameMode.endlessBatting ? 1 : 2,
                seed: 5,
                playerTeam: TeamsData.all.first,
                opponentTeam: TeamsData.all[1],
                difficulty: Difficulty.rookie,
                playerBatsFirst: !chasing,
                presetTarget: chasing ? 12 : null,
                presetBalls: chasing ? 5 : null,
                isEndless:
                    mode == GameMode.endlessBatting ||
                    mode == GameMode.practice,
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 16));
        expect(find.text('READY TO BAT'), findsOneWidget, reason: mode.name);
        expect(tester.takeException(), isNull, reason: mode.name);
      }
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      expect(find.text('RESUME'), findsOneWidget);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(find.text('RESUME'), findsOneWidget);
      await tester.tap(find.text('RESUME'));
      await tester.pump();
      expect(find.text('READY TO BAT'), findsOneWidget);
      expect(find.text('RESUME'), findsNothing);
      await tester.pumpWidget(const SizedBox());
      store.dispose();
    },
  );

  test('Stadium Edition theme uses charcoal-forest and lime tokens', () {
    final t = CMTheme.build();
    expect(t.scaffoldBackgroundColor, const Color(0xFF101411));
    expect(t.colorScheme.primary, const Color(0xFFC6F64E));
    expect(t.colorScheme.surface, const Color(0xFF202923));
    expect(t.colorScheme.onSurface, const Color(0xFFF3F1E7));
  });

  test(
    'New profiles default to Rookie difficulty with timing assist on',
    () async {
      final store = GameStore();
      await store.init();
      expect(store.snapshot.settings.defaultDifficulty, Difficulty.rookie);
      expect(store.snapshot.settings.timingAssist, isTrue);
    },
  );

  testWidgets('AppShell switches cleanly across all 4 bottom destinations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(AppShell(store: store)));
    await tester.pump();

    expect(find.text('Lobby'), findsOneWidget);
    expect(find.text('Play'), findsOneWidget);
    expect(find.text('Career'), findsOneWidget);
    expect(find.text('Locker'), findsOneWidget);
    expect(find.text('QUICK PLAY'), findsOneWidget);

    await tester.tap(find.text('Play'));
    await tester.pump();
    expect(find.text('PLAY'), findsOneWidget);
    expect(find.text('Quick Match'), findsOneWidget);

    await tester.tap(find.text('Career'));
    await tester.pump();
    expect(find.text('JOURNEY'), findsOneWidget);
    expect(find.text('SKILLS'), findsOneWidget);

    await tester.tap(find.text('Locker'));
    await tester.pump();
    expect(find.text('Bats'), findsOneWidget);
    expect(find.text('Jerseys'), findsOneWidget);
    expect(find.text('Stadiums'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'MainMenuScreen renders PLAY YOUR WAY and identity sheet cleanly',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = GameStore();
      await store.init();
      await tester.pumpWidget(_wrap(MainMenuScreen(store: store)));
      await tester.pump();

      expect(find.text('QUICK PLAY'), findsOneWidget);
      expect(find.text("TODAY'S CHALLENGE"), findsOneWidget);
      expect(find.textContaining('deterministic'), findsNothing);
      expect(find.textContaining('seeded'), findsNothing);

      await tester.tap(find.text('Player 1'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Records & Stats'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('ModeSelectScreen shows all 9 modes cleanly on 360px phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(ModeSelectScreen(store: store)));
    await tester.pump();

    for (final mode in GameMode.values) {
      await tester.scrollUntilVisible(
        find.text(mode.label),
        180,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(mode.label), findsOneWidget);
    }
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'MatchConfigScreen renders VS setup, swipeable stadium and drawer',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = GameStore();
      await store.init();
      await tester.pumpWidget(
        _wrap(MatchConfigScreen(store: store, mode: GameMode.quickMatch)),
      );
      await tester.pump();

      expect(find.text('VS'), findsOneWidget);
      expect(find.text('STADIUM'), findsOneWidget);
      expect(find.text('START MATCH'), findsOneWidget);

      await tester.tap(find.text('Advanced conditions'));
      await tester.pumpAndSettle();
      expect(find.text('Full Match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CareerScreen displays avatar, journey and skills on 320px width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = GameStore();
      await store.init();
      await tester.pumpWidget(_wrap(CareerScreen(store: store)));
      await tester.pump();
      expect(find.text('CAREER'), findsOneWidget);
      expect(find.text('PLAY CAREER MATCH'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('CosmeticsScreen showroom switches Bats, Jerseys and Stadiums', (
    tester,
  ) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(CosmeticsScreen(store: store)));
    await tester.pump();
    expect(find.text('LOCKER'), findsOneWidget);
    expect(find.text('Classic Willow'), findsOneWidget);

    await tester.tap(find.text('Jerseys'));
    await tester.pump();
    expect(find.text('Team Official'), findsOneWidget);

    await tester.tap(find.text('Stadiums'));
    await tester.pump();
    expect(find.text('Day Stadium'), findsOneWidget);
    expect(find.text('Night'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('TournamentScreen enters cup and builds standings table', (
    tester,
  ) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(TournamentScreen(store: store)));
    await tester.pump();
    expect(find.text('LIFT THE TROPHY'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('ENTER TOURNAMENT'),
      140,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('ENTER TOURNAMENT'));
    await tester.pump();
    expect(find.text('GROUP A'), findsOneWidget);
    expect(find.text('GROUP B'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AchievementsScreen renders medals cleanly', (tester) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(AchievementsScreen(store: store)));
    await tester.pump();
    expect(find.text('MEDALS (0/28)'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DailyChallengeScreen renders challenge and share button', (
    tester,
  ) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(DailyChallengeScreen(store: store)));
    await tester.pump();
    expect(find.text('DAILY CHALLENGE'), findsOneWidget);
    expect(find.text('SHARE CHALLENGE'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ProfilesScreen renders cleanly on 320px width', (tester) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(ProfilesScreen(store: store)));
    await tester.pump();
    expect(find.text('MATCHES'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsScreen toggles timing assist and ambience', (
    tester,
  ) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(SettingsScreen(store: store)));
    await tester.pump();

    await tester.tap(find.text('Timing assist'));
    await tester.pump();
    expect(store.snapshot.settings.timingAssist, isFalse);

    await tester.tap(find.text('Stadium ambience'));
    await tester.pump();
    expect(store.snapshot.settings.ambienceEnabled, isFalse);
  });

  testWidgets('TutorialScreen renders playable pitch drill controls', (
    tester,
  ) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(
      _wrap(TutorialScreen(store: store, isFirstLaunch: true)),
    );
    await tester.pump();
    expect(find.textContaining('PRACTICE DRILL'), findsOneWidget);
    expect(find.text('DRIVE'), findsOneWidget);
    expect(find.text('LOFT SIX'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
