import 'dart:math';

import 'package:flutter/foundation.dart';

import '../core/data/achievements_data.dart';
import '../core/data/cosmetics_data.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../core/modes/career_manager.dart';
import '../core/modes/daily_challenge.dart';
import '../core/modes/tournament_manager.dart';
import 'audio_service.dart';
import 'persistence_service.dart';

class GameStore extends ChangeNotifier {
  final PersistenceService _persistence;
  final AudioService audio;
  SaveSnapshot snapshot;
  bool loaded = false;

  GameStore({
    PersistenceService? persistence,
    AudioService? audioService,
    SaveSnapshot? initialSnapshot,
  }) : _persistence = persistence ?? PersistenceService(),
       audio = audioService ?? AudioService(),
       snapshot = initialSnapshot ?? SaveSnapshot();

  Future<void> init() async {
    snapshot = await _persistence.load();
    audio.configure(
      sfx: snapshot.settings.sfxEnabled,
      haptics: snapshot.settings.hapticsEnabled,
      ambience: snapshot.settings.ambienceEnabled,
    );
    loaded = true;
    notifyListeners();
  }

  PlayerProfile get activeProfile {
    return snapshot.profiles.firstWhere(
      (p) => p.id == snapshot.activeProfileId,
      orElse: () => snapshot.profiles.first,
    );
  }

  TeamData get favoriteTeam => TeamsData.byId(activeProfile.favoriteTeamId);

  Future<void> save() async {
    audio.configure(
      sfx: snapshot.settings.sfxEnabled,
      haptics: snapshot.settings.hapticsEnabled,
      ambience: snapshot.settings.ambienceEnabled,
    );
    await _persistence.save(snapshot);
    notifyListeners();
  }

  Future<void> updateSettings(void Function(SettingsState s) mutate) async {
    mutate(snapshot.settings);
    await save();
  }

  Future<void> completeTutorial() async {
    snapshot.tutorialCompleted = true;
    await save();
  }

