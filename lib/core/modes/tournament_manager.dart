import 'dart:math';

import '../data/teams_data.dart';
import '../enums.dart';
import '../gameplay/ai_opponent.dart';
import '../models.dart';

class TournamentManager {
  /// Generates an 8-team tournament: 2 groups of 4 (12 league matches) + 2 semifinals + 1 final.
  static TournamentState createNew({
    required String playerTeamId,
    required Difficulty difficulty,
    required int overs,
  }) {
    final ids = TeamsData.all.map((t) => t.id).toList();
    // Ensure player team is in Group A
    ids.remove(playerTeamId);
    final ordered = [playerTeamId, ...ids];
    final groupA = ordered.sublist(0, 4);
    final groupB = ordered.sublist(4, 8);

    final fixtures = <TournamentFixture>[];
    for (var i = 0; i < groupA.length; i++) {
      for (var j = i + 1; j < groupA.length; j++) {
        fixtures.add(
          TournamentFixture(
            teamAId: groupA[i],
            teamBId: groupA[j],
            stage: 'Group A',
          ),
        );
      }
    }
    for (var i = 0; i < groupB.length; i++) {
      for (var j = i + 1; j < groupB.length; j++) {
        fixtures.add(
          TournamentFixture(
            teamAId: groupB[i],
            teamBId: groupB[j],
            stage: 'Group B',
          ),
        );
      }
    }

    return TournamentState(
      playerTeamId: playerTeamId,
      difficulty: difficulty,
      overs: overs,
      fixtures: fixtures,
    );
  }

  static List<StandingRow> calculateStandings(
    TournamentState state, {
    String? groupFilter,
  }) {
    final map = <String, StandingRow>{};
    for (final f in state.fixtures) {
      if (groupFilter != null && f.stage != groupFilter) continue;
      if (!f.stage.startsWith('Group')) continue;
      map.putIfAbsent(f.teamAId, () => StandingRow(f.teamAId));
      map.putIfAbsent(f.teamBId, () => StandingRow(f.teamBId));
      if (!f.played) continue;

      final a = map[f.teamAId]!;
      final b = map[f.teamBId]!;
      final ballsA = f.wicketsA == 10 ? state.overs * 6 : f.ballsA;
      final ballsB = f.wicketsB == 10 ? state.overs * 6 : f.ballsB;
      a.played++;
      b.played++;
      a.runsFor += f.scoreA ?? 0;
      a.ballsFaced += max(1, ballsA ?? state.overs * 6);
      a.runsAgainst += f.scoreB ?? 0;
      a.ballsBowled += max(1, ballsB ?? state.overs * 6);

      b.runsFor += f.scoreB ?? 0;
      b.ballsFaced += max(1, ballsB ?? state.overs * 6);
      b.runsAgainst += f.scoreA ?? 0;
      b.ballsBowled += max(1, ballsA ?? state.overs * 6);

      if (f.scoreA != f.scoreB && f.winnerId == f.teamAId) {
        a.won++;
        a.points += 2;
        b.lost++;
      } else if (f.scoreA != f.scoreB && f.winnerId == f.teamBId) {
        b.won++;
        b.points += 2;
        a.lost++;
      } else {
        a.tied++;
        b.tied++;
        a.points += 1;
        b.points += 1;
      }
    }

    final rows = map.values.toList();
    rows.sort((x, y) {
      final ptsCmp = y.points.compareTo(x.points);
      if (ptsCmp != 0) return ptsCmp;
      return y.netRunRate.compareTo(x.netRunRate);
    });
    return rows;
  }

  /// Simulates all pending AI-vs-AI fixtures in the current stage and advances knockouts when ready.
  static void simulatePendingAiFixtures(TournamentState state, Random rng) {
    for (final f in state.fixtures) {
      if (f.played) continue;
      if (f.teamAId == state.playerTeamId || f.teamBId == state.playerTeamId) {
        continue;
      }
      _simulateFixture(f, state.overs, state.difficulty, rng);
    }
    advanceStageIfReady(state, rng);
  }

  static void recordMatchResult(
    TournamentState state,
    int fixtureIndex,
    MatchResultSummary result,
    Random rng,
  ) {
    if (fixtureIndex < 0 || fixtureIndex >= state.fixtures.length) return;
    final f = state.fixtures[fixtureIndex];
    if (f.played ||
        (f.teamAId != state.playerTeamId && f.teamBId != state.playerTeamId)) {
      return;
    }
    f.played = true;
    final isPlayerA = f.teamAId == state.playerTeamId;
    f.scoreA = isPlayerA ? result.playerScore : result.opponentScore;
    f.wicketsA = isPlayerA ? result.playerWickets : result.opponentWickets;
    f.ballsA = _oversToBalls(
      isPlayerA ? result.playerOvers : result.opponentOvers,
    );
    f.scoreB = isPlayerA ? result.opponentScore : result.playerScore;
    f.wicketsB = isPlayerA ? result.opponentWickets : result.playerWickets;
    f.ballsB = _oversToBalls(
      isPlayerA ? result.opponentOvers : result.playerOvers,
    );
    if (result.playerWon) {
      f.winnerId = state.playerTeamId;
    } else if (result.isTie) {
      f.winnerId = _tieWinner(f);
    } else {
      f.winnerId = isPlayerA ? f.teamBId : f.teamAId;
    }

    simulatePendingAiFixtures(state, rng);
  }

