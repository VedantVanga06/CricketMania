import 'dart:math';

import '../enums.dart';
import '../models.dart';

/// Complete, pure-Dart cricket innings state machine.
/// Enforces all limited-overs arcade rules and prevents impossible score states.
class InningsState {
  final TeamData battingTeam;
  final TeamData bowlingTeam;
  final int maxBalls;
  final int maxWickets;
  final int? targetRuns; // null for 1st innings or endless mode
  final bool isEndless;

  int totalRuns = 0;
  int wickets = 0;
  int legalBalls = 0;
  int wides = 0;
  int noBalls = 0;
  bool nextBallIsFreeHit = false;
  bool isComplete = false;
  bool targetReached = false;

  late int strikerIndex;
  late int nonStrikerIndex;
  late int nextBatterIndex;
  late int bowlerIndex;
  int lastBowlerIndex = -1;

  int fours = 0;
  int sixes = 0;
  int consecutiveSixes = 0;
  int maxConsecutiveSixes = 0;
  int? ballsToFifty;
  int? ballsToCentury;

  final List<BatterStats> batterStats = [];
  final Map<String, BowlerStats> bowlerStats = {};
  final List<DeliveryRecord> history = [];
  final List<DeliveryRecord> currentOverBalls = [];
  final List<FallOfWicket> fallOfWickets = [];
  late Partnership currentPartnership;
  final List<Partnership> completedPartnerships = [];

  InningsState({
    required this.battingTeam,
    required this.bowlingTeam,
    required this.maxBalls,
    required this.maxWickets,
    this.targetRuns,
    this.isEndless = false,
  }) {
    for (final p in battingTeam.players) {
      batterStats.add(BatterStats(playerId: p.id, playerName: p.name));
    }
    strikerIndex = 0;
    nonStrikerIndex = battingTeam.players.length > 1 ? 1 : 0;
    nextBatterIndex = min(2, battingTeam.players.length);
    bowlerIndex = _pickInitialBowlerIndex();
    _ensureBowlerStats(currentBowler);
    currentPartnership = Partnership(
      batterAId: currentStriker.id,
      batterBId: currentNonStriker.id,
    );
  }

  int _pickInitialBowlerIndex() {
    final idx = bowlingTeam.players.indexWhere(
      (p) => p.role == MatchRole.bowler,
    );
    if (idx >= 0) return idx;
    return max(0, bowlingTeam.players.length - 1);
  }

  void _ensureBowlerStats(PlayerData bowler) {
    bowlerStats.putIfAbsent(
      bowler.id,
      () => BowlerStats(playerId: bowler.id, playerName: bowler.name),
    );
  }

  PlayerData get currentStriker => battingTeam.players[strikerIndex];
  PlayerData get currentNonStriker => battingTeam.players[nonStrikerIndex];
  PlayerData get currentBowler => bowlingTeam.players[bowlerIndex];

  BatterStats get strikerStats => batterStats[strikerIndex];
  BatterStats get nonStrikerStats => batterStats[nonStrikerIndex];
  BowlerStats get currentBowlerStats {
    _ensureBowlerStats(currentBowler);
    return bowlerStats[currentBowler.id]!;
  }

  int get ballsRemaining => isEndless ? 999 : max(0, maxBalls - legalBalls);
  int get runsNeeded =>
      targetRuns == null ? 0 : max(0, targetRuns! - totalRuns);
  String get oversFormatted => '${legalBalls ~/ 6}.${legalBalls % 6}';
  String get maxOversFormatted => '${maxBalls ~/ 6}.${maxBalls % 6}';

  double get runRate => legalBalls == 0 ? 0.0 : totalRuns / (legalBalls / 6.0);

  double get requiredRunRate {
    if (targetRuns == null || targetReached) return 0.0;
    if (ballsRemaining <= 0) return 0.0;
    return runsNeeded / (ballsRemaining / 6.0);
  }

  String get scoreString => '$totalRuns/$wickets';

