import 'dart:math';

import 'enums.dart';

class PlayerData {
  final String id;
  final String name;
  final MatchRole role;
  final int batting; // 40..99
  final int bowling; // 40..99
  final int power; // 40..99
  final bool isSpinBowler;

  const PlayerData({
    required this.id,
    required this.name,
    required this.role,
    required this.batting,
    required this.bowling,
    required this.power,
    this.isSpinBowler = false,
  });

  String get shortName {
    final parts = name.split(' ');
    if (parts.length < 2) return name;
    return '${parts.first[0]}. ${parts.last}';
  }
}

class TeamData {
  final String id;
  final String name;
  final String city;
  final String code;
  final int primaryColorHex;
  final int accentColorHex;
  final String motto;
  final List<PlayerData> players;

  const TeamData({
    required this.id,
    required this.name,
    required this.city,
    required this.code,
    required this.primaryColorHex,
    required this.accentColorHex,
    required this.motto,
    required this.players,
  });

  double get averageRating {
    if (players.isEmpty) return 70;
    final total = players.fold<int>(
      0,
      (sum, p) => sum + ((p.batting + p.bowling) ~/ 2),
    );
    return total / players.length;
  }

  List<PlayerData> get bowlers => players
      .where(
        (p) => p.role == MatchRole.bowler || p.role == MatchRole.allRounder,
      )
      .toList();
}

class BatterStats {
  final String playerId;
  final String playerName;
  int runs;
  int balls;
  int fours;
  int sixes;
  bool isOut;
  DismissalType? dismissalType;
  String? dismissalText;

  BatterStats({
    required this.playerId,
    required this.playerName,
    this.runs = 0,
    this.balls = 0,
    this.fours = 0,
    this.sixes = 0,
    this.isOut = false,
    this.dismissalType,
    this.dismissalText,
  });

  double get strikeRate => balls == 0 ? 0.0 : (runs / balls) * 100.0;
}

class BowlerStats {
  final String playerId;
  final String playerName;
  int legalBalls;
  int runsConceded;
  int wickets;
  int wides;
  int noBalls;
  int dotBalls;

  BowlerStats({
    required this.playerId,
    required this.playerName,
    this.legalBalls = 0,
    this.runsConceded = 0,
    this.wickets = 0,
    this.wides = 0,
    this.noBalls = 0,
    this.dotBalls = 0,
  });

  String get oversFormatted => '${legalBalls ~/ 6}.${legalBalls % 6}';

  double get economy =>
      legalBalls == 0 ? 0.0 : runsConceded / (legalBalls / 6.0);
}

class DeliveryOutcome {
  final int runsOffBat;
  final ExtraType extraType;
  final int extraRuns;
  final bool isWicket;
  final DismissalType? dismissalType;
  final TimingRating timing;
  final ShotType shotType;
  final ShotDirection shotDirection;
  final DeliveryType deliveryType;
  final DeliveryLength deliveryLength;
  final DeliveryLine deliveryLine;
  final double ballAngle; // radians
  final double ballDistance; // normalized 0..1.35 (>=1.0 is boundary)
  final double ballApexHeight; // normalized 0..1.0
  final int? fielderIndex;
  final bool wasCaught;
  final String commentary;
  final bool isFreeHitDelivery;

  const DeliveryOutcome({
    required this.runsOffBat,
    this.extraType = ExtraType.none,
    this.extraRuns = 0,
    this.isWicket = false,
    this.dismissalType,
    required this.timing,
    required this.shotType,
    required this.shotDirection,
    required this.deliveryType,
    required this.deliveryLength,
    required this.deliveryLine,
    required this.ballAngle,
    required this.ballDistance,
    required this.ballApexHeight,
    this.fielderIndex,
    this.wasCaught = false,
    required this.commentary,
    this.isFreeHitDelivery = false,
  });

  int get totalRuns => runsOffBat + extraRuns;
  bool get isLegal =>
      extraType != ExtraType.wide && extraType != ExtraType.noBall;
  bool get isFour => runsOffBat == 4 && !isWicket;
  bool get isSix => runsOffBat == 6 && !isWicket;
}

class Partnership {
  final String batterAId;
  final String batterBId;
  int runs;
  int balls;

