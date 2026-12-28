import 'dart:math';

import '../enums.dart';

class FielderPos {
  final String label;
  final double angle; // radians, 0 straight down, - off side, + leg side
  final double radius; // 0..1 normalized to boundary rope

  const FielderPos({
    required this.label,
    required this.angle,
    required this.radius,
  });
}

class FieldingEval {
  final int runs;
  final bool isCaught;
  final bool isRunOut;
  final double interceptDistance;
  final int nearestFielderIndex;

  const FieldingEval({
    required this.runs,
    required this.isCaught,
    this.isRunOut = false,
    required this.interceptDistance,
    required this.nearestFielderIndex,
  });
}

class FieldingSim {
  /// Balanced 9-fielder attacking/defending arcade spread.
  static const List<FielderPos> defaultField = [
    FielderPos(label: 'Long Off', angle: -0.32, radius: 0.88),
    FielderPos(label: 'Long On', angle: 0.34, radius: 0.88),
    FielderPos(label: 'Extra Cover', angle: -0.78, radius: 0.56),
    FielderPos(label: 'Point', angle: -1.35, radius: 0.48),
    FielderPos(label: 'Deep Third', angle: -1.72, radius: 0.76),
    FielderPos(label: 'Mid Wicket', angle: 0.82, radius: 0.54),
    FielderPos(label: 'Square Leg', angle: 1.38, radius: 0.50),
    FielderPos(label: 'Deep Mid Wkt', angle: 1.12, radius: 0.86),
    FielderPos(label: 'Fine Leg', angle: 1.75, radius: 0.75),
  ];
  static final _locations = [
    for (final f in defaultField)
      (sin(f.angle) * f.radius, cos(f.angle) * f.radius),
  ];

  static FieldingEval evaluateHit({
    required double angle,
    required double distance,
    required double apexHeight,
    required Difficulty difficulty,
    required ShotType shotType,
    required Random rng,
    bool canBeCaught = true,
    bool attackRun = false,
  }) {
    final aerial = shotType == ShotType.lofted || apexHeight > 0.22;
    final flightTime = aerial
        ? 0.48 + apexHeight * 0.87
        : (0.91 - distance * 0.38).clamp(0.46, 0.86);
    final reaction = 0.26 - difficulty.aiSkill * 0.13;
    final speed = 0.39 + difficulty.aiSkill * 0.25;
    final x = sin(angle);
    final y = cos(angle);

    (int, double) nearestAt(double radius) {
      var index = 0;
      var gap = double.infinity;
      for (var i = 0; i < defaultField.length; i++) {
        final (fx, fy) = _locations[i];
        final dx = fx - x * radius;
        final dy = fy - y * radius;
        final distanceSquared = dx * dx + dy * dy;
        if (distanceSquared < gap) {
          index = i;
          gap = distanceSquared;
        }
      }
      return (index, sqrt(gap));
    }

    if (aerial && distance >= 1.0) {
      return FieldingEval(
        runs: 6,
        isCaught: false,
        interceptDistance: distance,
        nearestFielderIndex: -1,
      );
    }
    if (aerial && canBeCaught && distance > 0.25) {
      final (index, gap) = nearestAt(distance);
      final margin = min(0.38, (flightTime - reaction) * speed * 0.68) - gap;
      if (margin >= 0 &&
          (margin > 0.17 || rng.nextDouble() < 0.42 + margin * 3.1)) {
        return FieldingEval(
          runs: 0,
          isCaught: true,
          interceptDistance: distance,
          nearestFielderIndex: index,
        );
      }
    }

    final limit = min(distance, 1.0);
    var pickup = limit;
    var (index, gap) = nearestAt(limit);
    var pickupTime = flightTime + gap / speed;
    var intercepted = false;
    if (!aerial) {
      for (var i = 3; i <= 18; i++) {
        final radius = limit * i / 18;
        final t = 1 - sqrt((1 - radius / max(distance, 0.01)).clamp(0.0, 1.0));
        final ballTime = t * flightTime;
        final (candidate, separation) = nearestAt(radius);
        if (separation > max(0, ballTime - reaction) * speed + 0.035) {
          continue;
        }
        index = candidate;
        pickup = radius;
        pickupTime = ballTime;
        intercepted = true;
        break;
      }
    }

    if (distance >= 1.0 && !intercepted) {
      return const FieldingEval(
        runs: 4,
        isCaught: false,
        interceptDistance: 1,
        nearestFielderIndex: -1,
      );
    }

    final returnTime = pickupTime + 0.26 + pickup * 0.77;
    final runs = pickup < 0.23 ? 0 : (returnTime / 0.86).floor().clamp(0, 3);
    final runOut =
        attackRun &&
        runs == 1 &&
        returnTime >= 1.63 &&
        (difficulty == Difficulty.expert || difficulty == Difficulty.legend);
    return FieldingEval(
      runs: runs,
      isCaught: false,
      isRunOut: runOut,
      interceptDistance: pickup,
      nearestFielderIndex: index,
    );
  }
}
