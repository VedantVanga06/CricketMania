import 'dart:math';

import '../enums.dart';
import '../models.dart';
import '../rules/cricket_rules.dart';
import 'batting_engine.dart';
import 'bowling_engine.dart';

class AiOpponent {
  /// Chooses a smart delivery plan for the AI bowler.
  static DeliveryPlan planAiDelivery({
    required PlayerData bowler,
    required Difficulty difficulty,
    required PitchType pitch,
    required int ballsRemaining,
    required Random rng,
    bool allowExtras = true,
  }) {
    final pool = bowler.isSpinBowler
        ? [
            DeliveryType.offSpin,
            DeliveryType.legSpin,
            DeliveryType.slower,
            DeliveryType.goodLength,
          ]
        : [
            DeliveryType.normalPace,
            DeliveryType.fast,
            DeliveryType.goodLength,
            DeliveryType.inswing,
            DeliveryType.outswing,
            DeliveryType.slower,
            if (ballsRemaining <= 12) DeliveryType.yorker,
            DeliveryType.bouncer,
          ];

    final type = pool[rng.nextInt(pool.length)];
    final targetY = switch (type) {
      DeliveryType.yorker => 0.91 + rng.nextDouble() * 0.05,
      DeliveryType.bouncer => 0.36 + rng.nextDouble() * 0.09,
      DeliveryType.offSpin ||
      DeliveryType.legSpin => 0.62 + rng.nextDouble() * 0.18,
      _ => 0.56 + rng.nextDouble() * 0.28,
    };

    final targetX = difficulty == Difficulty.rookie
        ? (rng.nextBool() ? 1 : -1) * (0.27 + rng.nextDouble() * 0.25)
        : (rng.nextDouble() - 0.5) * 0.90;
    return BowlingEngine.createDelivery(
      type: type,
      targetX: targetX,
      targetY: targetY,
      bowler: bowler,
      difficulty: difficulty,
      pitch: pitch,
      careerBowlingBonus: 0,
      rng: rng,
      allowExtras: allowExtras,
    );
  }

  /// Simulates an AI batter's shot decision and timing against a delivery.
  static (ShotType, ShotDirection, TimingRating) decideAiShot({
    required DeliveryPlan delivery,
    required PlayerData batter,
    required Difficulty difficulty,
    required bool chasePressure,
    required Random rng,
  }) {
    if (delivery.isWide) {
      return (ShotType.defensive, ShotDirection.straight, TimingRating.missed);
    }
    final roll = rng.nextDouble();
    final yorker = delivery.length == DeliveryLength.yorker;
    final short =
        delivery.length == DeliveryLength.short ||
        delivery.length == DeliveryLength.bouncer;
    final attack = chasePressure ? 0.56 : 0.32;
    final ShotType shot = yorker && roll > (chasePressure ? 0.72 : 0.39)
        ? ShotType.defensive
        : roll < attack && !yorker
        ? ShotType.lofted
        : ShotType.grounded;

    final dir = short
        ? (delivery.line == DeliveryLine.outsideOff
              ? ShotDirection.cut
              : ShotDirection.pull)
        : switch (delivery.line) {
            DeliveryLine.outsideOff || DeliveryLine.wideOff =>
              rng.nextBool() ? ShotDirection.cover : ShotDirection.cut,
            DeliveryLine.legStump || DeliveryLine.wideLeg =>
              rng.nextBool() ? ShotDirection.onDrive : ShotDirection.pull,
            _ =>
              delivery.length == DeliveryLength.bouncer
                  ? ShotDirection.hook
                  : (delivery.type.isSpin && rng.nextDouble() < 0.35
                        ? ShotDirection.sweep
                        : ShotDirection.straight),
          };

    final skill = ((batter.batting / 100.0) * 0.65 + difficulty.aiSkill * 0.35)
        .clamp(0.28, 0.92);
    final execution =
        (skill + (yorker ? -0.11 : 0.04) - (delivery.swingAmount.abs() * 0.09))
            .clamp(0.2, 0.95);
    final tRoll = rng.nextDouble();
    final TimingRating timing;
    if (tRoll < execution * 0.40) {
      timing = TimingRating.perfect;
    } else if (tRoll < execution * 1.04) {
      timing = TimingRating.good;
    } else if (tRoll < 0.35 + execution * 0.70) {
      timing = rng.nextBool() ? TimingRating.early : TimingRating.late;
    } else {
      timing = TimingRating.missed;
    }

    return (shot, dir, timing);
  }

  /// Fast full-innings AI vs AI simulation (used for opposition innings & tournament fixtures).
  static InningsState simulateInnings({
    required TeamData battingTeam,
    required TeamData bowlingTeam,
    required int maxOvers,
    required int maxWickets,
    required Difficulty difficulty,
    required PitchType pitch,
    int? targetRuns,
    required Random rng,
  }) {
    final innings = InningsState(
      battingTeam: battingTeam,
      bowlingTeam: bowlingTeam,
      maxBalls: maxOvers * 6,
      maxWickets: maxWickets,
      targetRuns: targetRuns,
    );

    var safety = 0;
    while (!innings.isComplete && safety < maxOvers * 12 + 30) {
      safety++;
      final delivery = planAiDelivery(
        bowler: innings.currentBowler,
        difficulty: difficulty,
        pitch: pitch,
        ballsRemaining: innings.ballsRemaining,
        rng: rng,
      );
      final pressure = targetRuns != null && innings.requiredRunRate > 9.5;
      final (shot, dir, timing) = decideAiShot(
        delivery: delivery,
        batter: innings.currentStriker,
        difficulty: difficulty,
        chasePressure: pressure,
        rng: rng,
      );
      final outcome = BattingEngine.resolveShot(
        delivery: delivery,
        shotType: shot,
        direction: dir,
        timing: timing,
        batter: innings.currentStriker,
        bowler: innings.currentBowler,
        difficulty: difficulty,
        pitch: pitch,
        isFreeHit: innings.nextBallIsFreeHit,
        careerBattingBonus: 0,
        careerPowerBonus: 0,
        rng: rng,
      );
      innings.applyOutcome(outcome);
    }
    return innings;
  }
}