  Future<void> addProfile(String name, String teamId) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;
    final id = 'p_${DateTime.now().millisecondsSinceEpoch}';
    snapshot.profiles.add(
      PlayerProfile(id: id, name: trimmed, favoriteTeamId: teamId),
    );
    snapshot.activeProfileId = id;
    await save();
  }

  Future<void> switchProfile(String id) async {
    if (!snapshot.profiles.any((p) => p.id == id)) return;
    snapshot.activeProfileId = id;
    await save();
  }

  Future<void> deleteProfile(String id) async {
    if (snapshot.profiles.length <= 1) return;
    snapshot.profiles.removeWhere((p) => p.id == id);
    if (snapshot.activeProfileId == id) {
      snapshot.activeProfileId = snapshot.profiles.first.id;
    }
    await save();
  }

  Future<void> equipBat(String id) async {
    final item = CosmeticsData.byId(id);
    if (item.id != id ||
        item.type != CosmeticType.bat ||
        item.requiredXp > snapshot.career.xp) {
      return;
    }
    snapshot.equippedBatId = id;
    await save();
  }

  Future<void> equipJersey(String id) async {
    final item = CosmeticsData.byId(id);
    if (item.id != id ||
        item.type != CosmeticType.jersey ||
        item.requiredXp > snapshot.career.xp) {
      return;
    }
    snapshot.equippedJerseyId = id;
    await save();
  }

  Future<void> upgradeCareerSkill(String skill) async {
    final changed = switch (skill) {
      'batting' => CareerManager.upgradeBatting(snapshot.career),
      'power' => CareerManager.upgradePower(snapshot.career),
      'bowling' => CareerManager.upgradeBowling(snapshot.career),
      _ => false,
    };
    if (changed) await save();
  }

  Future<void> startNewTournament(
    String teamId,
    Difficulty difficulty,
    int overs,
  ) async {
    snapshot.activeTournament = TournamentManager.createNew(
      playerTeamId: teamId,
      difficulty: difficulty,
      overs: overs,
    );
    await save();
  }

  Future<void> abandonTournament() async {
    snapshot.activeTournament = null;
    await save();
  }

  /// Processes a finished match result idempotently (prevents duplicate rewards).
  /// Returns list of newly unlocked achievement IDs.
  Future<List<String>> recordMatchResult(
    MatchResultSummary result, {
    int maxConsecutiveSixes = 0,
    int? ballsToFifty,
    int? ballsToCentury,
    int endlessBallsFaced = 0,
  }) async {
    if (result.mode == GameMode.practice) return const [];
    if (result.mode == GameMode.tournament) {
      final tournament = snapshot.activeTournament;
      final index = result.tournamentFixtureIndex;
      if (tournament == null ||
          index == null ||
          index < 0 ||
          index >= tournament.fixtures.length ||
          tournament.fixtures[index].played) {
        return const [];
      }
    }
    if (snapshot.processedMatchIds.contains(result.matchId)) {
      return const [];
    }
    snapshot.processedMatchIds.add(result.matchId);

    final stats = snapshot.stats;
    final profile = activeProfile;

    stats.totalMatches += 1;
    profile.matchesPlayed += 1;
    stats.totalRuns += result.playerScore;
    stats.totalFours += result.playerFours;
    stats.totalSixes += result.playerSixes;
    stats.totalWickets += result.bestBowlerWickets;

    if (result.highestIndividualScore > stats.highestInnings) {
      stats.highestInnings = result.highestIndividualScore;
    }
    if (maxConsecutiveSixes > stats.maxConsecutiveSixes) {
      stats.maxConsecutiveSixes = maxConsecutiveSixes;
    }
    if (ballsToFifty != null &&
        (stats.fastestFiftyBalls == 0 ||
            ballsToFifty < stats.fastestFiftyBalls)) {
      stats.fastestFiftyBalls = ballsToFifty;
    }
    if (ballsToCentury != null &&
        (stats.fastestCenturyBalls == 0 ||
            ballsToCentury < stats.fastestCenturyBalls)) {
      stats.fastestCenturyBalls = ballsToCentury;
    }
    if (result.bestBowlerWickets > stats.bestBowlingWickets ||
        (result.bestBowlerWickets == stats.bestBowlingWickets &&
            result.bestBowlerWickets > 0 &&
            result.bestBowlerRuns < stats.bestBowlingRuns)) {
      stats.bestBowlingWickets = result.bestBowlerWickets;
      stats.bestBowlingRuns = result.bestBowlerRuns;
    }

    if (result.playerWon) {
      stats.totalWins += 1;
      profile.wins += 1;
      stats.currentWinStreak += 1;
      if (stats.currentWinStreak > stats.longestWinStreak) {
        stats.longestWinStreak = stats.currentWinStreak;
      }
      if (!result.playerBattedFirst &&
          result.playerScore > stats.highestChase) {
        stats.highestChase = result.playerScore;
      }
    } else if (!result.isTie && result.mode != GameMode.endlessBatting) {
      stats.currentWinStreak = 0;
    }

    if (result.mode == GameMode.endlessBatting) {
      if (result.playerScore > stats.endlessBestScore) {
        stats.endlessBestScore = result.playerScore;
        stats.endlessBestBalls = endlessBallsFaced;
      }
    } else if (result.mode == GameMode.superOver) {
      if (result.playerScore > stats.superOverBest) {
        stats.superOverBest = result.playerScore;
      }
    } else if (result.mode == GameMode.chaseMaster &&
        result.playerWon &&
        result.scenarioId != null) {
      final prev = snapshot.chaseStars[result.scenarioId!] ?? 0;
      snapshot.chaseStars[result.scenarioId!] = max(prev, result.starsEarned);
    } else if (result.mode == GameMode.dailyChallenge) {
      final key = result.dailyDateKey ?? DailyChallengeGenerator.todayKey();
      final prev = snapshot.dailyHistory[key];
      snapshot.dailyHistory[key] = DailyChallengeRecord(
        dateKey: key,
        completed: (prev?.completed ?? false) || result.playerWon,
        bestScore: max(prev?.bestScore ?? 0, result.playerScore),
        bestWickets: max(prev?.bestWickets ?? 0, result.bestBowlerWickets),
      );
    } else if (result.mode == GameMode.tournament &&
        result.tournamentFixtureIndex != null &&
        snapshot.activeTournament != null) {
      final t = snapshot.activeTournament!;
      final wasCompleted = t.completed;
      TournamentManager.recordMatchResult(
        t,
        result.tournamentFixtureIndex!,
        result,
        Random(result.matchId.hashCode),
      );
      if (!wasCompleted && t.completed && t.championTeamId == t.playerTeamId) {
        stats.tournamentTrophies += 1;
      }
    }

    // Apply career XP
    final career = snapshot.career;
    CareerManager.applyMatchResult(career, result);
    final rankBeforeMedals = career.rank;

    // Check achievements
    final unlocked = _evaluateAchievements(result);
    for (final id in unlocked) {
      final def = AchievementsData.all.firstWhere((a) => a.id == id);
      career.xp += def.xpReward;
    }
    career.skillPoints += (career.rank.index - rankBeforeMedals.index) * 2;

    await save();
    return unlocked;
  }

  List<String> _evaluateAchievements(MatchResultSummary result) {
    final newlyUnlocked = <String>[];
    final s = snapshot.stats;
    final c = snapshot.career;

    void grant(String id, bool cond) {
      if (cond && !snapshot.unlockedAchievements.contains(id)) {
        snapshot.unlockedAchievements.add(id);
        newlyUnlocked.add(id);
      }
    }

    grant('first_match', s.totalMatches >= 1);
    grant('first_win', s.totalWins >= 1);
    grant('first_four', s.totalFours >= 1);
    grant('first_six', s.totalSixes >= 1);
    grant('ten_sixes', s.totalSixes >= 10);
    grant('fifty_sixes', s.totalSixes >= 50);
    grant('runs_100', s.totalRuns >= 100);
    grant('runs_500', s.totalRuns >= 500);
    grant('runs_1500', s.totalRuns >= 1500);
    grant('fifty_innings', s.highestInnings >= 50);
    grant('century_innings', s.highestInnings >= 100);
    grant('three_sixes_row', s.maxConsecutiveSixes >= 3);
    grant(
      'super_over_win',
      result.mode == GameMode.superOver && result.playerWon,
    );
    grant('endless_30', s.endlessBestScore >= 30);
    grant('endless_75', s.endlessBestScore >= 75);
    grant('chase_1', snapshot.chaseStars.isNotEmpty);
    grant('chase_10', snapshot.chaseStars.length >= 10);
    grant('chase_20', snapshot.chaseStars.length >= 20);
    grant('chase_stars_30', snapshot.totalChaseStars >= 30);
    grant('first_wicket', s.totalWickets >= 1);
    grant('wickets_10', s.totalWickets >= 10);
    grant('win_streak_3', s.longestWinStreak >= 3);
    grant('win_streak_7', s.longestWinStreak >= 7);
    grant(
      'daily_done',
      result.mode == GameMode.dailyChallenge && result.playerWon,
    );
    grant('pass_play', result.mode == GameMode.passAndPlay);
    grant('tournament_champ', s.tournamentTrophies >= 1);
    grant('career_pro', c.rank.index >= CareerRank.professional.index);
    grant('career_legend', c.rank.index >= CareerRank.cricketLegend.index);

    return newlyUnlocked;
  }

  Future<void> resetAllProgress() async {
    await _persistence.reset();
    snapshot = SaveSnapshot();
    await save();
  }

  @override
  void dispose() {
    audio.dispose();
    super.dispose();
  }
}