  /// Applies a resolved delivery outcome to the innings state.
  /// Returns false if the innings is already complete (prevents post-match scoring).
  bool applyOutcome(DeliveryOutcome outcome) {
    if (isComplete) return false;

    final bStats = strikerStats;
    final bwStats = currentBowlerStats;

    final sanitizedRuns = max(0, outcome.runsOffBat);
    final sanitizedExtras = max(0, outcome.extraRuns);
    final isWide = outcome.extraType == ExtraType.wide;
    final isNoBall = outcome.extraType == ExtraType.noBall;
    final isLegal = !isWide && !isNoBall;

    // Free hit protects from bowled/caught/lbw/stumped; run-out remains possible.
    final effectiveWicket =
        outcome.isWicket &&
        (outcome.dismissalType == DismissalType.runOut ||
            (!nextBallIsFreeHit &&
                !isNoBall &&
                (!isWide || outcome.dismissalType == DismissalType.stumped)));

    // Update totals
    totalRuns += sanitizedRuns + sanitizedExtras;
    currentPartnership.runs += sanitizedRuns;

    if (isWide) {
      wides += sanitizedExtras;
      bwStats.wides += 1;
      bwStats.runsConceded += sanitizedExtras + sanitizedRuns;
    } else if (isNoBall) {
      noBalls += sanitizedExtras;
      bwStats.noBalls += 1;
      bwStats.runsConceded += sanitizedExtras + sanitizedRuns;
      bStats.balls += 1;
      bStats.runs += sanitizedRuns;
      nextBallIsFreeHit = true;
    } else {
      legalBalls += 1;
      bStats.balls += 1;
      bStats.runs += sanitizedRuns;
      currentPartnership.balls += 1;
      bwStats.legalBalls += 1;
      bwStats.runsConceded += sanitizedRuns;
      if (sanitizedRuns == 0 && !effectiveWicket) {
        bwStats.dotBalls += 1;
      }
      // Consume free hit on a legal delivery
      nextBallIsFreeHit = false;
    }

    if (sanitizedRuns == 4 && !effectiveWicket) {
      fours += 1;
      bStats.fours += 1;
      consecutiveSixes = 0;
    } else if (sanitizedRuns == 6 && !effectiveWicket) {
      sixes += 1;
      bStats.sixes += 1;
      consecutiveSixes += 1;
      maxConsecutiveSixes = max(maxConsecutiveSixes, consecutiveSixes);
    } else if (isLegal) {
      consecutiveSixes = 0;
    }

    if (ballsToFifty == null && bStats.runs >= 50) {
      ballsToFifty = bStats.balls;
    }
    if (ballsToCentury == null && bStats.runs >= 100) {
      ballsToCentury = bStats.balls;
    }

    final overNum = (isLegal ? (legalBalls - 1) ~/ 6 : legalBalls ~/ 6);
    final ballInOver = isLegal ? ((legalBalls - 1) % 6) + 1 : (legalBalls % 6);

    final record = DeliveryRecord(
      overNumber: overNum,
      ballInOver: ballInOver,
      batterName: currentStriker.name,
      bowlerName: currentBowler.name,
      outcome: DeliveryOutcome(
        runsOffBat: sanitizedRuns,
        extraType: outcome.extraType,
        extraRuns: sanitizedExtras,
        isWicket: effectiveWicket,
        dismissalType: effectiveWicket ? outcome.dismissalType : null,
        timing: outcome.timing,
        shotType: outcome.shotType,
        shotDirection: outcome.shotDirection,
        deliveryType: outcome.deliveryType,
        deliveryLength: outcome.deliveryLength,
        deliveryLine: outcome.deliveryLine,
        ballAngle: outcome.ballAngle,
        ballDistance: outcome.ballDistance,
        ballApexHeight: outcome.ballApexHeight,
        fielderIndex: outcome.fielderIndex,
        wasCaught: effectiveWicket && outcome.wasCaught,
        commentary: outcome.commentary,
        isFreeHitDelivery: outcome.isFreeHitDelivery,
      ),
    );
    history.add(record);
    currentOverBalls.add(record);

    // Handle wicket
    if (effectiveWicket) {
      wickets += 1;
      bStats.isOut = true;
      bStats.dismissalType = outcome.dismissalType ?? DismissalType.bowled;
      bStats.dismissalText = _formatDismissal(
        bStats.dismissalType!,
        currentBowler.shortName,
      );
      if (bStats.dismissalType != DismissalType.runOut) {
        bwStats.wickets += 1;
      }
      fallOfWickets.add(
        FallOfWicket(
          wicketNumber: wickets,
          scoreAtFall: totalRuns,
          legalBallsAtFall: legalBalls,
          batterName: currentStriker.shortName,
        ),
      );
      completedPartnerships.add(currentPartnership);

      // Bring in next batter if wickets remain
      if (wickets < maxWickets &&
          nextBatterIndex < battingTeam.players.length) {
        strikerIndex = nextBatterIndex;
        nextBatterIndex += 1;
        currentPartnership = Partnership(
          batterAId: currentStriker.id,
          batterBId: currentNonStriker.id,
        );
      } else if (isEndless && wickets < maxWickets) {
        // Guard for endless mode (normally maxWickets = 1)
        strikerIndex = 0;
      }
    } else if (sanitizedRuns.isOdd && !isEndless) {
      // Strike rotation on odd runs
      swapStrike();
    }

    // Check target completion (chase won)
    if (targetRuns != null && totalRuns >= targetRuns!) {
      targetReached = true;
      isComplete = true;
      return true;
    }

    // Check all out
    final maxPossibleWickets = isEndless
        ? maxWickets
        : min(maxWickets, max(1, battingTeam.players.length - 1));
    if (wickets >= maxPossibleWickets) {
      isComplete = true;
      return true;
    }

    // End of over check (only on legal delivery)
    if (!isEndless && legalBalls >= maxBalls) {
      isComplete = true;
      return true;
    }
    if (isLegal && legalBalls % 6 == 0) {
      swapStrike();
      rotateBowler();
      currentOverBalls.clear();
    }

    return true;
  }