  static void advanceStageIfReady(TournamentState state, Random rng) {
    final leagueFixtures = state.fixtures
        .where((f) => f.stage.startsWith('Group'))
        .toList();
    final semisExist = state.fixtures.any(
      (f) => f.stage.startsWith('Semi-Final'),
    );
    if (!semisExist && leagueFixtures.every((f) => f.played)) {
      final groupA = calculateStandings(state, groupFilter: 'Group A');
      final groupB = calculateStandings(state, groupFilter: 'Group B');
      if (groupA.length >= 2 && groupB.length >= 2) {
        state.fixtures.add(
          TournamentFixture(
            teamAId: groupA[0].teamId,
            teamBId: groupB[1].teamId,
            stage: 'Semi-Final 1',
          ),
        );
        state.fixtures.add(
          TournamentFixture(
            teamAId: groupB[0].teamId,
            teamBId: groupA[1].teamId,
            stage: 'Semi-Final 2',
          ),
        );
      }
      // Sim if player didn't qualify for one or both semis
      for (final f in state.fixtures.where(
        (f) => f.stage.startsWith('Semi-Final') && !f.played,
      )) {
        if (f.teamAId != state.playerTeamId &&
            f.teamBId != state.playerTeamId) {
          _simulateFixture(f, state.overs, state.difficulty, rng);
        }
      }
    }

    final semis = state.fixtures
        .where((f) => f.stage.startsWith('Semi-Final'))
        .toList();
    final finalExists = state.fixtures.any((f) => f.stage == 'Final');
    if (semis.length == 2 && !finalExists && semis.every((f) => f.played)) {
      final w1 = semis[0].winnerId ?? semis[0].teamAId;
      final w2 = semis[1].winnerId ?? semis[1].teamAId;
      final finalFix = TournamentFixture(
        teamAId: w1,
        teamBId: w2,
        stage: 'Final',
      );
      state.fixtures.add(finalFix);
      if (finalFix.teamAId != state.playerTeamId &&
          finalFix.teamBId != state.playerTeamId) {
        _simulateFixture(finalFix, state.overs, state.difficulty, rng);
      }
    }

    final finalMatches = state.fixtures
        .where((f) => f.stage == 'Final')
        .toList();
    if (finalMatches.isNotEmpty && finalMatches.first.played) {
      state.completed = true;
      state.championTeamId = finalMatches.first.winnerId;
    }
  }

  static int? nextPlayerFixtureIndex(TournamentState state) {
    for (var i = 0; i < state.fixtures.length; i++) {
      final f = state.fixtures[i];
      if (!f.played &&
          (f.teamAId == state.playerTeamId ||
              f.teamBId == state.playerTeamId)) {
        return i;
      }
    }
    return null;
  }

  static void _simulateFixture(
    TournamentFixture f,
    int overs,
    Difficulty difficulty,
    Random rng,
  ) {
    final teamA = TeamsData.byId(f.teamAId);
    final teamB = TeamsData.byId(f.teamBId);
    final inn1 = AiOpponent.simulateInnings(
      battingTeam: teamA,
      bowlingTeam: teamB,
      maxOvers: overs,
      maxWickets: 10,
      difficulty: difficulty,
      pitch: PitchType.balanced,
      rng: rng,
    );
    final inn2 = AiOpponent.simulateInnings(
      battingTeam: teamB,
      bowlingTeam: teamA,
      maxOvers: overs,
      maxWickets: 10,
      difficulty: difficulty,
      pitch: PitchType.balanced,
      targetRuns: inn1.totalRuns + 1,
      rng: rng,
    );
    f.played = true;
    f.scoreA = inn1.totalRuns;
    f.wicketsA = inn1.wickets;
    f.ballsA = inn1.legalBalls;
    f.scoreB = inn2.totalRuns;
    f.wicketsB = inn2.wickets;
    f.ballsB = inn2.legalBalls;
    f.winnerId = inn1.totalRuns == inn2.totalRuns
        ? _tieWinner(f)
        : inn1.totalRuns > inn2.totalRuns
        ? f.teamAId
        : f.teamBId;
  }

  static String? _tieWinner(TournamentFixture f) {
    if (f.stage.startsWith('Group')) return null;
    return (f.wicketsA ?? 0) <= (f.wicketsB ?? 0) ? f.teamAId : f.teamBId;
  }

  static int _oversToBalls(String overs) {
    final parts = overs.split('.');
    if (parts.length != 2) return 6;
    return (int.tryParse(parts[0]) ?? 0) * 6 + (int.tryParse(parts[1]) ?? 0);
  }
}
