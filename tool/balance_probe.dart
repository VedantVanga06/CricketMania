import 'dart:io';
import 'dart:math';

import 'package:cricketmania/core/data/teams_data.dart';
import 'package:cricketmania/core/enums.dart';
import 'package:cricketmania/core/gameplay/ai_opponent.dart';
import 'package:cricketmania/core/gameplay/batting_engine.dart';

void main() {
  const count = 1200;
  final batter = TeamsData.all[0].players.first;
  final bowler = TeamsData.all[1].players[5];
  stdout.writeln(
    'difficulty,taps,runs_per_ball,wickets_pct,fours,sixes,perfect_pct',
  );
  for (final difficulty in Difficulty.values) {
    for (final (label, spread) in [('steady', 0.12), ('late', 0.42)]) {
      final deliveries = Random(2601);
      final timing = Random(2602);
      final contact = Random(2603);
      var runs = 0;
      var wickets = 0;
      var fours = 0;
      var sixes = 0;
      var perfect = 0;
      for (var i = 0; i < count; i++) {
        final delivery = AiOpponent.planAiDelivery(
          bowler: bowler,
          difficulty: difficulty,
          pitch: PitchType.balanced,
          ballsRemaining: 6,
          allowExtras: false,
          rng: deliveries,
        );
        final rating = BattingEngine.classifyTiming(
          deltaSeconds: timing.nextDouble() * spread,
          difficulty: difficulty,
        );
        final outcome = BattingEngine.resolveShot(
          delivery: delivery,
          shotType: ShotType.values[i % 3],
          direction: ShotDirection.values[i % ShotDirection.values.length],
          timing: rating,
          batter: batter,
          bowler: bowler,
          difficulty: difficulty,
          pitch: PitchType.balanced,
          isFreeHit: false,
          careerBattingBonus: 0,
          careerPowerBonus: 0,
          rng: contact,
        );
        runs += outcome.runsOffBat;
        if (outcome.isWicket) wickets++;
        if (outcome.isFour) fours++;
        if (outcome.isSix) sixes++;
        if (rating == TimingRating.perfect) perfect++;
      }
      stdout.writeln(
        [
          difficulty.name,
          label,
          (runs / count).toStringAsFixed(2),
          (100 * wickets / count).toStringAsFixed(1),
          fours,
          sixes,
          (100 * perfect / count).toStringAsFixed(1),
        ].join(','),
      );
    }
  }
}
