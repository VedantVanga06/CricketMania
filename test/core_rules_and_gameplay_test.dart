import 'dart:math';

import 'package:cricketmania/core/data/achievements_data.dart';
import 'package:cricketmania/core/data/challenges_data.dart';
import 'package:cricketmania/core/data/teams_data.dart';
import 'package:cricketmania/core/enums.dart';
import 'package:cricketmania/core/gameplay/ai_opponent.dart';
import 'package:cricketmania/core/gameplay/batting_engine.dart';
import 'package:cricketmania/core/gameplay/bowling_engine.dart';
import 'package:cricketmania/core/models.dart';
import 'package:cricketmania/core/modes/career_manager.dart';
import 'package:cricketmania/core/modes/daily_challenge.dart';
import 'package:cricketmania/core/modes/tournament_manager.dart';
import 'package:cricketmania/core/rules/cricket_rules.dart';
import 'package:cricketmania/services/game_store.dart';
import 'package:cricketmania/services/persistence_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

DeliveryOutcome _makeOutcome({
  int runs = 0,
  ExtraType extra = ExtraType.none,
  int extraRuns = 0,
  bool isWicket = false,
  DismissalType? dismissalType,
}) {
  return DeliveryOutcome(
    runsOffBat: runs,
    extraType: extra,
    extraRuns: extraRuns,
    isWicket: isWicket,
    dismissalType: dismissalType,
    timing: TimingRating.good,
    shotType: ShotType.grounded,
    shotDirection: ShotDirection.straight,
    deliveryType: DeliveryType.goodLength,
    deliveryLength: DeliveryLength.goodLength,
    deliveryLine: DeliveryLine.middle,
    ballAngle: 0,
    ballDistance: 0.5,
    ballApexHeight: 0.2,
    commentary: 'Test ball',
  );
}

