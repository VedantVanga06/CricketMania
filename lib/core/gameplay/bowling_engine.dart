import 'dart:math';

import '../enums.dart';
import '../models.dart';
import 'delivery_trajectory.dart';

class BowlingEngine {
  /// Builds a realistic delivery plan from chosen type, target marker, pitch & difficulty.
  static DeliveryPlan createDelivery({
    required DeliveryType type,
    required double targetX, // -1 (wide leg) .. 0 (middle) .. +1 (wide off)
    required double targetY, // 0.35 (short) .. 0.96 (yorker)
    required PlayerData bowler,
    required Difficulty difficulty,
    required PitchType pitch,
    required int careerBowlingBonus,
    required Random rng,
    bool allowExtras = true,
    double? releaseQuality,
  }) {
    final skill = ((bowler.bowling + careerBowlingBonus * 1.1) / 100.0).clamp(
      0.4,
      0.99,
    );
    final quality = (releaseQuality ?? 1.0).clamp(0.0, 1.0);
    final executionError = (1 - quality) * 0.56;
    final jitter = (1.0 - skill) * 0.18 + executionError;
    final actualX = (targetX + (rng.nextDouble() * 2 - 1) * jitter).clamp(
      -1.18,
      1.18,
    );
    final actualY = (targetY + (rng.nextDouble() * 2 - 1) * jitter * 0.36)
        .clamp(0.32, 0.95);

    final baseSpeed = _baseSpeedForType(type) * difficulty.speedMultiplier;
    final pitchSpeedMod = pitch == PitchType.bouncy
        ? 1.04
        : (pitch == PitchType.spinning ? 0.95 : 1.0);
    final speedKph = (baseSpeed * pitchSpeedMod + (skill - 0.7) * 14).clamp(
      72.0,
      152.0,
    );

    var swing = _baseSwingForType(type);
    if (pitch == PitchType.spinning && type.isSpin) {
      swing *= 1.45;
    }
    if (pitch == PitchType.bouncy && !type.isSpin) swing *= 1.22;

    final length = classifyLength(actualY);
    final atCrease = DeliveryTrajectory.creaseLine(actualX, swing);
    final line = classifyLine(atCrease);

    final isNoBall =
        allowExtras &&
        (releaseQuality == null
            ? rng.nextDouble() < 0.018
            : releaseQuality < 0.10);
    final isWide =
        allowExtras &&
        !isNoBall &&
        atCrease.abs() > DeliveryTrajectory.wideLine;

    return DeliveryPlan(
      type: type,
      length: length,
      line: line,
      speedKph: speedKph,
      swingAmount: swing,
      targetX: actualX,
      targetY: actualY,
      isWide: isWide,
      isNoBall: isNoBall,
    );
  }

  static double _baseSpeedForType(DeliveryType type) => switch (type) {
    DeliveryType.normalPace => 126,
    DeliveryType.fast => 142,
    DeliveryType.yorker => 136,
    DeliveryType.bouncer => 138,
    DeliveryType.goodLength => 130,
    DeliveryType.slower => 104,
    DeliveryType.inswing => 132,
    DeliveryType.outswing => 131,
    DeliveryType.offSpin => 86,
    DeliveryType.legSpin => 83,
  };

  static double _baseSwingForType(DeliveryType type) => switch (type) {
    DeliveryType.inswing => 0.55,
    DeliveryType.outswing => -0.55,
    DeliveryType.offSpin => 0.72,
    DeliveryType.legSpin => -0.78,
    DeliveryType.slower => 0.18,
    _ => 0.08,
  };

  static DeliveryLength classifyLength(double y) {
    if (y >= 0.89) return DeliveryLength.yorker;
    if (y <= 0.44) {
      return DeliveryLength.bouncer;
    }
    if (y >= 0.76) return DeliveryLength.full;
    if (y >= 0.56) return DeliveryLength.goodLength;
    return DeliveryLength.short;
  }

  static DeliveryLine classifyLine(double x) {
    if (x >= DeliveryTrajectory.wideLine) return DeliveryLine.wideOff;
    if (x >= 0.36) return DeliveryLine.outsideOff;
    if (x >= 0.12) return DeliveryLine.offStump;
    if (x > -0.12) return DeliveryLine.middle;
    if (x > -DeliveryTrajectory.wideLine) return DeliveryLine.legStump;
    return DeliveryLine.wideLeg;
  }
}