  void swapStrike() {
    final tmp = strikerIndex;
    strikerIndex = nonStrikerIndex;
    nonStrikerIndex = tmp;
  }

  void rotateBowler() {
    lastBowlerIndex = bowlerIndex;
    final eligible = <int>[];
    for (var i = 0; i < bowlingTeam.players.length; i++) {
      final p = bowlingTeam.players[i];
      if ((p.role == MatchRole.bowler || p.role == MatchRole.allRounder) &&
          i != lastBowlerIndex) {
        eligible.add(i);
      }
    }
    if (eligible.isNotEmpty) {
      final overIdx = legalBalls ~/ 6;
      bowlerIndex = eligible[overIdx % eligible.length];
    } else {
      bowlerIndex = (bowlerIndex + 1) % bowlingTeam.players.length;
    }
    _ensureBowlerStats(currentBowler);
  }

  void selectBowlerByIndex(int index) {
    if (index < 0 || index >= bowlingTeam.players.length) return;
    if (index == lastBowlerIndex && bowlingTeam.players.length > 1) return;
    bowlerIndex = index;
    _ensureBowlerStats(currentBowler);
  }

  int get highestIndividualScore {
    var best = 0;
    for (final b in batterStats) {
      if (b.runs > best) best = b.runs;
    }
    return best;
  }

  (int wickets, int runs) get bestBowlerFigures {
    var bestW = 0;
    var bestR = 999;
    for (final bw in bowlerStats.values) {
      if (bw.wickets > bestW ||
          (bw.wickets == bestW && bw.runsConceded < bestR)) {
        bestW = bw.wickets;
        bestR = bw.runsConceded;
      }
    }
    return (bestW, bestR == 999 ? 0 : bestR);
  }

  static String _formatDismissal(DismissalType type, String bowler) {
    return switch (type) {
      DismissalType.bowled => 'b $bowler',
      DismissalType.caught => 'c & b $bowler',
      DismissalType.lbw => 'lbw b $bowler',
      DismissalType.runOut => 'run out',
      DismissalType.stumped => 'st b $bowler',
    };
  }
}