  Partnership({
    required this.batterAId,
    required this.batterBId,
    this.runs = 0,
    this.balls = 0,
  });
}

class FallOfWicket {
  final int wicketNumber;
  final int scoreAtFall;
  final int legalBallsAtFall;
  final String batterName;

  const FallOfWicket({
    required this.wicketNumber,
    required this.scoreAtFall,
    required this.legalBallsAtFall,
    required this.batterName,
  });

  String get oversText => '${legalBallsAtFall ~/ 6}.${legalBallsAtFall % 6}';
}

class DeliveryRecord {
  final int overNumber;
  final int ballInOver;
  final String batterName;
  final String bowlerName;
  final DeliveryOutcome outcome;

  const DeliveryRecord({
    required this.overNumber,
    required this.ballInOver,
    required this.batterName,
    required this.bowlerName,
    required this.outcome,
  });

  String get chipText {
    if (outcome.isWicket) return 'W';
    if (outcome.extraType == ExtraType.wide) {
      return outcome.runsOffBat > 0 ? '${outcome.totalRuns}Wd' : 'Wd';
    }
    if (outcome.extraType == ExtraType.noBall) {
      return outcome.runsOffBat > 0 ? '${outcome.totalRuns}Nb' : 'Nb';
    }
    return '${outcome.runsOffBat}';
  }
}

class DeliveryPlan {
  final DeliveryType type;
  final DeliveryLength length;
  final DeliveryLine line;
  final double speedKph;
  final double swingAmount; // -1..1 (negative off, positive leg)
  final double targetX; // -1..1 relative to center stump
  final double targetY; // 0 (bowler) .. 1 (batsman)
  final bool isWide;
  final bool isNoBall;

  const DeliveryPlan({
    required this.type,
    required this.length,
    required this.line,
    required this.speedKph,
    required this.swingAmount,
    required this.targetX,
    required this.targetY,
    this.isWide = false,
    this.isNoBall = false,
  });
}

class ChaseScenario {
  final String id;
  final int number;
  final String title;
  final String description;
  final int targetRuns;
  final int ballsAvailable;
  final int wicketsInHand;
  final Difficulty difficulty;
  final PitchType pitch;
  final StadiumTheme stadium;
  final String bowlerHint;
  final int unlockStarsRequired;

  const ChaseScenario({
    required this.id,
    required this.number,
    required this.title,
    required this.description,
    required this.targetRuns,
    required this.ballsAvailable,
    required this.wicketsInHand,
    required this.difficulty,
    required this.pitch,
    required this.stadium,
    required this.bowlerHint,
    this.unlockStarsRequired = 0,
  });

  int get oversEquivalent => max(1, (ballsAvailable / 6).ceil());
}

class AchievementDef {
  final String id;
  final String title;
  final String description;
  final String iconName;
  final int xpReward;

  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.iconName,
    required this.xpReward,
  });
}

class CosmeticItem {
  final String id;
  final String name;
  final String description;
  final CosmeticType type;
  final int primaryColorHex;
  final int secondaryColorHex;
  final int requiredXp;
  final String? requiredAchievementId;

  const CosmeticItem({
    required this.id,
    required this.name,
    required this.description,
    required this.type,
    required this.primaryColorHex,
    required this.secondaryColorHex,
    this.requiredXp = 0,
    this.requiredAchievementId,
  });
}

class MatchConfig {
  final String matchId;
  final GameMode mode;
  final TeamData playerTeam;
  final TeamData opponentTeam;
  final int maxOvers;
  final int maxWickets;
  final Difficulty difficulty;
  final MatchFormat format;
  final PitchType pitch;
  final StadiumTheme stadium;
  final bool playerBatsFirst;
  final int? presetTarget; // For Chase Master / Daily Challenge / Super Over
  final int? presetBalls;
  final int seed;
  final String? scenarioId;
  final String? dailyDateKey;
  final String? titleOverride;
  final String? playerOneName;
  final String? playerTwoName;
  final int? tournamentFixtureIndex;
  final bool isEndless;

