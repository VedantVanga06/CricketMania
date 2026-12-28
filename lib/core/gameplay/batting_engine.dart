import 'dart:math';

import '../enums.dart';
import '../models.dart';
import 'delivery_trajectory.dart';
import 'fielding_sim.dart';

/// Real-time skill-based batting outcome calculator.
/// Timing, shot selection, direction, delivery properties, batter attributes,
/// field placement, and difficulty all meaningfully influence results.
class BattingEngine {
  static TimingRating classifyTiming({
    required double deltaSeconds,
    required Difficulty difficulty,
  }) {
    final scale = difficulty.timingWindowScale;
    final absDelta = deltaSeconds.abs();
    if (absDelta <= 0.080 * scale) return TimingRating.perfect;
    if (absDelta <= 0.165 * scale) return TimingRating.good;
    if (absDelta <= 0.275 * scale) {
      return deltaSeconds < 0 ? TimingRating.early : TimingRating.late;
    }
    return TimingRating.missed;
  }

  static DeliveryOutcome resolveShot({
    required DeliveryPlan delivery,
    required ShotType shotType,
    required ShotDirection direction,
    required TimingRating timing,
    required PlayerData batter,
    required PlayerData bowler,
    required Difficulty difficulty,
    required PitchType pitch,
    required bool isFreeHit,
    required int careerBattingBonus,
    required int careerPowerBonus,
    required Random rng,
  }) {
    // Handle wide delivery left alone or chased
    if (delivery.isWide &&
        (timing != TimingRating.perfect || shotType == ShotType.defensive)) {
      return DeliveryOutcome(
        runsOffBat: 0,
        extraType: ExtraType.wide,
        extraRuns: 1,
        timing: timing,
        shotType: shotType,
        shotDirection: direction,
        deliveryType: delivery.type,
        deliveryLength: delivery.length,
        deliveryLine: delivery.line,
        ballAngle: 0.0,
        ballDistance: 0.2,
        ballApexHeight: 0.1,
        commentary: 'Wide ball! Extra run added.',
        isFreeHitDelivery: isFreeHit,
      );
    }

    final extraType = delivery.isNoBall ? ExtraType.noBall : ExtraType.none;
    final extraRuns = extraType == ExtraType.none ? 0 : 1;

    final effectiveBatting = (batter.batting + careerBattingBonus * 1.2).clamp(
      40.0,
      99.0,
    );
    final effectivePower = (batter.power + careerPowerBonus * 1.3).clamp(
      40.0,
      99.0,
    );
    final batterEdge = (effectiveBatting - bowler.bowling) / 100.0; // -0.5..0.5
    final suit = _shotSuitability(shotType, direction, delivery);
    final pitchBonus = pitch == PitchType.batting
        ? 0.07
        : (pitch == PitchType.spinning && delivery.type.isSpin ? -0.05 : 0.0);

    final protected = isFreeHit || delivery.isNoBall;
    if (timing == TimingRating.missed) {
      if (!protected && DeliveryTrajectory.hitsStumps(delivery)) {
        return DeliveryOutcome(
          runsOffBat: 0,
          isWicket: true,
          dismissalType: DismissalType.bowled,
          timing: timing,
          shotType: shotType,
          shotDirection: direction,
          deliveryType: delivery.type,
          deliveryLength: delivery.length,
          deliveryLine: delivery.line,
          ballAngle: 0,
          ballDistance: 0,
          ballApexHeight: 0,
          commentary: 'BOWLED! Through the gate.',
        );
      }

      return DeliveryOutcome(
        runsOffBat: 0,
        extraType: extraType,
        extraRuns: extraRuns,
        timing: timing,
        shotType: shotType,
        shotDirection: direction,
        deliveryType: delivery.type,
        deliveryLength: delivery.length,
        deliveryLine: delivery.line,
        ballAngle: 0,
        ballDistance: 0.08,
        ballApexHeight: 0.08,
        commentary: 'Beaten! Dot ball.',
        isFreeHitDelivery: isFreeHit,
      );
    }

    // Contact quality score 0..1.35
    final timingScore = switch (timing) {
      TimingRating.perfect => 0.94,
      TimingRating.good => 0.68,
      TimingRating.early => 0.38,
      TimingRating.late => 0.36,
      TimingRating.missed => 0.0,
    };

    final shotPowerFactor = switch (shotType) {
      ShotType.defensive => 0.28,
      ShotType.grounded => 0.77,
      ShotType.lofted => 0.89,
    };

    final quality =
        (timingScore +
                suit * 0.27 +
                batterEdge * 0.16 +
                pitchBonus +
                (rng.nextDouble() - 0.5) * 0.10)
            .clamp(0.05, 1.30);

    // Direction scatter based on timing
    final scatter = timing == TimingRating.perfect
        ? (rng.nextDouble() - 0.5) * 0.18
        : (timing == TimingRating.good
              ? (rng.nextDouble() - 0.5) * 0.38
              : (rng.nextDouble() - 0.5) * 0.78);
    final ballAngle = direction.fieldAngle + scatter;

    // Distance and height calculation
    final powerScale = 0.80 + (effectivePower - 40) / 145.0;
    final rawDistance = quality * shotPowerFactor * powerScale * 1.18;
    final apexHeight = shotType == ShotType.lofted
        ? (0.48 + quality * 0.42).clamp(0.28, 0.98)
        : (shotType == ShotType.grounded
              ? (0.05 +
                    (timing == TimingRating.early || timing == TimingRating.late
                        ? 0.23
                        : 0.02))
              : 0.04);

    if (shotType == ShotType.defensive) {
      final field = FieldingSim.evaluateHit(
        angle: ballAngle,
        distance: rawDistance,
        apexHeight: apexHeight,
        difficulty: difficulty,
        shotType: shotType,
        rng: rng,
        canBeCaught: false,
      );
      final runs = timing == TimingRating.perfect ? min(1, field.runs) : 0;
      return DeliveryOutcome(
        runsOffBat: runs,
        extraType: extraType,
        extraRuns: extraRuns,
        timing: timing,
        shotType: shotType,
        shotDirection: direction,
        deliveryType: delivery.type,
        deliveryLength: delivery.length,
        deliveryLine: delivery.line,
        ballAngle: ballAngle,
        ballDistance: field.interceptDistance,
        ballApexHeight: apexHeight,
        fielderIndex: field.nearestFielderIndex,
        commentary: runs == 1
            ? 'Soft hands into the gap. One run.'
            : 'Blocked. Dot ball.',
        isFreeHitDelivery: isFreeHit,
      );
    }

    // Consult lightweight fielding simulation
    final fieldEval = FieldingSim.evaluateHit(
      angle: ballAngle,
      distance: rawDistance,
      apexHeight: apexHeight,
      difficulty: difficulty,
      shotType: shotType,
      rng: rng,
      canBeCaught: !protected,
      attackRun: shotType == ShotType.lofted && timing == TimingRating.good,
    );

    if (fieldEval.runs == 6) {
      return DeliveryOutcome(
        runsOffBat: 6,
        extraType: extraType,
        extraRuns: extraRuns,
        timing: timing,
        shotType: shotType,
        shotDirection: direction,
        deliveryType: delivery.type,
        deliveryLength: delivery.length,
        deliveryLine: delivery.line,
        ballAngle: ballAngle,
        ballDistance: max(1.08, rawDistance),
        ballApexHeight: max(0.75, apexHeight),
        commentary: _sixCommentary(direction, timing),
        isFreeHitDelivery: isFreeHit,
      );
    }

    // Caught out!
    if (fieldEval.isCaught) {
      return DeliveryOutcome(
        runsOffBat: 0,
        extraType: extraType,
        extraRuns: extraRuns,
        isWicket: true,
        dismissalType: DismissalType.caught,
        wasCaught: true,
        timing: timing,
        shotType: shotType,
        shotDirection: direction,
        deliveryType: delivery.type,
        deliveryLength: delivery.length,
        deliveryLine: delivery.line,
        ballAngle: ballAngle,
        ballDistance: fieldEval.interceptDistance,
        fielderIndex: fieldEval.nearestFielderIndex,
        ballApexHeight: apexHeight,
        commentary: shotType == ShotType.lofted
            ? 'In the air... and CAUGHT in the deep!'
            : 'Mistimed edge... sharp catch!',
        isFreeHitDelivery: isFreeHit,
      );
    }

    // Clean four!
    if (fieldEval.runs == 4) {
      return DeliveryOutcome(
        runsOffBat: 4,
        extraType: extraType,
        extraRuns: extraRuns,
        timing: timing,
        shotType: shotType,
        shotDirection: direction,
        deliveryType: delivery.type,
        deliveryLength: delivery.length,
        deliveryLine: delivery.line,
        ballAngle: ballAngle,
        ballDistance: max(1.0, rawDistance),
        ballApexHeight: apexHeight,
        commentary: _fourCommentary(direction, timing),
        isFreeHitDelivery: isFreeHit,
      );
    }

    final runs = fieldEval.runs;
    final comment = switch (runs) {
      0 =>
        timing == TimingRating.perfect
            ? 'Struck well, straight to the fielder!'
            : 'Mistimed dot ball.',
      1 => 'Good placement for a single.',
      2 => 'Driven into the gap — easy two!',
      3 => 'Chased down near the rope! Three runs.',
      _ => 'Crisp batting!',
    };

    return DeliveryOutcome(
      runsOffBat: runs,
      extraType: extraType,
      extraRuns: extraRuns,
      isWicket: fieldEval.isRunOut,
      dismissalType: fieldEval.isRunOut ? DismissalType.runOut : null,
      timing: timing,
      shotType: shotType,
      shotDirection: direction,
      deliveryType: delivery.type,
      deliveryLength: delivery.length,
      deliveryLine: delivery.line,
      ballAngle: ballAngle,
      ballDistance: fieldEval.interceptDistance,
      fielderIndex: fieldEval.nearestFielderIndex,
      ballApexHeight: apexHeight,
      commentary: fieldEval.isRunOut
          ? 'Direct hit! Run out going for two.'
          : comment,
      isFreeHitDelivery: isFreeHit,
    );
  }

