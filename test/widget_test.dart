import 'package:cricketmania/app/theme.dart';
import 'package:cricketmania/core/enums.dart';
import 'package:cricketmania/screens/achievements_screen.dart';
import 'package:cricketmania/screens/app_shell.dart';
import 'package:cricketmania/screens/career_screen.dart';
import 'package:cricketmania/screens/cosmetics_screen.dart';
import 'package:cricketmania/screens/daily_challenge_screen.dart';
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

  testWidgets('AppShell switches cleanly across all 5 bottom tabs', (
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

    expect(find.text('PLAY MATCH'), findsOneWidget);
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('PLAY'), findsWidgets);
    expect(find.text('CAREER'), findsOneWidget);
    expect(find.text('LOCKER'), findsOneWidget);
    expect(find.text('PROFILE'), findsOneWidget);

    await tester.tap(find.text('CAREER'));
    await tester.pump();
    expect(find.text('PLAYER UPGRADES'), findsOneWidget);

    await tester.tap(find.text('LOCKER'));
    await tester.pump();
    expect(find.text('BATS'), findsOneWidget);
    expect(find.text('JERSEYS'), findsOneWidget);

    await tester.tap(find.text('PROFILE'));
    await tester.pump();
    expect(find.text('PLAYER PROFILES'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'MainMenuScreen renders V2 hero wordmark and key CTAs without jargon',
    (tester) async {
      tester.view.physicalSize = const Size(360, 740);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = GameStore();
      await store.init();
      await tester.pumpWidget(_wrap(MainMenuScreen(store: store)));
      await tester.pump();

      expect(find.text('CRICKET'), findsWidgets);
      expect(find.text('MANIA'), findsOneWidget);
      expect(find.text('PLAY MATCH'), findsOneWidget);
      expect(find.text('DAILY CHALLENGE'), findsOneWidget);
      expect(find.textContaining('deterministic'), findsNothing);
      expect(find.textContaining('seeded'), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'ModeSelectScreen displays all 9 modes cleanly on narrow 360px phone',
    (tester) async {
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
          find.text(mode.label.toUpperCase()),
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text(mode.label.toUpperCase()), findsOneWidget);
      }
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'MatchConfigScreen displays VS crests, stadium previews and advanced drawer',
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
      expect(find.text('Day Stadium'), findsOneWidget);
      expect(find.text('Night Arena'), findsOneWidget);
      expect(find.text('Local Ground'), findsOneWidget);
      expect(find.text('START MATCH'), findsOneWidget);

      await tester.tap(find.text('ADVANCED CONDITIONS'));
      await tester.pumpAndSettle();
      expect(find.text('Full Match'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CareerScreen displays rank showcase and skills without overflow',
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
      expect(find.text('PLAYED'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CosmeticsScreen (Locker) renders bats, jerseys, and stadium themes',
    (tester) async {
      final store = GameStore();
      await store.init();
      await tester.pumpWidget(_wrap(CosmeticsScreen(store: store)));
      await tester.pump();
      expect(find.text('LOCKER'), findsOneWidget);
      expect(find.text('Classic Willow'), findsOneWidget);
      expect(find.text('EQUIPPED'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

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

  testWidgets('AchievementsScreen renders custom ribbon medals', (
    tester,
  ) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(AchievementsScreen(store: store)));
    await tester.pump();
    expect(find.text('MEDALS (0/28)'), findsOneWidget);
    expect(find.text('First Step'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('DailyChallengeScreen displays today target and share action', (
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

  testWidgets(
    'ProfilesScreen renders MATCHES pill without clipping on 320px width',
    (tester) async {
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
    },
  );

  testWidgets('SettingsScreen persists ambience and reduced motion toggles', (
    tester,
  ) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(SettingsScreen(store: store)));
    await tester.pump();

    expect(find.text('Stadium Ambience'), findsOneWidget);
    await tester.tap(find.text('Stadium Ambience'));
    await tester.pump();
    expect(store.snapshot.settings.ambienceEnabled, isFalse);

    await tester.tap(find.text('Reduced Motion'));
    await tester.pump();
    expect(store.snapshot.settings.reducedMotion, isTrue);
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
    expect(find.text('SKIP'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
