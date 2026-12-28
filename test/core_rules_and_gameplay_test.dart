import 'dart:convert';
import 'dart:math';

import 'package:cricketmania/core/data/achievements_data.dart';
import 'package:cricketmania/core/data/challenges_data.dart';
import 'package:cricketmania/core/data/cosmetics_data.dart';
import 'package:cricketmania/core/data/teams_data.dart';
import 'package:cricketmania/core/enums.dart';
import 'package:cricketmania/core/gameplay/ai_opponent.dart';
import 'package:cricketmania/core/gameplay/batting_engine.dart';
import 'package:cricketmania/core/gameplay/bowling_engine.dart';
import 'package:cricketmania/core/gameplay/delivery_trajectory.dart';
import 'package:cricketmania/core/gameplay/fielding_sim.dart';
import 'package:cricketmania/core/models.dart';
import 'package:cricketmania/core/modes/career_manager.dart';
import 'package:cricketmania/core/modes/daily_challenge.dart';
import 'package:cricketmania/core/modes/tournament_manager.dart';
import 'package:cricketmania/core/rules/cricket_rules.dart';
import 'package:cricketmania/game/cricket_game.dart';
import 'package:cricketmania/services/game_store.dart';
import 'package:cricketmania/services/persistence_service.dart';
import 'package:cricketmania/services/share_service.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