  /// Measures how well the chosen shot & direction match the delivery length/line.
  static double _shotSuitability(
    ShotType shotType,
    ShotDirection direction,
    DeliveryPlan delivery,
  ) {
    var score = 0.0;
    if (delivery.length == DeliveryLength.yorker) {
      if (shotType == ShotType.defensive) score += 0.45;
      if (shotType == ShotType.lofted) score -= 0.60;
    } else if (delivery.length == DeliveryLength.bouncer ||
        delivery.length == DeliveryLength.short) {
      if (direction == ShotDirection.pull ||
          direction == ShotDirection.hook ||
          direction == ShotDirection.cut) {
        score += 0.45;
      } else if (direction == ShotDirection.straight) {
        score -= 0.32;
      }
    } else if (delivery.length == DeliveryLength.full) {
      if (direction == ShotDirection.straight ||
          direction == ShotDirection.cover ||
          direction == ShotDirection.onDrive) {
        score += 0.40;
      }
    }
    if (delivery.type.isSpin && direction == ShotDirection.sweep) {
      score += 0.35;
    }
    if (delivery.line == DeliveryLine.outsideOff &&
        (direction == ShotDirection.cover || direction == ShotDirection.cut)) {
      score += 0.25;
    }
    if (delivery.line == DeliveryLine.legStump &&
        (direction == ShotDirection.onDrive ||
            direction == ShotDirection.pull ||
            direction == ShotDirection.sweep)) {
      score += 0.25;
    }
    return score.clamp(-0.6, 0.75);
  }

  static String _fourCommentary(ShotDirection dir, TimingRating timing) {
    if (timing == TimingRating.perfect) {
      return 'PURE CLASS! Racing to the boundary for FOUR!';
    }
    return 'Pierces the gap off the ${dir.label} — FOUR!';
  }

  static String _sixCommentary(ShotDirection dir, TimingRating timing) {
    if (timing == TimingRating.perfect) {
      return 'MONSTER SIX! Clean off the middle into orbit!';
    }
    return 'High and handsome over ${dir.label} — SIX!';
  }
}
