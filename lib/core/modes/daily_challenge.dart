import 'dart:math';

import '../data/teams_data.dart';
import '../enums.dart';
import '../models.dart';

class DailyChallengeGenerator {
  static String todayKey([DateTime? now]) {
    final d = now ?? DateTime.now();
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '${d.year}-$m-$day';
  }

  /// Deterministic daily challenge seeded by YYYY-MM-DD local calendar date.
  static MatchConfig forDate(DateTime date) {
    final key = todayKey(date);
    final seed = date.year * 10000 + date.month * 100 + date.day;
    final rng = Random(seed);

    final playerTeam = TeamsData.all[rng.nextInt(TeamsData.all.length)];
    var oppTeam = TeamsData.all[rng.nextInt(TeamsData.all.length)];
    if (oppTeam.id == playerTeam.id) {
      oppTeam = TeamsData
          .all[(TeamsData.all.indexOf(playerTeam) + 1) % TeamsData.all.length];
    }

    final ballsOptions = [6, 12, 18];
    final balls = ballsOptions[rng.nextInt(ballsOptions.length)];
    final overs = balls ~/ 6;
    final targetPerOver = 9 + rng.nextInt(7); // 9..15 RPO
    final target = overs * targetPerOver + rng.nextInt(4);
    final wickets = 2 + rng.nextInt(4); // 2..5
    final diff = Difficulty.values[rng.nextInt(Difficulty.values.length)];
    final pitch = PitchType.values[rng.nextInt(PitchType.values.length)];
    final stadium =
        StadiumTheme.values[rng.nextInt(StadiumTheme.values.length)];

    return MatchConfig(
      matchId: 'daily_$key',
      mode: GameMode.dailyChallenge,
      playerTeam: playerTeam,
      opponentTeam: oppTeam,
      maxOvers: overs,
      maxWickets: wickets,
      difficulty: diff,
      format: MatchFormat.battingOnly,
      pitch: pitch,
      stadium: stadium,
      playerBatsFirst: false,
      presetTarget: target,
      presetBalls: balls,
      seed: seed,
      dailyDateKey: key,
      titleOverride: 'Daily Challenge • $key',
    );
  }
}