DeliveryOutcome _makeOutcome({
  int runs = 0,
  ExtraType extra = ExtraType.none,
  int extraRuns = 0,
  bool isWicket = false,
  DismissalType? dismissalType,
  TimingRating timing = TimingRating.good,
}) {
  return DeliveryOutcome(
    runsOffBat: runs,
    extraType: extra,
    extraRuns: extraRuns,
    isWicket: isWicket,
    dismissalType: dismissalType,
    timing: timing,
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
  test(
    'equipment eligibility is enforced before persisting a selection',
    () async {
      SharedPreferences.setMockInitialValues({});
      final store = GameStore();
      await store.init();
      await store.equipBat('bat_gold');
      await store.equipBat('jersey_team');
      expect(store.snapshot.equippedBatId, 'bat_classic');
      store.snapshot.career.xp = 1500;
      await store.equipBat('bat_gold');
      expect((await PersistenceService().load()).equippedBatId, 'bat_gold');
      store.dispose();
    },
  );
  test('a preset chase ends on its exact ball limit', () {
    final innings = InningsState(
      battingTeam: TeamsData.all[0],
      bowlingTeam: TeamsData.all[1],
      maxBalls: 5,
      maxWickets: 2,
      targetRuns: 20,
    );
    innings.applyOutcome(_makeOutcome(extra: ExtraType.wide, extraRuns: 1));
    for (var i = 0; i < 5; i++) {
      expect(innings.applyOutcome(_makeOutcome()), isTrue);
    }
    expect(innings.isComplete, isTrue);
    expect(innings.totalRuns, 1);
    expect(innings.applyOutcome(_makeOutcome(runs: 6)), isFalse);
  });

  test(
    'no-ball itself shields the stumps and keeps the following free hit',
    () {
      final innings = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 6,
        maxWickets: 2,
      );
      innings.applyOutcome(
        _makeOutcome(
          extra: ExtraType.noBall,
          extraRuns: 1,
          isWicket: true,
          dismissalType: DismissalType.bowled,
        ),
      );
      expect(innings.wickets, 0);
      expect(innings.legalBalls, 0);
      expect(innings.nextBallIsFreeHit, isTrue);
      innings.applyOutcome(
        _makeOutcome(isWicket: true, dismissalType: DismissalType.runOut),
      );
      expect(innings.wickets, 1);
      expect(innings.currentBowlerStats.wickets, 0);
      expect(innings.nextBallIsFreeHit, isFalse);
    },
  );

  test('bounce, swing, crease classification and release share one plan', () {
    DeliveryPlan plan(double release) => BowlingEngine.createDelivery(
      type: DeliveryType.inswing,
      targetX: 0.42,
      targetY: 0.92,
      bowler: TeamsData.all[1].players[5],
      difficulty: Difficulty.legend,
      pitch: PitchType.balanced,
      careerBowlingBonus: 0,
      rng: Random(18),
      releaseQuality: release,
    );
    final accurate = plan(1);
    final rushed = plan(0);
    expect(accurate.isNoBall, isFalse);
    expect(rushed.isNoBall, isTrue);
    expect(
      (accurate.targetX - 0.42).abs(),
      lessThan((rushed.targetX - 0.42).abs()),
    );
    final bounce = DeliveryTrajectory.sample(
      accurate,
      DeliveryTrajectory.bounceTime(accurate),
    );
    expect(bounce.$1, closeTo(accurate.targetX, 1e-6));
    expect(bounce.$2, closeTo(accurate.targetY, 1e-6));
    expect(bounce.$3, closeTo(0, 1e-6));
    final contact = DeliveryTrajectory.sample(
      accurate,
      DeliveryTrajectory.contactTime,
    );
    expect(BowlingEngine.classifyLine(contact.$1), accurate.line);
    expect(DeliveryTrajectory.hitsStumps(accurate), isFalse);
  });

  test('fielders cannot catch identical hits when placed too far away', () {
    FieldingEval shot(double angle) => FieldingSim.evaluateHit(
      angle: angle,
      distance: 0.88,
      apexHeight: 0.8,
      shotType: ShotType.lofted,
      difficulty: Difficulty.legend,
      rng: Random(6),
    );
    expect(shot(-0.32).isCaught, isTrue);
    expect(shot(pi).isCaught, isFalse);
  });

  test(
    'daily retries retain the assigned day, target and delivery sequence seed',
    () {
      final challenge = DailyChallengeGenerator.forDate(DateTime(2026, 12, 27));
      final retry = challenge.newAttempt();
      expect(retry.matchId, isNot(challenge.matchId));
      expect(retry.dailyDateKey, '2026-12-27');
      expect(retry.seed, challenge.seed);
      expect(retry.presetTarget, challenge.presetTarget);
      expect(retry.titleOverride, challenge.titleOverride);
    },
  );

  test(
    'all-out NRR and saved equal scores use the full quota and shared points',
    () {
      final cup = TournamentManager.createNew(
        playerTeamId: TeamsData.all[0].id,
        difficulty: Difficulty.pro,
        overs: 5,
      );
      final fixture = cup.fixtures.first
        ..played = true
        ..scoreA = 50
        ..scoreB = 50
        ..wicketsA = 10
        ..wicketsB = 2
        ..ballsA = 20
        ..ballsB = 30;
      fixture.winnerId = fixture.teamAId;
      final row = TournamentManager.calculateStandings(cup)
          .firstWhere((r) => r.teamId == fixture.teamAId);
      expect(row.points, 1);
      expect(row.tied, 1);
      expect(row.ballsFaced, 30);
      expect(row.netRunRate, closeTo(0, 1e-6));
    },
  );

  test('bowling run-up commits a single release despite repeat taps', () {
    final game = CricketGame(isBowlingMode: true);
    var calls = 0;
    game.startBowlingRunUp(Difficulty.pro, () => calls++);
    for (var i = 0; i < 75; i++) {
      game.update(0.01);
    }
    game.timeBowlingRelease();
    final quality = game.releaseQuality;
    expect(quality, greaterThan(0.9));
    game.update(0.05);
    game.timeBowlingRelease();
    expect(game.releaseQuality, quality);
    // The match controller moves the game to ball in flight after release.
    for (var i = 0; i < 22; i++) {
      if (calls == 0) game.update(0.025);
    }
    expect(calls, 1);
  });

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
      expect(inn.runRate, closeTo(12.0, 0.01));
      expect(inn.currentStriker.id, isNot(initialStriker));
      expect(inn.currentBowler.id, isNot(initialBowler));
    });

    test('rotates strike on odd runs and preserves strike on even runs', () {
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
      inn.applyOutcome(_makeOutcome(runs: 4));
      expect(inn.currentStriker.id, s2);
      inn.applyOutcome(_makeOutcome(runs: 3));
      expect(inn.currentStriker.id, s1);
    });

    test(
      'odd run on 6th ball swaps twice returning original batter to strike',
      () {
        final inn = InningsState(
          battingTeam: TeamsData.all[0],
          bowlingTeam: TeamsData.all[1],
          maxBalls: 12,
          maxWickets: 10,
        );
        final s1 = inn.currentStriker.id;
        for (var i = 0; i < 5; i++) {
          inn.applyOutcome(_makeOutcome(runs: 0));
        }
        inn.applyOutcome(_makeOutcome(runs: 1));
        expect(inn.currentStriker.id, s1);
      },
    );

    test('handles wides, no-balls, and free-hit protection rules', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 6,
        maxWickets: 10,
      );

      inn.applyOutcome(_makeOutcome(extra: ExtraType.wide, extraRuns: 1));
      expect(inn.legalBalls, 0);
      expect(inn.wides, 1);
      expect(inn.totalRuns, 1);

      inn.applyOutcome(
        _makeOutcome(extra: ExtraType.noBall, extraRuns: 1, runs: 2),
      );
      expect(inn.legalBalls, 0);
      expect(inn.noBalls, 1);
      expect(inn.totalRuns, 4);
      expect(inn.nextBallIsFreeHit, isTrue);

      for (final d in [
        DismissalType.bowled,
        DismissalType.caught,
        DismissalType.lbw,
        DismissalType.stumped,
      ]) {
        final testInn = InningsState(
          battingTeam: TeamsData.all[0],
          bowlingTeam: TeamsData.all[1],
          maxBalls: 6,
          maxWickets: 10,
        );
        testInn.applyOutcome(
          _makeOutcome(extra: ExtraType.noBall, extraRuns: 1),
        );
        testInn.applyOutcome(_makeOutcome(isWicket: true, dismissalType: d));
        expect(testInn.wickets, 0, reason: '$d must not dismiss on free hit');
      }

      inn.applyOutcome(
        _makeOutcome(isWicket: true, dismissalType: DismissalType.bowled),
      );
      expect(inn.wickets, 0);
      expect(inn.nextBallIsFreeHit, isFalse);

      inn.applyOutcome(_makeOutcome(extra: ExtraType.noBall, extraRuns: 1));
      inn.applyOutcome(
        _makeOutcome(isWicket: true, dismissalType: DismissalType.runOut),
      );
      expect(inn.wickets, 1);
    });

    test(
      'tracks required run rate, boundaries, milestones and consecutive sixes',
      () {
        final inn = InningsState(
          battingTeam: TeamsData.all[0],
          bowlingTeam: TeamsData.all[1],
          maxBalls: 18,
          maxWickets: 10,
          targetRuns: 60,
        );
        expect(inn.requiredRunRate, closeTo(20.0, 0.01));
        for (var i = 0; i < 9; i++) {
          inn.applyOutcome(_makeOutcome(runs: 6));
        }
        expect(inn.sixes, 9);
        expect(inn.maxConsecutiveSixes, 9);
        // After 6 balls end-of-over swaps strike: opener A has 36, opener B has 18
        expect(inn.ballsToFifty, isNull);
        expect(inn.runsNeeded, 6);
        inn.applyOutcome(_makeOutcome(runs: 6));
        expect(inn.targetReached, isTrue);
        expect(inn.isComplete, isTrue);
        expect(inn.applyOutcome(_makeOutcome(runs: 4)), isFalse);
      },
    );

    test('records ballsToFifty when a single batter passes 50', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 24,
        maxWickets: 10,
      );
      // 5 sixes + single (keeps strike after over swap!) + 4 sixes = 55 off 10 balls
      for (var i = 0; i < 5; i++) {
        inn.applyOutcome(_makeOutcome(runs: 6));
      }
      inn.applyOutcome(_makeOutcome(runs: 1));
      for (var i = 0; i < 4; i++) {
        inn.applyOutcome(_makeOutcome(runs: 6));
      }
      expect(inn.ballsToFifty, 10);
    });

    test('super over terminates at 2 wickets and records fall of wickets', () {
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
      expect(inn.completedPartnerships.length, 2);
    });

    test('prevents negative runs and invalid post-innings scoring', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 6,
        maxWickets: 1,
      );
      inn.applyOutcome(_makeOutcome(runs: -5, extraRuns: -2));
      expect(inn.totalRuns, 0);
      inn.applyOutcome(
        _makeOutcome(isWicket: true, dismissalType: DismissalType.lbw),
      );
      expect(inn.isComplete, isTrue);
      expect(inn.applyOutcome(_makeOutcome(runs: 6)), isFalse);
    });

    test('tracks bowler economy and dot balls accurately', () {
      final inn = InningsState(
        battingTeam: TeamsData.all[0],
        bowlingTeam: TeamsData.all[1],
        maxBalls: 6,
        maxWickets: 10,
      );
      final bw = inn.currentBowlerStats;
      inn.applyOutcome(_makeOutcome(runs: 0));
      inn.applyOutcome(_makeOutcome(runs: 0));
      inn.applyOutcome(_makeOutcome(runs: 4));
      inn.applyOutcome(_makeOutcome(runs: 0));
      inn.applyOutcome(_makeOutcome(runs: 2));
      inn.applyOutcome(_makeOutcome(runs: 0));
      expect(bw.dotBalls, 4);
      expect(bw.runsConceded, 6);
      expect(bw.economy, closeTo(6.0, 0.01));
    });
  });

  group('Batting, Bowling, Fielding & Balance Simulations', () {
    test('timing windows tighten progressively from Rookie to Legend', () {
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
          difficulty: Difficulty.pro,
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
          deltaSeconds: -0.24,
          difficulty: Difficulty.pro,
        ),
        TimingRating.early,
      );
      expect(
        BattingEngine.classifyTiming(
          deltaSeconds: 0.24,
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

    test('perfect timing significantly outperforms early/missed input', () {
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

    test('six outcome always carries boundary distance >= 1.0', () {
      final rng = Random(99);
      final batter = TeamsData.all[0].players.first;
      final bowler = TeamsData.all[1].players[5];
      for (var i = 0; i < 80; i++) {
        final d = AiOpponent.planAiDelivery(
          bowler: bowler,
          difficulty: Difficulty.rookie,
          pitch: PitchType.batting,
          ballsRemaining: 6,
          rng: rng,
          allowExtras: false,
        );
        final out = BattingEngine.resolveShot(
          delivery: d,
          shotType: ShotType.lofted,
          direction: ShotDirection.straight,
          timing: TimingRating.perfect,
          batter: batter,
          bowler: bowler,
          difficulty: Difficulty.rookie,
          pitch: PitchType.batting,
          isFreeHit: false,
          careerBattingBonus: 0,
          careerPowerBonus: 0,
          rng: rng,
        );
        if (out.isSix) expect(out.ballDistance, greaterThanOrEqualTo(1.0));
        if (out.isFour) expect(out.ballDistance, greaterThanOrEqualTo(0.94));
      }
    });

    test('fielding simulation places 9 fielders and detects clean sixes', () {
      expect(FieldingSim.defaultField.length, 9);
      final eval = FieldingSim.evaluateHit(
        angle: 0.0,
        distance: 1.25,
        apexHeight: 0.85,
        difficulty: Difficulty.pro,
        shotType: ShotType.lofted,
        rng: Random(1),
      );
      expect(eval.isCaught, isFalse);
      expect(eval.runs, 6);
    });

    test('bowling engine creates distinct speeds and movement for all 10 delivery types', () {
      final bowler = TeamsData.all[0].players[5];
      for (final type in DeliveryType.values) {
        final plan = BowlingEngine.createDelivery(
          type: type,
          targetX: 0.0,
          targetY: type == DeliveryType.yorker
              ? 0.94
              : (type == DeliveryType.bouncer ? 0.36 : 0.68),
          bowler: bowler,
          difficulty: Difficulty.pro,
          pitch: PitchType.balanced,
          careerBowlingBonus: 0,
          rng: Random(42),
          allowExtras: false,
        );
        expect(plan.type, type);
        expect(plan.speedKph, inInclusiveRange(72.0, 152.0));
      }
    });

    test('pitch type influences spin swing and bouncy pace', () {
      final bowler = TeamsData.all[0].players[6];
      final spinBall = BowlingEngine.createDelivery(
        type: DeliveryType.offSpin,
        targetX: 0,
        targetY: 0.7,
        bowler: bowler,
        difficulty: Difficulty.pro,
        pitch: PitchType.spinning,
        careerBowlingBonus: 0,
        rng: Random(10),
        allowExtras: false,
      );
      final balBall = BowlingEngine.createDelivery(
        type: DeliveryType.offSpin,
        targetX: 0,
        targetY: 0.7,
        bowler: bowler,
        difficulty: Difficulty.pro,
        pitch: PitchType.balanced,
        careerBowlingBonus: 0,
        rng: Random(10),
        allowExtras: false,
      );
      expect(
        spinBall.swingAmount.abs(),
        greaterThan(balBall.swingAmount.abs()),
      );
    });

    test('deterministic AI match simulations produce valid states across difficulties', () {
      final rng = Random(777);
      for (var i = 0; i < 40; i++) {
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

  group('CricketGame Animation State Machine', () {
    test(
      'transitions cleanly idle -> runUp -> ballInFlight -> postHit -> idle',
      () {
        DeliveryOutcome? resolved;
        var readyCalls = 0;
        final game = CricketGame(
          onDeliveryResolved: (o) => resolved = o,
          onReadyForNextBall: () => readyCalls++,
        );
        game.onGameResize(Vector2(390, 844));
        final plan = BowlingEngine.createDelivery(
          type: DeliveryType.goodLength,
          targetX: 0,
          targetY: 0.7,
          bowler: TeamsData.all[1].players[5],
          difficulty: Difficulty.rookie,
          pitch: PitchType.batting,
          careerBowlingBonus: 0,
          rng: Random(4),
          allowExtras: false,
        );
        expect(game.phase, BallPhase.idle);
        game.enterReadyState();
        expect(game.phase, BallPhase.ready);
        game.startBattingDelivery(
          plan: plan,
          batter: TeamsData.all[0].players[0],
          bowler: TeamsData.all[1].players[5],
          difficulty: Difficulty.rookie,
          isFreeHit: false,
          careerBattingBonus: 0,
          careerPowerBonus: 0,
          rng: Random(4),
        );
        expect(game.flightDuration, greaterThanOrEqualTo(1.20));
        expect(game.phase, BallPhase.runUp);
        // Advance through runUp (0.56s)
        for (var i = 0; i < 14; i++) {
          game.update(0.05);
        }
        expect(game.phase, BallPhase.ballInFlight);
        // Press shortly before contact and confirm the swing is queued.
        while (game.phaseTime < game.flightDuration * 0.81) {
          game.update(0.01);
        }
        game.triggerShot(ShotType.grounded, ShotDirection.straight);
        // Second rapid tap must be ignored (no duplicate resolution!)
        game.triggerShot(ShotType.lofted, ShotDirection.pull);
        expect(game.phase, BallPhase.ballInFlight);
        expect(resolved, isNull);
        while (game.phase == BallPhase.ballInFlight) {
          game.update(0.01);
        }
        expect(game.phase, BallPhase.postHit);
        expect(resolved, isNull);
        game.skipCelebration();
        expect(resolved?.shotDirection, ShotDirection.straight);
        expect(game.phase, BallPhase.idle);
        expect(readyCalls, 1);
      },
    );

    test('setBowlingTarget clamps safely within pitch boundaries', () {
      final game = CricketGame(isBowlingMode: true);
      game.setBowlingTarget(5.0, -3.0);
      expect(game.bowlingTargetX, lessThanOrEqualTo(1.05));
      expect(game.bowlingTargetY, greaterThanOrEqualTo(0.35));
    });

    test('updateVisuals swaps theme, pitch, bat colors cleanly', () {
      final game = CricketGame();
      game.updateVisuals(
        stadiumTheme: StadiumTheme.dayStadium,
        pitchType: PitchType.spinning,
        batterColor: Colors.red,
        bowlerColor: Colors.blue,
        batId: 'bat_gold',
        reduced: true,
        bowlingMode: true,
      );
      expect(game.stadium, StadiumTheme.dayStadium);
      expect(game.pitch, PitchType.spinning);
      expect(game.reducedMotion, isTrue);
      expect(game.isBowlingMode, isTrue);
    });
  });

  group('Game Modes, Data & Save Migration (v1 -> v2)', () {
    test('has 8 teams, 32 chase scenarios, 28 achievements and cosmetics', () {
      expect(TeamsData.all.length, 8);
      expect(ChallengesData.all.length, greaterThanOrEqualTo(30));
      expect(AchievementsData.all.length, greaterThanOrEqualTo(25));
      expect(CosmeticsData.all.length, greaterThanOrEqualTo(10));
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
      'v1.0.0 save schema migrates seamlessly to v2 without losing progress',
      () async {
        final v1Json = {
          'schemaVersion': 1,
          'settings': {
            'sfxEnabled': false,
            'musicEnabled': false,
            'hapticsEnabled': true,
            'reducedMotion': true,
            'leftHandedControls': true,
            'defaultDifficulty': 2,
            'preferredStadium': 0,
          },
          'career': {
            'xp': 850,
            'battingBonus': 3,
            'powerBonus': 2,
            'bowlingBonus': 1,
            'skillPoints': 2,
            'careerMatches': 12,
            'careerWins': 9,
            'careerRuns': 420,
            'careerWickets': 14,
            'careerSixes': 25,
            'careerFours': 38,
          },
          'stats': {
            'totalMatches': 15,
            'totalWins': 11,
            'totalRuns': 540,
            'highestInnings': 72,
          },
          'profiles': [
            {
              'id': 'vedant_1',
              'name': 'Vedant',
              'favoriteTeamId': 'hyd',
              'matchesPlayed': 15,
              'wins': 11,
            },
          ],
          'activeProfileId': 'vedant_1',
          'unlockedAchievements': ['first_match', 'first_win', 'fifty_innings'],
          'chaseStars': {'c01': 3, 'c02': 2},
          'equippedBatId': 'bat_emerald',
          'equippedJerseyId': 'jersey_navy',
          'tutorialCompleted': true,
        };
        SharedPreferences.setMockInitialValues({
          'cricketmania_save_v1': jsonEncode(v1Json),
        });

        final service = PersistenceService();
        final migrated = await service.load();
        expect(migrated.schemaVersion, SaveSnapshot.currentVersion);
        expect(migrated.schemaVersion, 3);
        expect(migrated.career.xp, 850);
        expect(migrated.career.battingBonus, 3);
        expect(migrated.stats.totalMatches, 15);
        expect(migrated.stats.highestInnings, 72);
        expect(migrated.profiles.first.name, 'Vedant');
        expect(migrated.settings.sfxEnabled, isFalse);
        expect(migrated.settings.ambienceEnabled, isTrue);
        expect(migrated.settings.timingAssist, isTrue);
        expect(migrated.settings.defaultDifficulty, Difficulty.expert);
        expect(migrated.settings.leftHandedControls, isTrue);
        expect(migrated.chaseStars['c01'], 3);
        expect(migrated.equippedBatId, 'bat_emerald');
        expect(migrated.tutorialCompleted, isTrue);
      },
    );

    test(
      'tournament creates 2 groups, computes NRR, and advances to champion',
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

    test('career manager grants skill points on rank up and enforces cap', () {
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
      expect(
        CareerManager.progressToNextRank(career),
        inInclusiveRange(0.0, 1.0),
      );
    });

    test(
      'corrupted save recovery and duplicate reward prevention across modes',
      () async {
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
          headline: 'MATCH WON!',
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
        await store.recordMatchResult(summary);
        expect(store.snapshot.stats.totalMatches, 1);
        expect(store.snapshot.stats.totalRuns, 30);

        final formatted = ShareService.formatMatchResult(summary);
        expect(formatted, contains('CricketMania'));
        expect(formatted, contains('30/1'));
      },
    );

    test(
      'practice mode never mutates permanent stats or unlocks achievements',
      () async {
        SharedPreferences.setMockInitialValues({});
        final store = GameStore();
        await store.init();
        const practiceRes = MatchResultSummary(
          matchId: 'prac_1',
          mode: GameMode.practice,
          playerWon: true,
          isTie: false,
          headline: 'DONE',
          subtitle: '',
          playerScore: 100,
          playerWickets: 0,
          playerOvers: '5.0',
          opponentScore: 0,
          opponentWickets: 0,
          opponentOvers: '0.0',
          playerFours: 10,
          playerSixes: 10,
          highestIndividualScore: 100,
          bestBowlerWickets: 0,
          bestBowlerRuns: 0,
          xpEarned: 500,
          playerTeamName: 'HYD',
          opponentTeamName: 'MUM',
        );
        final unlocked = await store.recordMatchResult(practiceRes);
        expect(unlocked, isEmpty);
        expect(store.snapshot.stats.totalMatches, 0);
        expect(store.snapshot.career.xp, 0);
      },
    );
  });
}
