import '../enums.dart';
import '../models.dart';

class CareerManager {
  /// Applies match performance to career progression and grants modest skill points on rank-up.
  static bool applyMatchResult(CareerState career, MatchResultSummary result) {
    final previousRank = career.rank;
    career.careerMatches += 1;
    if (result.playerWon) career.careerWins += 1;
    career.careerRuns += result.playerScore;
    career.careerWickets += result.bestBowlerWickets;
    career.careerFours += result.playerFours;
    career.careerSixes += result.playerSixes;
    career.xp += result.xpEarned;

    final newRank = career.rank;
    if (newRank.index > previousRank.index) {
      career.skillPoints += (newRank.index - previousRank.index) * 2;
      return true;
    }
    return false;
  }

  static bool upgradeBatting(CareerState career) {
    if (career.skillPoints <= 0 || career.battingBonus >= 10) return false;
    career.skillPoints -= 1;
    career.battingBonus += 1;
    return true;
  }

  static bool upgradePower(CareerState career) {
    if (career.skillPoints <= 0 || career.powerBonus >= 10) return false;
    career.skillPoints -= 1;
    career.powerBonus += 1;
    return true;
  }

  static bool upgradeBowling(CareerState career) {
    if (career.skillPoints <= 0 || career.bowlingBonus >= 10) return false;
    career.skillPoints -= 1;
    career.bowlingBonus += 1;
    return true;
  }

  static double progressToNextRank(CareerState career) {
    final current = career.rank;
    final next = career.nextRank;
    if (next == null) return 1.0;
    final span = next.xpThreshold - current.xpThreshold;
    if (span <= 0) return 1.0;
    return ((career.xp - current.xpThreshold) / span).clamp(0.0, 1.0);
  }
}
