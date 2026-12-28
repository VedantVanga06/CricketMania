import 'dart:math';

import '../enums.dart';
import '../models.dart';

/// Samples one delivery in pitch coordinates, with height in player units.
class DeliveryTrajectory {
  static const contactTime = 0.88;
  static const contactDepth = 0.96;
  static const releaseLine = 0.28;
  static const stumpHalfWidth = 0.24;
  static const wideLine = 0.96;

  static double bounceTime(DeliveryPlan plan) =>
      plan.targetY / contactDepth * contactTime;

  static double creaseLine(double bounceLine, double movement) =>
      bounceLine + movement * 0.42;

  static bool hitsStumps(DeliveryPlan plan) =>
      plan.length != DeliveryLength.bouncer &&
      plan.length != DeliveryLength.short &&
      creaseLine(plan.targetX, plan.swingAmount).abs() <= stumpHalfWidth;

  static (double line, double depth, double height) sample(
    DeliveryPlan plan,
    double progress,
  ) {
    final t = progress.clamp(0.0, 1.0);
    final bounce = bounceTime(plan);
    final depth = t <= contactTime
        ? t / contactTime * contactDepth
        : contactDepth + (t - contactTime) / (1 - contactTime) * 0.18;
    if (t <= bounce) {
      final u = t / bounce;
      final curve = plan.type.isSpin ? 0.03 : plan.swingAmount * 0.22;
      return (
        releaseLine + (plan.targetX - releaseLine) * u - sin(pi * u) * curve,
        depth,
        (1 - u) * (0.90 + 0.48 * u),
      );
    }
    final u = ((t - bounce) / (contactTime - bounce)).clamp(0.0, 1.25);
    final rise = switch (plan.length) {
      DeliveryLength.yorker => 0.14,
      DeliveryLength.full => 0.37,
      DeliveryLength.goodLength => 0.60,
      DeliveryLength.short => 0.92,
      DeliveryLength.bouncer => 1.22,
    };
    return (
      plan.targetX + plan.swingAmount * 0.42 * u,
      depth,
      max(0, rise * u * (1.65 - u)),
    );
  }
}
