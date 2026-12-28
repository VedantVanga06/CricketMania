import 'dart:io';
import 'dart:ui' as ui;

import 'package:cricketmania/app/theme.dart';
import 'package:cricketmania/core/data/teams_data.dart';
import 'package:cricketmania/core/enums.dart';
import 'package:cricketmania/core/models.dart';
import 'package:cricketmania/game/cricket_game.dart';
import 'package:cricketmania/screens/app_shell.dart';
import 'package:cricketmania/screens/career_screen.dart';
import 'package:cricketmania/screens/cosmetics_screen.dart';
import 'package:cricketmania/screens/gameplay_screen.dart';
import 'package:cricketmania/screens/match_config_screen.dart';
import 'package:cricketmania/screens/mode_select_screen.dart';
import 'package:cricketmania/screens/tournament_screen.dart';
import 'package:cricketmania/services/game_store.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const output = String.fromEnvironment(
    'CAPTURE_DIR',
    defaultValue: 'build/visual-qa',
  );

  setUpAll(() async {
    for (final (family, file) in [
      ('Barlow', 'Barlow-Regular.ttf'),
      ('BarlowCondensed', 'BarlowCondensed-ExtraBold.ttf'),
    ]) {
      final bytes = await File('assets/fonts/$file').readAsBytes();
      await (FontLoader(
        family,
      )..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
    final iconFont = File(
      '${Platform.environment['FLUTTER_ROOT'] ?? 'C:/src/flutter'}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    );
    if (await iconFont.exists()) {
      await (FontLoader('MaterialIcons')..addFont(
            Future.value(ByteData.sublistView(await iconFont.readAsBytes())),
          ))
          .load();
    }
    await Directory(output).create(recursive: true);
  });

  testWidgets('Capture real Flutter screens and a completed delivery', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    SharedPreferences.setMockInitialValues({});
    final store = GameStore();
    await store.init();
    await store.updateSettings((s) {
      s.sfxEnabled = false;
      s.ambienceEnabled = false;
      s.hapticsEnabled = false;
    });
    final key = GlobalKey();

    Future<void> screen(Widget child) async {
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: MaterialApp(
            key: ObjectKey(child),
            debugShowCheckedModeBanner: false,
            theme: CMTheme.build(),
            home: child,
          ),
        ),
      );
      await tester.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 90));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 20));
    }

    Future<void> shot(String name) async {
      await tester.pump();
      expect(tester.takeException(), isNull);
      await tester.runAsync(() async {
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage();
        try {
          final bytes = (await image.toByteData(
            format: ui.ImageByteFormat.png,
          ))!;
          await File('$output/$name.png')
              .writeAsBytes(bytes.buffer.asUint8List());
        } finally {
          image.dispose();
        }
      });
    }

    Future<void> framesUntil(
      bool Function() predicate, {
      int limit = 220,
    }) async {
      for (var i = 0; i < limit && !predicate(); i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(predicate(), isTrue);
    }

    await screen(AppShell(store: store));
    await shot('01-lobby');
    await screen(ModeSelectScreen(store: store));
    await shot('02-play');
    await screen(MatchConfigScreen(store: store, mode: GameMode.quickMatch));
    await shot('03-setup');
    await screen(CareerScreen(store: store));
    await shot('04-career');
    await screen(CosmeticsScreen(store: store));
    await shot('05-locker');
    await store.startNewTournament(
      TeamsData.all.first.id,
      Difficulty.rookie,
      1,
    );
    await screen(TournamentScreen(store: store));
    await shot('06-tournament');

    MatchConfig config({
      bool bowling = false,
      StadiumTheme stadium = StadiumTheme.nightStadium,
    }) => MatchConfig(
      matchId: bowling ? 'visual_bowl' : 'visual_bat',
      mode: GameMode.quickMatch,
      playerTeam: TeamsData.all[0],
      opponentTeam: TeamsData.all[2],
      maxOvers: 1,
      maxWickets: 2,
      playerBatsFirst: false,
      format: bowling ? MatchFormat.fullMatch : MatchFormat.battingOnly,
      pitch: PitchType.batting,
      stadium: stadium,
      presetTarget: bowling ? null : 1,
      seed: 2026,
      difficulty: Difficulty.rookie,
    );
    CricketGame game() =>
        tester
                .widget<GameWidget>(
                  find.byWidgetPredicate((w) => w is GameWidget),
                )
                .game
            as CricketGame;

    await screen(
      GameplayScreen(
        key: const ValueKey('bat'),
        store: store,
        config: config(),
      ),
    );
    await tester.tap(find.text('READY TO BAT'));
    final batting = game();
    await framesUntil(
      () => batting.phase == BallPhase.runUp && batting.phaseTime >= 0.23,
    );
    await shot('07-run-up');
    await framesUntil(
      () =>
          batting.phase == BallPhase.ballInFlight && batting.phaseTime >= 0.03,
    );
    await shot('08-release');
    await framesUntil(() => batting.phaseTime / batting.flightDuration >= 0.77);
    await shot('09-batting');
    await framesUntil(() => batting.phaseTime / batting.flightDuration >= 0.88);
    await tester.tap(find.text('LOFT'));
    await framesUntil(() => batting.phase == BallPhase.postHit);
    await shot('10-contact');
    await framesUntil(
      () =>
          find.text('SIX').evaluate().isNotEmpty ||
          find.text('FOUR').evaluate().isNotEmpty,
    );
    await shot('11-boundary');
    await framesUntil(() => find.text('SCORECARD').evaluate().isNotEmpty);
    await tester.pump(const Duration(milliseconds: 400));
    await shot('12-result');

    await screen(
      GameplayScreen(
        key: const ValueKey('bowl'),
        store: store,
        config: config(bowling: true),
      ),
    );
    await shot('13-bowling');
    final bowlButton = find.text('START RUN-UP');
    if (bowlButton.evaluate().isNotEmpty) {
      await tester.tap(bowlButton);
      await framesUntil(() => game().phaseTime >= 0.75);
      await shot('14-bowling-release');
      await tester.tap(find.text('RELEASE'));
      await framesUntil(() => game().phase == BallPhase.ballInFlight);
      await shot('15-bowling-flight');
    }
    for (final (stadium, name) in [
      (StadiumTheme.dayStadium, '16-day-stadium'),
      (StadiumTheme.localGround, '17-local-ground'),
    ]) {
      await screen(
        GameplayScreen(
          key: ValueKey(stadium),
          store: store,
          config: config(stadium: stadium),
        ),
      );
      await tester.tap(find.text('READY TO BAT'));
      await framesUntil(() => game().phase == BallPhase.ballInFlight);
      await shot(name);
    }
    await tester.pumpWidget(const SizedBox());
    store.dispose();
  });
}