  const MatchConfig({
    required this.matchId,
    required this.mode,
    required this.playerTeam,
    required this.opponentTeam,
    required this.maxOvers,
    this.maxWickets = 10,
    required this.difficulty,
    this.format = MatchFormat.battingOnly,
    this.pitch = PitchType.balanced,
    this.stadium = StadiumTheme.nightStadium,
    this.playerBatsFirst = true,
    this.presetTarget,
    this.presetBalls,
    required this.seed,
    this.scenarioId,
    this.dailyDateKey,
    this.titleOverride,
    this.playerOneName,
    this.playerTwoName,
    this.tournamentFixtureIndex,
    this.isEndless = false,
  });

  MatchConfig newAttempt() {
    final attempt = DateTime.now().microsecondsSinceEpoch;
    return MatchConfig(
      matchId: 'm_$attempt',
      mode: mode,
      playerTeam: playerTeam,
      opponentTeam: opponentTeam,
      maxOvers: maxOvers,
      maxWickets: maxWickets,
      difficulty: difficulty,
      format: format,
      pitch: pitch,
      stadium: stadium,
      playerBatsFirst: playerBatsFirst,
      presetTarget: presetTarget,
      presetBalls: presetBalls,
      seed: mode == GameMode.dailyChallenge ? seed : attempt,
      scenarioId: scenarioId,
      dailyDateKey: dailyDateKey,
      titleOverride: titleOverride,
      playerOneName: playerOneName,
      playerTwoName: playerTwoName,
      tournamentFixtureIndex: tournamentFixtureIndex,
      isEndless: isEndless,
    );
  }
}

class MatchResultSummary {
  final String matchId;
  final GameMode mode;
  final bool playerWon;
  final bool isTie;
  final String headline;
  final String subtitle;
  final int playerScore;
  final int playerWickets;
  final String playerOvers;
  final int opponentScore;
  final int opponentWickets;
  final String opponentOvers;
  final int playerFours;
  final int playerSixes;
  final int highestIndividualScore;
  final int bestBowlerWickets;
  final int bestBowlerRuns;
  final int xpEarned;
  final int starsEarned;
  final String playerTeamName;
  final String opponentTeamName;
  final String? scenarioId;
  final String? dailyDateKey;
  final int? tournamentFixtureIndex;
  final bool playerBattedFirst;

  const MatchResultSummary({
    required this.matchId,
    required this.mode,
    required this.playerWon,
    required this.isTie,
    required this.headline,
    required this.subtitle,
    required this.playerScore,
    required this.playerWickets,
    required this.playerOvers,
    required this.opponentScore,
    required this.opponentWickets,
    required this.opponentOvers,
    required this.playerFours,
    required this.playerSixes,
    required this.highestIndividualScore,
    required this.bestBowlerWickets,
    required this.bestBowlerRuns,
    required this.xpEarned,
    this.starsEarned = 0,
    required this.playerTeamName,
    required this.opponentTeamName,
    this.scenarioId,
    this.dailyDateKey,
    this.tournamentFixtureIndex,
    this.playerBattedFirst = true,
  });
}

class SettingsState {
  bool sfxEnabled;
  bool musicEnabled;
  bool ambienceEnabled;
  bool hapticsEnabled;
  bool reducedMotion;
  bool leftHandedControls;
  bool timingAssist;
  Difficulty defaultDifficulty;
  StadiumTheme preferredStadium;

  SettingsState({
    this.sfxEnabled = true,
    this.musicEnabled = false,
    this.ambienceEnabled = true,
    this.hapticsEnabled = true,
    this.reducedMotion = false,
    this.leftHandedControls = false,
    this.timingAssist = true,
    // New profiles start on Rookie so newcomers enjoy learning timing first.
    this.defaultDifficulty = Difficulty.rookie,
    this.preferredStadium = StadiumTheme.nightStadium,
  });

  Map<String, dynamic> toJson() => {
    'sfxEnabled': sfxEnabled,
    'musicEnabled': musicEnabled,
    'ambienceEnabled': ambienceEnabled,
    'hapticsEnabled': hapticsEnabled,
    'reducedMotion': reducedMotion,
    'leftHandedControls': leftHandedControls,
    'timingAssist': timingAssist,
    'defaultDifficulty': defaultDifficulty.index,
    'preferredStadium': preferredStadium.index,
  };

