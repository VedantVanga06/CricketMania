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
  final double interceptDistance;
  final int nearestFielderIndex;

  const FieldingEval({
    required this.runs,
    required this.isCaught,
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
    FielderPos(label: 'Deep Third', angle: -1.72, radius: 0.84),
    FielderPos(label: 'Mid Wicket', angle: 0.82, radius: 0.54),
    FielderPos(label: 'Square Leg', angle: 1.38, radius: 0.50),
    FielderPos(label: 'Deep Mid Wkt', angle: 1.12, radius: 0.86),
    FielderPos(label: 'Fine Leg', angle: 1.75, radius: 0.82),
  ];

  static FieldingEval evaluateHit({
    required double angle,
    required double distance,
    required double apexHeight,
    required Difficulty difficulty,
    required ShotType shotType,
    required Random rng,
  }) {
    var bestIdx = 0;
    var bestDelta = 999.0;
    for (var i = 0; i < defaultField.length; i++) {
      final f = defaultField[i];
      var dAngle = (f.angle - angle).abs();
      if (dAngle > pi) dAngle = 2 * pi - dAngle;
      final dRad = (f.radius - distance).abs();
      final metric = dAngle * 0.65 + dRad * 0.55;
      if (metric < bestDelta) {
        bestDelta = metric;
        bestIdx = i;
      }
    }

    final fielder = defaultField[bestIdx];
    var angularGap = (fielder.angle - angle).abs();
    if (angularGap > pi) angularGap = 2 * pi - angularGap;

    // Catch check for lofted / edged aerial balls
    if (shotType == ShotType.lofted) {
      // Cleared the rope cleanly if distance is very high
      if (distance >= 1.04) {
        return FieldingEval(
          runs: 6,
          isCaught: false,
          interceptDistance: distance,
          nearestFielderIndex: bestIdx,
        );
      }
      final proximity = (1.0 - (angularGap / 0.55)).clamp(0.0, 1.0);
      final heightCatchFactor = apexHeight >= 0.30 && apexHeight <= 0.82
          ? 1.0
          : 0.6;
      final catchProb =
          (0.10 +
                  proximity * 0.44 * heightCatchFactor +
                  difficulty.aiSkill * 0.16)
              .clamp(0.05, 0.72);
      if (rng.nextDouble() < catchProb && distance >= 0.38) {
        return FieldingEval(
          runs: 0,
          isCaught: true,
          interceptDistance: min(0.95, distance),
          nearestFielderIndex: bestIdx,
        );
      }
    } else if (shotType == ShotType.grounded && apexHeight > 0.22) {
      // Mistimed aerial grounded shot can be caught inside the ring
      final catchProb =
          (0.06 +
                  (1.0 - min(1.0, angularGap)) * 0.18 +
                  difficulty.aiSkill * 0.08)
              .clamp(0.03, 0.34);
      if (rng.nextDouble() < catchProb) {
        return FieldingEval(
          runs: 0,
          isCaught: true,
          interceptDistance: min(0.65, distance),
          nearestFielderIndex: bestIdx,
        );
      }
    }

    // Boundary four if it pierces the gap or races past the rope
    if (distance >= 0.94 && (angularGap > 0.14 || distance >= 1.08)) {
      return FieldingEval(
        runs: 4,
        isCaught: false,
        interceptDistance: max(1.0, distance),
        nearestFielderIndex: bestIdx,
      );
    }

    // Ground fielding running outcomes
    if (distance < 0.24) {
      return FieldingEval(
        runs: 0,
        isCaught: false,
        interceptDistance: distance,
        nearestFielderIndex: bestIdx,
      );
    }
    if (distance < 0.46) {
      final runs = angularGap < 0.16 && difficulty != Difficulty.rookie ? 0 : 1;
      return FieldingEval(
        runs: runs,
        isCaught: false,
        interceptDistance: distance,
        nearestFielderIndex: bestIdx,
      );
    }
    if (distance < 0.76) {
      final runs = angularGap > 0.22 ? 2 : 1;
      return FieldingEval(
        runs: runs,
        isCaught: false,
        interceptDistance: min(0.84, distance),
        nearestFielderIndex: bestIdx,
      );
    }
    final runs = angularGap > 0.28 ? 3 : 2;
    return FieldingEval(
      runs: runs,
      isCaught: false,
      interceptDistance: min(0.95, distance),
      nearestFielderIndex: bestIdx,
    );
  }
}