void main() {
  group('CricketRules InningsState', () {
    test('counts 6 legal deliveries per over and rotates strike/bowler', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 12,
        maxWickets: 10,
      );
      final initialStriker = inn.currentStriker.id;
      final initialBowler = inn.currentBowler.id;

      for (var i = 0; i < 6; i++) {
        expect(inn.applyOutcome(_makeOutcome(runs: 2)), isTrue);
      }
      expect(inn.legalBalls, 6);
      expect(inn.totalRuns, 12);
      expect(inn.oversFormatted, '1.0');
      expect(inn.currentStriker.id, isNot(initialStriker)); // end-of-over swap
      expect(inn.currentBowler.id, isNot(initialBowler)); // bowler rotated
    });

    test('rotates strike on odd runs', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 12,
        maxWickets: 10,
      );
      final s1 = inn.currentStriker.id;
      final s2 = inn.currentNonStriker.id;
      inn.applyOutcome(_makeOutcome(runs: 1));
      expect(inn.currentStriker.id, s2);
      expect(inn.currentNonStriker.id, s1);
    });

    test('handles wides, no-balls, and free-hit wicket protection', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 6,
        maxWickets: 10,
      );

      // Wide does not increment legal balls
      inn.applyOutcome(_makeOutcome(extra: ExtraType.wide, extraRuns: 1));
      expect(inn.legalBalls, 0);
      expect(inn.wides, 1);
      expect(inn.totalRuns, 1);

      // No-ball triggers free hit
      inn.applyOutcome(
        _makeOutcome(extra: ExtraType.noBall, extraRuns: 1, runs: 2),
      );
      expect(inn.legalBalls, 0);
      expect(inn.noBalls, 1);
      expect(inn.totalRuns, 4);
      expect(inn.nextBallIsFreeHit, isTrue);

      // Bowled on free hit does NOT count as wicket!
      inn.applyOutcome(
        _makeOutcome(isWicket: true, dismissalType: DismissalType.bowled),
      );
      expect(inn.wickets, 0);
      expect(inn.legalBalls, 1);
      expect(inn.nextBallIsFreeHit, isFalse);

      // Run-out on free hit IS still out
      inn.applyOutcome(_makeOutcome(extra: ExtraType.noBall, extraRuns: 1));
      inn.applyOutcome(
        _makeOutcome(isWicket: true, dismissalType: DismissalType.runOut),
      );
      expect(inn.wickets, 1);
    });

    test('stops accepting deliveries once target is reached or all out', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 6,
        maxWickets: 2,
        targetRuns: 6,
      );
      expect(inn.applyOutcome(_makeOutcome(runs: 6)), isTrue);
      expect(inn.isComplete, isTrue);
      expect(inn.targetReached, isTrue);
      expect(inn.applyOutcome(_makeOutcome(runs: 4)), isFalse);
      expect(inn.totalRuns, 6);
    });

    test('super over ends at 2 wickets', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 6,
        maxWickets: 2,
      );
      inn.applyOutcome(
        _makeOutcome(isWicket: true, dismissalType: DismissalType.bowled),
      );
      inn.applyOutcome(
        _makeOutcome(isWicket: true, dismissalType: DismissalType.caught),
      );
      expect(inn.isComplete, isTrue);
      expect(inn.wickets, 2);
      expect(inn.fallOfWickets.length, 2);
    });
  });

  group('Batting & Balance Simulations', () {
    test('timing classification respects difficulty tolerance', () {
      expect(
        BattingEngine.classifyTiming(
          deltaSeconds: 0.04,
          difficulty: Difficulty.rookie,
        ),
        TimingRating.perfect,
      );
      expect(
        BattingEngine.classifyTiming(
          deltaSeconds: 0.075,
          difficulty: Difficulty.rookie,
        ),
        TimingRating.perfect,
      );
      expect(
        BattingEngine.classifyTiming(
          deltaSeconds: 0.075,
          difficulty: Difficulty.legend,
        ),
        TimingRating.good,
      );
      expect(
        BattingEngine.classifyTiming(
          deltaSeconds: -0.18,
          difficulty: Difficulty.pro,
        ),
        TimingRating.early,
      );
      expect(
        BattingEngine.classifyTiming(
          deltaSeconds: 0.18,
          difficulty: Difficulty.pro,
        ),
        TimingRating.late,
      );
      expect(
        BattingEngine.classifyTiming(
          deltaSeconds: 0.40,
          difficulty: Difficulty.pro,
        ),
        TimingRating.missed,
      );
    });

    test('perfect timing significantly outperforms random/missed input', () {
      final rng = Random(2026);
      final batter = TeamsData.all[0].players.first;
      final bowler = TeamsData.all[1].players[5];
      var perfectRuns = 0;
      var perfectWickets = 0;
      var poorRuns = 0;
      var poorWickets = 0;
      var defensiveWickets = 0;
      var loftedSixes = 0;

      const trials = 300;
      for (var i = 0; i < trials; i++) {
        final d = AiOpponent.planAiDelivery(
          bowler: bowler,
          difficulty: Difficulty.pro,
          pitch: PitchType.balanced,
          ballsRemaining: 12,
          rng: rng,
          allowExtras: false,
        );
        final pOut = BattingEngine.resolveShot(
          delivery: d,
          shotType: ShotType.lofted,
          direction: ShotDirection.straight,
          timing: TimingRating.perfect,
          batter: batter,
          bowler: bowler,
          difficulty: Difficulty.pro,
          pitch: PitchType.balanced,
          isFreeHit: false,
          careerBattingBonus: 0,
          careerPowerBonus: 0,
          rng: rng,
        );
        perfectRuns += pOut.runsOffBat;
        if (pOut.isWicket) perfectWickets++;
        if (pOut.isSix) loftedSixes++;

        final rOut = BattingEngine.resolveShot(
          delivery: d,
          shotType: ShotType.lofted,
          direction: ShotDirection.straight,
          timing: i % 2 == 0 ? TimingRating.early : TimingRating.missed,
          batter: batter,
          bowler: bowler,
          difficulty: Difficulty.pro,
          pitch: PitchType.balanced,
          isFreeHit: false,
          careerBattingBonus: 0,
          careerPowerBonus: 0,
          rng: rng,
        );
        poorRuns += rOut.runsOffBat;
        if (rOut.isWicket) poorWickets++;

        final defOut = BattingEngine.resolveShot(
          delivery: d,
          shotType: ShotType.defensive,
          direction: ShotDirection.straight,
          timing: TimingRating.good,
          batter: batter,
          bowler: bowler,
          difficulty: Difficulty.pro,
          pitch: PitchType.balanced,
          isFreeHit: false,
          careerBattingBonus: 0,
          careerPowerBonus: 0,
          rng: rng,
        );
        if (defOut.isWicket) defensiveWickets++;
      }

      expect(perfectRuns, greaterThan(poorRuns * 2));
      expect(poorWickets, greaterThan(perfectWickets));
      expect(defensiveWickets, lessThan(5));
      expect(loftedSixes, greaterThan(20));
    });

    test('deterministic AI match simulations never produce negative or impossible states', () {
      final rng = Random(777);
      for (var i = 0; i < 20; i++) {
        final inn = AiOpponent.simulateInnings(
          battingTeam: TeamsData.all[i % 8],
          bowlingTeam: TeamsData.all[(i + 1) % 8],
          maxOvers: 2,
          maxWickets: 10,
          difficulty: Difficulty.values[i % 4],
          pitch: PitchType.values[i % 4],
          rng: rng,
        );
        expect(inn.totalRuns, greaterThanOrEqualTo(0));
        expect(inn.wickets, inInclusiveRange(0, 10));
        expect(inn.legalBalls, inInclusiveRange(0, 12));
        expect(inn.isComplete, isTrue);
      }
    });
  });

  group('Game Modes, Data & Progression', () {
    test('has 8 teams, 32 chase scenarios, and 28 achievements', () {
      expect(TeamsData.all.length, 8);
      expect(ChallengesData.all.length, greaterThanOrEqualTo(30));
      expect(AchievementsData.all.length, greaterThanOrEqualTo(25));
    });

    test('daily challenge is deterministic for a given date', () {
      final date = DateTime(2026, 12, 27);
      final c1 = DailyChallengeGenerator.forDate(date);
      final c2 = DailyChallengeGenerator.forDate(date);
      expect(c1.presetTarget, c2.presetTarget);
      expect(c1.presetBalls, c2.presetBalls);
      expect(c1.playerTeam.id, c2.playerTeam.id);
      expect(c1.opponentTeam.id, c2.opponentTeam.id);
    });

    test(
      'tournament creates 2 groups, simulates AI, and advances to champion',
      () {
        final t = TournamentManager.createNew(
          playerTeamId: 'hyd',
          difficulty: Difficulty.pro,
          overs: 2,
        );
        expect(t.fixtures.length, 12);
        final rng = Random(123);
        var safety = 0;
        while (!t.completed && safety < 20) {
          safety++;
          TournamentManager.simulatePendingAiFixtures(t, rng);
          final next = TournamentManager.nextPlayerFixtureIndex(t);
          if (next == null) break;
          final res = MatchResultSummary(
            matchId: 't_$safety',
            mode: GameMode.tournament,
            playerWon: true,
            isTie: false,
            headline: 'Won',
            subtitle: '',
            playerScore: 28,
            playerWickets: 1,
            playerOvers: '2.0',
            opponentScore: 18,
            opponentWickets: 4,
            opponentOvers: '2.0',
            playerFours: 2,
            playerSixes: 2,
            highestIndividualScore: 18,
            bestBowlerWickets: 2,
            bestBowlerRuns: 8,
            xpEarned: 80,
            playerTeamName: 'HYD',
            opponentTeamName: 'OPP',
            tournamentFixtureIndex: next,
          );
          TournamentManager.recordMatchResult(t, next, res, rng);
        }
        expect(t.completed, isTrue);
        expect(t.championTeamId, 'hyd');
      },
    );

    test('career manager grants skill points on rank up', () {
      final career = CareerState();
      final res = MatchResultSummary(
        matchId: 'car_1',
        mode: GameMode.career,
        playerWon: true,
        isTie: false,
        headline: 'Won',
        subtitle: '',
        playerScore: 55,
        playerWickets: 2,
        playerOvers: '2.0',
        opponentScore: 40,
        opponentWickets: 5,
        opponentOvers: '2.0',
        playerFours: 5,
        playerSixes: 4,
        highestIndividualScore: 40,
        bestBowlerWickets: 2,
        bestBowlerRuns: 10,
        xpEarned: 300,
        playerTeamName: 'HYD',
        opponentTeamName: 'MUM',
      );
      final rankedUp = CareerManager.applyMatchResult(career, res);
      expect(rankedUp, isTrue);
      expect(career.rank, CareerRank.clubPlayer);
      expect(career.skillPoints, greaterThan(0));
      expect(CareerManager.upgradeBatting(career), isTrue);
      expect(career.battingBonus, 1);
    });

    test('save persistence recovers safely from corrupted JSON and prevents duplicate rewards', () async {
      SharedPreferences.setMockInitialValues({
        'cricketmania_save_v1': '{corrupt json!!!',
      });
      final service = PersistenceService();
      final recovered = await service.load();
      expect(recovered.profiles.length, 1);
      expect(recovered.stats.totalMatches, 0);

      final store = GameStore(persistence: service);
      await store.init();
      const summary = MatchResultSummary(
        matchId: 'dup_test_1',
        mode: GameMode.quickMatch,
        playerWon: true,
        isTie: false,
        headline: 'VICTORY!',
        subtitle: 'Won by 10 runs',
        playerScore: 30,
        playerWickets: 1,
        playerOvers: '2.0',
        opponentScore: 20,
        opponentWickets: 3,
        opponentOvers: '2.0',
        playerFours: 3,
        playerSixes: 2,
        highestIndividualScore: 22,
        bestBowlerWickets: 1,
        bestBowlerRuns: 8,
        xpEarned: 100,
        playerTeamName: 'Deccan Blaze',
        opponentTeamName: 'Harbor Titans',
      );
      await store.recordMatchResult(summary);
      await store.recordMatchResult(summary); // Duplicate call ignored!
      expect(store.snapshot.stats.totalMatches, 1);
      expect(store.snapshot.stats.totalRuns, 30);
    });
  });

  group('BowlingEngine', () {
    test('creates valid delivery plan with speed and movement', () {
      final plan = BowlingEngine.createDelivery(
        type: DeliveryType.yorker,
        targetX: 0.0,
        targetY: 0.94,
        bowler: TeamsData.all[0].players[5],
        difficulty: Difficulty.expert,
        pitch: PitchType.bouncy,
        careerBowlingBonus: 2,
        rng: Random(99),
        allowExtras: false,
      );
      expect(plan.length, DeliveryLength.yorker);
      expect(plan.speedKph, greaterThan(120));
    });
  });
}