  factory SettingsState.fromJson(Map<String, dynamic> json) => SettingsState(
    sfxEnabled: json['sfxEnabled'] as bool? ?? true,
    musicEnabled: json['musicEnabled'] as bool? ?? false,
    ambienceEnabled: json['ambienceEnabled'] as bool? ?? true,
    hapticsEnabled: json['hapticsEnabled'] as bool? ?? true,
    reducedMotion: json['reducedMotion'] as bool? ?? false,
    leftHandedControls: json['leftHandedControls'] as bool? ?? false,
    timingAssist: json['timingAssist'] as bool? ?? true,
    defaultDifficulty:
        Difficulty.values[(json['defaultDifficulty'] as int? ?? 0).clamp(
          0,
          Difficulty.values.length - 1,
        )],
    preferredStadium:
        StadiumTheme.values[(json['preferredStadium'] as int? ?? 1).clamp(
          0,
          StadiumTheme.values.length - 1,
        )],
  );
}

class PlayerProfile {
  final String id;
  String name;
  String favoriteTeamId;
  int matchesPlayed;
  int wins;

  PlayerProfile({
    required this.id,
    required this.name,
    this.favoriteTeamId = 'hyd',
    this.matchesPlayed = 0,
    this.wins = 0,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'favoriteTeamId': favoriteTeamId,
    'matchesPlayed': matchesPlayed,
    'wins': wins,
  };

  factory PlayerProfile.fromJson(Map<String, dynamic> json) => PlayerProfile(
    id: json['id'] as String? ?? 'default',
    name: json['name'] as String? ?? 'Player 1',
    favoriteTeamId: json['favoriteTeamId'] as String? ?? 'hyd',
    matchesPlayed: json['matchesPlayed'] as int? ?? 0,
    wins: json['wins'] as int? ?? 0,
  );
}

class CareerState {
  int xp;
  int battingBonus; // 0..10 modest upgrade
  int powerBonus; // 0..10 modest upgrade
  int bowlingBonus; // 0..10 modest upgrade
  int skillPoints;
  int careerMatches;
  int careerWins;
  int careerRuns;
  int careerWickets;
  int careerSixes;
  int careerFours;

  CareerState({
    this.xp = 0,
    this.battingBonus = 0,
    this.powerBonus = 0,
    this.bowlingBonus = 0,
    this.skillPoints = 0,
    this.careerMatches = 0,
    this.careerWins = 0,
    this.careerRuns = 0,
    this.careerWickets = 0,
    this.careerSixes = 0,
    this.careerFours = 0,
  });

  CareerRank get rank {
    var result = CareerRank.rookie;
    for (final r in CareerRank.values) {
      if (xp >= r.xpThreshold) result = r;
    }
    return result;
  }

  CareerRank? get nextRank {
    final idx = CareerRank.values.indexOf(rank);
    if (idx + 1 >= CareerRank.values.length) return null;
    return CareerRank.values[idx + 1];
  }

  Map<String, dynamic> toJson() => {
    'xp': xp,
    'battingBonus': battingBonus,
    'powerBonus': powerBonus,
    'bowlingBonus': bowlingBonus,
    'skillPoints': skillPoints,
    'careerMatches': careerMatches,
    'careerWins': careerWins,
    'careerRuns': careerRuns,
    'careerWickets': careerWickets,
    'careerSixes': careerSixes,
    'careerFours': careerFours,
  };

  factory CareerState.fromJson(Map<String, dynamic> json) => CareerState(
    xp: json['xp'] as int? ?? 0,
    battingBonus: (json['battingBonus'] as int? ?? 0).clamp(0, 10),
    powerBonus: (json['powerBonus'] as int? ?? 0).clamp(0, 10),
    bowlingBonus: (json['bowlingBonus'] as int? ?? 0).clamp(0, 10),
    skillPoints: json['skillPoints'] as int? ?? 0,
    careerMatches: json['careerMatches'] as int? ?? 0,
    careerWins: json['careerWins'] as int? ?? 0,
    careerRuns: json['careerRuns'] as int? ?? 0,
    careerWickets: json['careerWickets'] as int? ?? 0,
    careerSixes: json['careerSixes'] as int? ?? 0,
    careerFours: json['careerFours'] as int? ?? 0,
  );
}

class StatsRecords {
  int totalMatches;
  int totalWins;
  int totalRuns;
  int totalFours;
  int totalSixes;
  int totalWickets;
  int highestInnings;
  int endlessBestScore;
  int endlessBestBalls;
  int superOverBest;
  int fastestFiftyBalls; // 0 means not yet achieved
  int fastestCenturyBalls; // 0 means not yet achieved
  int bestBowlingWickets;
  int bestBowlingRuns;
  int currentWinStreak;
  int longestWinStreak;
  int highestChase;
  int tournamentTrophies;
  int maxConsecutiveSixes;

