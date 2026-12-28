import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:cricketmania/core/data/teams_data.dart';
import 'package:cricketmania/core/enums.dart';
import 'package:cricketmania/core/gameplay/bowling_engine.dart';
import 'package:cricketmania/game/cricket_game.dart';
import 'package:flame/components.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('compare CPU update and draw recording on the same headless engine', () async {
    final game = CricketGame();
    game.onGameResize(Vector2(390, 844));
    await game.onLoad();
    await Future<void>.delayed(const Duration(milliseconds: 250));
    final rng = Random(390);
    final batter = TeamsData.all.first.players.first;
    final bowler = TeamsData.all[1].players[5];
    final plan = BowlingEngine.createDelivery(
      type: DeliveryType.goodLength,
      targetX: 0.2,
      targetY: 0.68,
      bowler: bowler,
      difficulty: Difficulty.rookie,
      pitch: PitchType.batting,
      careerBowlingBonus: 0,
      rng: rng,
      allowExtras: false,
    );
    final ticks = <int>[];
    final clock = Stopwatch();
    for (var i = 0; i < 900; i++) {
      if (game.phase == BallPhase.idle) {
        game.startBattingDelivery(
          plan: plan,
          batter: batter,
          bowler: bowler,
          difficulty: Difficulty.rookie,
          isFreeHit: false,
          careerBattingBonus: 0,
          careerPowerBonus: 0,
          rng: rng,
        );
      }
      if (game.phase == BallPhase.ballInFlight &&
          game.phaseTime / game.flightDuration >= 0.88) {
        game.triggerShot(ShotType.lofted, ShotDirection.cover);
      }
      clock
        ..reset()
        ..start();
      game.update(1 / 60);
      final recorder = PictureRecorder();
      game.render(Canvas(recorder));
      recorder.endRecording().dispose();
      clock.stop();
      if (i >= 180) ticks.add(clock.elapsedMicroseconds);
    }
    ticks.sort();
    String ms(double percentile) =>
        (ticks[(ticks.length * percentile).floor()] / 1000).toStringAsFixed(3);
    // The clock measures CPU work. No GPU raster or display timing is sampled.
    stdout.writeln(
      'Headless draw recording: ${ticks.length} frames, p50 ${ms(0.50)} ms, p95 ${ms(0.95)} ms',
    );
    game.onRemove();
  });
}