  StatsRecords({
    this.totalMatches = 0,
    this.totalWins = 0,
    this.totalRuns = 0,
    this.totalFours = 0,
    this.totalSixes = 0,
    this.totalWickets = 0,
    this.highestInnings = 0,
    this.endlessBestScore = 0,
    this.endlessBestBalls = 0,
    this.superOverBest = 0,
    this.fastestFiftyBalls = 0,
    this.fastestCenturyBalls = 0,
    this.bestBowlingWickets = 0,
    this.bestBowlingRuns = 999,
    this.currentWinStreak = 0,
    this.longestWinStreak = 0,
    this.highestChase = 0,
    this.tournamentTrophies = 0,
    this.maxConsecutiveSixes = 0,
  });

  String get bestBowlingText => bestBowlingWickets == 0
      ? '-'
      : '$bestBowlingWickets/${bestBowlingRuns == 999 ? 0 : bestBowlingRuns}';

  Map<String, dynamic> toJson() => {
    'totalMatches': totalMatches,
    'totalWins': totalWins,
    'totalRuns': totalRuns,
    'totalFours': totalFours,
    'totalSixes': totalSixes,
    'totalWickets': totalWickets,
    'highestInnings': highestInnings,
    'endlessBestScore': endlessBestScore,
    'endlessBestBalls': endlessBestBalls,
    'superOverBest': superOverBest,
    'fastestFiftyBalls': fastestFiftyBalls,
    'fastestCenturyBalls': fastestCenturyBalls,
    'bestBowlingWickets': bestBowlingWickets,
    'bestBowlingRuns': bestBowlingRuns,
    'currentWinStreak': currentWinStreak,
    'longestWinStreak': longestWinStreak,
    'highestChase': highestChase,
    'tournamentTrophies': tournamentTrophies,
    'maxConsecutiveSixes': maxConsecutiveSixes,
  };

  factory StatsRecords.fromJson(Map<String, dynamic> json) => StatsRecords(
    totalMatches: json['totalMatches'] as int? ?? 0,
    totalWins: json['totalWins'] as int? ?? 0,
    totalRuns: json['totalRuns'] as int? ?? 0,
    totalFours: json['totalFours'] as int? ?? 0,
    totalSixes: json['totalSixes'] as int? ?? 0,
    totalWickets: json['totalWickets'] as int? ?? 0,
    highestInnings: json['highestInnings'] as int? ?? 0,
    endlessBestScore: json['endlessBestScore'] as int? ?? 0,
    endlessBestBalls: json['endlessBestBalls'] as int? ?? 0,
    superOverBest: json['superOverBest'] as int? ?? 0,
    fastestFiftyBalls: json['fastestFiftyBalls'] as int? ?? 0,
    fastestCenturyBalls: json['fastestCenturyBalls'] as int? ?? 0,
    bestBowlingWickets: json['bestBowlingWickets'] as int? ?? 0,
    bestBowlingRuns: json['bestBowlingRuns'] as int? ?? 999,
    currentWinStreak: json['currentWinStreak'] as int? ?? 0,
    longestWinStreak: json['longestWinStreak'] as int? ?? 0,
    highestChase: json['highestChase'] as int? ?? 0,
    tournamentTrophies: json['tournamentTrophies'] as int? ?? 0,
    maxConsecutiveSixes: json['maxConsecutiveSixes'] as int? ?? 0,
  );
}

class TournamentFixture {
  final String teamAId;
  final String teamBId;
  final String stage; // League, Semi-Final 1, Semi-Final 2, Final
  bool played;
  int? scoreA;
  int? wicketsA;
  int? ballsA;
  int? scoreB;
  int? wicketsB;
  int? ballsB;
  String? winnerId;

  TournamentFixture({
    required this.teamAId,
    required this.teamBId,
    required this.stage,
    this.played = false,
    this.scoreA,
    this.wicketsA,
    this.ballsA,
    this.scoreB,
    this.wicketsB,
    this.ballsB,
    this.winnerId,
  });

  Map<String, dynamic> toJson() => {
    'teamAId': teamAId,
    'teamBId': teamBId,
    'stage': stage,
    'played': played,
    'scoreA': scoreA,
    'wicketsA': wicketsA,
    'ballsA': ballsA,
    'scoreB': scoreB,
    'wicketsB': wicketsB,
    'ballsB': ballsB,
    'winnerId': winnerId,
  };

  factory TournamentFixture.fromJson(Map<String, dynamic> json) =>
      TournamentFixture(
        teamAId: json['teamAId'] as String? ?? 'hyd',
        teamBId: json['teamBId'] as String? ?? 'mum',
        stage: json['stage'] as String? ?? 'League',
        played: json['played'] as bool? ?? false,
        scoreA: json['scoreA'] as int?,
        wicketsA: json['wicketsA'] as int?,
        ballsA: json['ballsA'] as int?,
        scoreB: json['scoreB'] as int?,
        wicketsB: json['wicketsB'] as int?,
        ballsB: json['ballsB'] as int?,
        winnerId: json['winnerId'] as String?,
      );
}

class TournamentState {
  final String playerTeamId;
  final Difficulty difficulty;
  final int overs;
  final List<TournamentFixture> fixtures;
  bool completed;
  String? championTeamId;

  TournamentState({
    required this.playerTeamId,
    required this.difficulty,
    required this.overs,
    required this.fixtures,
    this.completed = false,
    this.championTeamId,
  });

  Map<String, dynamic> toJson() => {
    'playerTeamId': playerTeamId,
    'difficulty': difficulty.index,
    'overs': overs,
    'fixtures': fixtures.map((f) => f.toJson()).toList(),
    'completed': completed,
    'championTeamId': championTeamId,
  };

  factory TournamentState.fromJson(Map<String, dynamic> json) =>
      TournamentState(
        playerTeamId: json['playerTeamId'] as String? ?? 'hyd',
        difficulty:
            Difficulty.values[(json['difficulty'] as int? ?? 1).clamp(
              0,
              Difficulty.values.length - 1,
            )],
        overs: json['overs'] as int? ?? 2,
        fixtures: (json['fixtures'] as List<dynamic>? ?? [])
            .map((e) => TournamentFixture.fromJson(e as Map<String, dynamic>))
            .toList(),
        completed: json['completed'] as bool? ?? false,
        championTeamId: json['championTeamId'] as String?,
      );
}

class StandingRow {
  final String teamId;
  int played = 0;
  int won = 0;
  int lost = 0;
  int tied = 0;
  int points = 0;
  int runsFor = 0;
  int ballsFaced = 0;
  int runsAgainst = 0;
  int ballsBowled = 0;

  StandingRow(this.teamId);

  double get netRunRate {
    final rrFor = ballsFaced == 0 ? 0.0 : runsFor / (ballsFaced / 6.0);
    final rrAgainst = ballsBowled == 0
        ? 0.0
        : runsAgainst / (ballsBowled / 6.0);
    return rrFor - rrAgainst;
  }
}

class DailyChallengeRecord {
  final String dateKey; // YYYY-MM-DD
  final bool completed;
  final int bestScore;
  final int bestWickets;

  const DailyChallengeRecord({
    required this.dateKey,
    required this.completed,
    required this.bestScore,
    required this.bestWickets,
  });

  Map<String, dynamic> toJson() => {
    'dateKey': dateKey,
    'completed': completed,
    'bestScore': bestScore,
    'bestWickets': bestWickets,
  };

  factory DailyChallengeRecord.fromJson(Map<String, dynamic> json) =>
      DailyChallengeRecord(
        dateKey: json['dateKey'] as String? ?? '',
        completed: json['completed'] as bool? ?? false,
        bestScore: json['bestScore'] as int? ?? 0,
        bestWickets: json['bestWickets'] as int? ?? 0,
      );
}
