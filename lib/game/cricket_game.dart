import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../core/data/cosmetics_data.dart';
import '../core/enums.dart';
import '../core/gameplay/batting_engine.dart';
import '../core/gameplay/fielding_sim.dart';
import '../core/models.dart';

enum BallPhase { idle, runUp, ballInFlight, postHit, resultPause }

class _Particle {
  Offset pos;
  Offset vel;
  Color color;
  double life;
  double maxLife;
  double radius;

  _Particle({
    required this.pos,
    required this.vel,
    required this.color,
    required this.maxLife,
    required this.radius,
  }) : life = maxLife;
}

class _FielderState {
  Offset normPos; // normalized (-1..1, -1..1) in oval space
  Offset homePos;
  Offset targetPos;
  bool chasing = false;

  _FielderState(this.homePos) : normPos = homePos, targetPos = homePos;
}

/// Core Flame 2D arcade cricket renderer and animation loop.
class CricketGame extends FlameGame {
  StadiumTheme stadium;
  PitchType pitch;
  Color batterJerseyColor;
  Color bowlerJerseyColor;
  Color batColor;
  bool reducedMotion;
  bool isBowlingMode;

  void Function(DeliveryOutcome outcome)? onDeliveryResolved;
  void Function()? onReadyForNextBall;
  void Function(TimingRating rating)? onSwingFeedback;

  CricketGame({
    this.stadium = StadiumTheme.nightStadium,
    this.pitch = PitchType.balanced,
    this.batterJerseyColor = const Color(0xFFFF6B2B),
    this.bowlerJerseyColor = const Color(0xFF1E88E5),
    String equippedBatId = 'bat_classic',
    this.reducedMotion = false,
    this.isBowlingMode = false,
    this.onDeliveryResolved,
    this.onReadyForNextBall,
    this.onSwingFeedback,
  }) : batColor = Color(CosmeticsData.byId(equippedBatId).primaryColorHex) {
    _initFielders();
  }

  // Ball & delivery state
  BallPhase phase = BallPhase.idle;
  DeliveryPlan? currentPlan;
  DeliveryOutcome? pendingOutcome;
  double phaseTime = 0.0;
  double flightDuration = 0.85;
  bool hasSwung = false;
  double swingAnim = 0.0; // 0..1
  ShotDirection lastShotDir = ShotDirection.straight;
  ShotType lastShotType = ShotType.grounded;
  double screenShake = 0.0;
  bool stumpsBroken = false;
  double bounceFlash = 0.0;

  // Player bowling aim target (normalized -1..1 x, 0.35..0.95 y)
  double bowlingTargetX = 0.0;
  double bowlingTargetY = 0.68;

  // Input buffer callbacks from Flutter HUD
  DeliveryPlan? _queuedDelivery;
  bool _outcomeDelivered = false;
  bool _isFreeHit = false;
  PlayerData? _batter;
  PlayerData? _bowler;
  Difficulty _difficulty = Difficulty.pro;
  int _careerBatBonus = 0;
  int _careerPowBonus = 0;
  Random _rng = Random(42);

  // Visual trails & particles (bounded for low memory)
  final List<Offset> _ballTrail = [];
  final List<_Particle> _particles = [];
  final List<_FielderState> _fielders = [];

  void _initFielders() {
    _fielders.clear();
    for (final f in FieldingSim.defaultField) {
      final pos = Offset(sin(f.angle) * f.radius, -cos(f.angle) * f.radius);
      _fielders.add(_FielderState(pos));
    }
  }

  void updateVisuals({
    required StadiumTheme stadiumTheme,
    required PitchType pitchType,
    required Color batterColor,
    required Color bowlerColor,
    required String batId,
    required bool reduced,
    required bool bowlingMode,
  }) {
    stadium = stadiumTheme;
    pitch = pitchType;
    batterJerseyColor = batterColor;
    bowlerJerseyColor = bowlerColor;
    batColor = Color(CosmeticsData.byId(batId).primaryColorHex);
    reducedMotion = reduced;
    isBowlingMode = bowlingMode;
  }

  void startBattingDelivery({
    required DeliveryPlan plan,
    required PlayerData batter,
    required PlayerData bowler,
    required Difficulty difficulty,
    required bool isFreeHit,
    required int careerBattingBonus,
    required int careerPowerBonus,
    required Random rng,
  }) {
    _queuedDelivery = plan;
    currentPlan = plan;
    _batter = batter;
    _bowler = bowler;
    _difficulty = difficulty;
    _isFreeHit = isFreeHit;
    _careerBatBonus = careerBattingBonus;
    _careerPowBonus = careerPowerBonus;
    _rng = rng;

    hasSwung = false;
    swingAnim = 0.0;
    stumpsBroken = false;
    pendingOutcome = null;
    _outcomeDelivered = false;
    _ballTrail.clear();
    for (final f in _fielders) {
      f.targetPos = f.homePos;
      f.chasing = false;
    }

    // Flight duration scales noticeably with ball speed (realistic arcade pacing)
    final speedNorm = ((plan.speedKph - 75) / 75).clamp(0.0, 1.0);
    flightDuration = 1.08 - speedNorm * 0.36; // 1.08s spin -> 0.72s express

    phase = BallPhase.runUp;
    phaseTime = 0.0;
  }

  /// Launches a pre-resolved outcome (used for bowling mode where player bowls to AI).
  void startPreResolvedDelivery({
    required DeliveryPlan plan,
    required DeliveryOutcome outcome,
  }) {
    currentPlan = plan;
    pendingOutcome = outcome;
    _outcomeDelivered = false;
    hasSwung = false;
    swingAnim = 0.0;
    stumpsBroken = false;
    _ballTrail.clear();
    final speedNorm = ((plan.speedKph - 75) / 75).clamp(0.0, 1.0);
    flightDuration = 1.02 - speedNorm * 0.32;
    phase = BallPhase.runUp;
    phaseTime = 0.0;
  }

  /// Player attempts a shot during batting mode.
  void triggerShot(ShotType shotType, ShotDirection direction) {
    if (isBowlingMode) return;
    if (phase != BallPhase.ballInFlight && phase != BallPhase.runUp) return;
    if (hasSwung) return;

    final plan = _queuedDelivery;
    if (plan == null || _batter == null || _bowler == null) return;

    // Ideal contact moment is ~92% through flight
    final progress = phase == BallPhase.runUp
        ? -0.35
        : (phaseTime / flightDuration);
    final deltaSeconds = (progress - 0.90) * flightDuration;

    final rating = BattingEngine.classifyTiming(
      deltaSeconds: deltaSeconds,
      difficulty: _difficulty,
    );

    hasSwung = true;
    swingAnim = 1.0;
    lastShotDir = direction;
    lastShotType = shotType;
    onSwingFeedback?.call(rating);

    final outcome = BattingEngine.resolveShot(
      delivery: plan,
      shotType: shotType,
      direction: direction,
      timing: rating,
      batter: _batter!,
      bowler: _bowler!,
      difficulty: _difficulty,
      pitch: pitch,
      isFreeHit: _isFreeHit,
      careerBattingBonus: _careerBatBonus,
      careerPowerBonus: _careerPowBonus,
      rng: _rng,
    );
    pendingOutcome = outcome;

    // If swung right near contact, jump straight to post-hit animation
    if (progress >= 0.72) {
      _enterPostHit(outcome);
    }
  }

  void skipCelebration() {
    if (phase == BallPhase.postHit || phase == BallPhase.resultPause) {
      if (!_outcomeDelivered && pendingOutcome != null) {
        _outcomeDelivered = true;
        onDeliveryResolved?.call(pendingOutcome!);
      }
      phase = BallPhase.idle;
      phaseTime = 0.0;
      onReadyForNextBall?.call();
    }
  }

  void setBowlingTarget(double normX, double normY) {
    bowlingTargetX = normX.clamp(-1.05, 1.05);
    bowlingTargetY = normY.clamp(0.35, 0.95);
  }

  void _enterPostHit(DeliveryOutcome outcome) {
    phase = BallPhase.postHit;
    phaseTime = 0.0;
    _ballTrail.clear();
    if (outcome.isWicket && outcome.dismissalType == DismissalType.bowled) {
      stumpsBroken = true;
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.80),
        const Color(0xFFF5C542),
        18,
      );
      if (!reducedMotion) screenShake = 9.0;
    } else if (outcome.isSix) {
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.30),
        const Color(0xFFF5C542),
        26,
      );
      if (!reducedMotion) screenShake = 6.0;
    } else if (outcome.isFour) {
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.34),
        const Color(0xFF19C37D),
        20,
      );
      if (!reducedMotion) screenShake = 4.0;
    }

    // Send nearest fielders chasing the ball
    final hitNorm = Offset(
      sin(outcome.ballAngle) * min(0.95, outcome.ballDistance),
      -cos(outcome.ballAngle) * min(0.95, outcome.ballDistance),
    );
    for (var i = 0; i < _fielders.length; i++) {
      final f = _fielders[i];
      if ((f.homePos - hitNorm).distance < 0.72) {
        f.targetPos = hitNorm;
        f.chasing = true;
      }
    }

    if (!_outcomeDelivered) {
      _outcomeDelivered = true;
      onDeliveryResolved?.call(outcome);
    }
  }

  void _spawnBurst(Offset origin, Color color, int count) {
    final limit = reducedMotion ? (count ~/ 3) : count;
    for (var i = 0; i < limit && _particles.length < 70; i++) {
      final angle = _rng.nextDouble() * 2 * pi;
      final speed = 60 + _rng.nextDouble() * 190;
      _particles.add(
        _Particle(
          pos: origin,
          vel: Offset(cos(angle) * speed, sin(angle) * speed - 40),
          color: i.isEven ? color : Colors.white,
          maxLife: 0.45 + _rng.nextDouble() * 0.45,
          radius: 2.5 + _rng.nextDouble() * 3.5,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final safeDt = min(dt, 0.05);
    phaseTime += safeDt;

    if (swingAnim > 0) {
      swingAnim = max(0.0, swingAnim - safeDt * 3.8);
    }
    if (bounceFlash > 0) {
      bounceFlash = max(0.0, bounceFlash - safeDt * 3.5);
    }
    if (screenShake > 0) {
      screenShake = max(0.0, screenShake - safeDt * 24.0);
    }

    // Update particles
    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= safeDt;
      p.pos += p.vel * safeDt;
      p.vel = Offset(p.vel.dx * 0.96, p.vel.dy + 220 * safeDt);
      if (p.life <= 0) _particles.removeAt(i);
    }

    // Move fielders smoothly
    for (final f in _fielders) {
      final diff = f.targetPos - f.normPos;
      final dist = diff.distance;
      if (dist > 0.008) {
        final step = min(dist, safeDt * (f.chasing ? 0.58 : 0.30));
        f.normPos += diff / dist * step;
      }
    }

    switch (phase) {
      case BallPhase.idle:
        break;
      case BallPhase.runUp:
        if (phaseTime >= 0.42) {
          phase = BallPhase.ballInFlight;
          phaseTime = 0.0;
        }
        break;
      case BallPhase.ballInFlight:
        final progress = (phaseTime / flightDuration).clamp(0.0, 1.0);
        final bounceT = currentPlan?.targetY ?? 0.68;
        if ((progress - bounceT).abs() < 0.04) {
          bounceFlash = 1.0;
        }
        if (progress >= 0.92 && hasSwung && pendingOutcome != null) {
          _enterPostHit(pendingOutcome!);
          break;
        }
        if (isBowlingMode && progress >= 0.88 && pendingOutcome != null) {
          hasSwung = true;
          swingAnim = 1.0;
          lastShotDir = pendingOutcome!.shotDirection;
          lastShotType = pendingOutcome!.shotType;
          _enterPostHit(pendingOutcome!);
          break;
        }
        if (progress >= 1.0) {
          if (pendingOutcome == null &&
              _queuedDelivery != null &&
              _batter != null &&
              _bowler != null) {
            final outcome = BattingEngine.resolveShot(
              delivery: _queuedDelivery!,
              shotType: ShotType.defensive,
              direction: ShotDirection.straight,
              timing: TimingRating.missed,
              batter: _batter!,
              bowler: _bowler!,
              difficulty: _difficulty,
              pitch: pitch,
              isFreeHit: _isFreeHit,
              careerBattingBonus: _careerBatBonus,
              careerPowerBonus: _careerPowBonus,
              rng: _rng,
            );
            pendingOutcome = outcome;
            onSwingFeedback?.call(TimingRating.missed);
          }
          if (pendingOutcome != null) {
            _enterPostHit(pendingOutcome!);
          } else {
            phase = BallPhase.idle;
          }
        }
        break;
      case BallPhase.postHit:
        final dur =
            (pendingOutcome?.isSix == true || pendingOutcome?.isFour == true)
            ? 1.15
            : (pendingOutcome?.isWicket == true ? 1.05 : 0.82);
        if (phaseTime >= dur) {
          phase = BallPhase.idle;
          phaseTime = 0.0;
          onReadyForNextBall?.call();
        }
        break;
      case BallPhase.resultPause:
        if (phaseTime >= 0.45) {
          phase = BallPhase.idle;
          onReadyForNextBall?.call();
        }
        break;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;
    if (w <= 0 || h <= 0) return;

    canvas.save();
    if (screenShake > 0.2 && !reducedMotion) {
      final dx = (_rng.nextDouble() - 0.5) * screenShake;
      final dy = (_rng.nextDouble() - 0.5) * screenShake;
      canvas.translate(dx, dy);
    }

    _drawStadium(canvas, w, h);
    _drawPitch(canvas, w, h);
    _drawFielders(canvas, w, h);
    _drawBowlingTarget(canvas, w, h);
    _drawBowlerAndStumps(canvas, w, h);
    _drawTimingRing(canvas, w, h);
    _drawBall(canvas, w, h);
    _drawBatsman(canvas, w, h);
    _drawParticles(canvas);

    canvas.restore();
  }

  void _drawStadium(Canvas canvas, double w, double h) {
    final horizonY = h * 0.28;

    // Sky gradient based on stadium theme
    final skyColors = switch (stadium) {
      StadiumTheme.dayStadium => [
        const Color(0xFF2B7BC2),
        const Color(0xFF7EC5F0),
      ],
      StadiumTheme.nightStadium => [
        const Color(0xFF070E1E),
        const Color(0xFF16284A),
      ],
      StadiumTheme.localGround => [
        const Color(0xFF3E4A6D),
        const Color(0xFFD98E54),
      ],
    };
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, horizonY + 20),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: skyColors,
        ).createShader(Rect.fromLTWH(0, 0, w, horizonY + 20)),
    );

    // Crowd stands arc
    final standColor = switch (stadium) {
      StadiumTheme.dayStadium => const Color(0xFF1E3254),
      StadiumTheme.nightStadium => const Color(0xFF0F1B33),
      StadiumTheme.localGround => const Color(0xFF2E4735),
    };
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY - 26, w, 46),
      Paint()..color = standColor,
    );

    // Subtle crowd dots
    final crowdPaint = Paint();
    for (var i = 0; i < 28; i++) {
      final cx = (i + 0.5) * (w / 28);
      final cy = horizonY - 12 + (i % 3) * 7;
      crowdPaint.color = (i % 5 == 0)
          ? const Color(0xFFFF6B2B).withValues(alpha: 0.45)
          : (i % 3 == 0
                ? const Color(0xFFF5C542).withValues(alpha: 0.38)
                : Colors.white.withValues(alpha: 0.22));
      canvas.drawCircle(Offset(cx, cy), 3.0, crowdPaint);
    }

    // Floodlights for Night Arena
    if (stadium == StadiumTheme.nightStadium) {
      for (final lx in [w * 0.14, w * 0.86]) {
        canvas.drawRect(
          Rect.fromLTWH(lx - 4, horizonY - 68, 8, 56),
          Paint()..color = const Color(0xFF2B3E63),
        );
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(
              center: Offset(lx, horizonY - 70),
              width: 32,
              height: 14,
            ),
            const Radius.circular(4),
          ),
          Paint()..color = const Color(0xFFFFF3C4),
        );
        canvas.drawCircle(
          Offset(lx, horizonY - 70),
          36,
          Paint()..color = const Color(0xFFFFE082).withValues(alpha: 0.12),
        );
      }
    }

    // Outfield turf gradient
    final turfColors = switch (stadium) {
      StadiumTheme.dayStadium => [
        const Color(0xFF1F7A42),
        const Color(0xFF289652),
      ],
      StadiumTheme.nightStadium => [
        const Color(0xFF124F3A),
        const Color(0xFF1A6E4D),
      ],
      StadiumTheme.localGround => [
        const Color(0xFF3E6F3A),
        const Color(0xFF568B46),
      ],
    };
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY, w, h - horizonY),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: turfColors,
        ).createShader(Rect.fromLTWH(0, horizonY, w, h - horizonY)),
    );

    // Mowing stripes
    final stripePaint = Paint()..color = Colors.white.withValues(alpha: 0.045);
    for (var i = 0; i < 6; i++) {
      final sy = horizonY + i * ((h - horizonY) / 6);
      if (i.isEven) {
        canvas.drawRect(
          Rect.fromLTWH(0, sy, w, (h - horizonY) / 6),
          stripePaint,
        );
      }
    }

    // Outer boundary rope oval
    final ovalRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.56),
      width: w * 0.94,
      height: h * 0.56,
    );
    canvas.drawOval(
      ovalRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..color = Colors.white.withValues(alpha: 0.65),
    );

    // 30-yard inner circle (dashed hint)
    final innerRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.56),
      width: w * 0.54,
      height: h * 0.30,
    );
    canvas.drawOval(
      innerRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = Colors.white.withValues(alpha: 0.25),
    );
  }

  void _drawPitch(Canvas canvas, double w, double h) {
    final topW = w * 0.12;
    final botW = w * 0.29;
    final topY = h * 0.34;
    final botY = h * 0.85;

    final path = Path()
      ..moveTo(w * 0.5 - topW / 2, topY)
      ..lineTo(w * 0.5 + topW / 2, topY)
      ..lineTo(w * 0.5 + botW / 2, botY)
      ..lineTo(w * 0.5 - botW / 2, botY)
      ..close();

    final pitchColor = switch (pitch) {
      PitchType.balanced => const Color(0xFFD1B384),
      PitchType.bouncy => const Color(0xFFC2B986),
      PitchType.spinning => const Color(0xFFC59F6E),
      PitchType.batting => const Color(0xFFD9C093),
    };
    canvas.drawPath(path, Paint()..color = pitchColor);

    // Crease lines
    final creasePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.82)
      ..strokeWidth = 2.0;
    // Bowler crease
    canvas.drawLine(
      Offset(w * 0.5 - topW * 0.62, topY + 18),
      Offset(w * 0.5 + topW * 0.62, topY + 18),
      creasePaint,
    );
    // Batter popping crease
    canvas.drawLine(
      Offset(w * 0.5 - botW * 0.62, botY - 40),
      Offset(w * 0.5 + botW * 0.62, botY - 40),
      creasePaint,
    );
  }

  void _drawFielders(Canvas canvas, double w, double h) {
    final center = Offset(w * 0.5, h * 0.55);
    final rx = w * 0.43;
    final ry = h * 0.24;

    for (final f in _fielders) {
      final px = center.dx + f.normPos.dx * rx;
      final py = center.dy + f.normPos.dy * ry;
      // Keep fielders below horizon
      final safeY = max(h * 0.30, py);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(px, safeY + 8), width: 12, height: 5),
        Paint()..color = Colors.black.withValues(alpha: 0.26),
      );
      canvas.drawCircle(
        Offset(px, safeY),
        5.5,
        Paint()..color = bowlerJerseyColor,
      );
      canvas.drawCircle(
        Offset(px, safeY - 6.5),
        3.4,
        Paint()..color = const Color(0xFFFFD6B0),
      );
    }
  }

  void _drawBowlingTarget(Canvas canvas, double w, double h) {
    if (!isBowlingMode) return;
    final pt = _pitchToScreen(bowlingTargetX, bowlingTargetY, w, h);
    canvas.drawOval(
      Rect.fromCenter(center: pt, width: 30, height: 14),
      Paint()..color = const Color(0xFFFF6B2B).withValues(alpha: 0.35),
    );
    canvas.drawOval(
      Rect.fromCenter(center: pt, width: 30, height: 14),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFFFF6B2B),
    );
  }

  void _drawBowlerAndStumps(Canvas canvas, double w, double h) {
    final topY = h * 0.34;
    final botY = h * 0.85;

    // Far stumps (bowler end)
    final stumpPaint = Paint()
      ..color = const Color(0xFFFFF3CD)
      ..strokeWidth = 2.2;
    for (final dx in [-5.0, 0.0, 5.0]) {
      canvas.drawLine(
        Offset(w * 0.5 + dx, topY + 2),
        Offset(w * 0.5 + dx, topY + 20),
        stumpPaint,
      );
    }

    // Animated bowler figure
    final runUpT = phase == BallPhase.runUp
        ? (phaseTime / 0.42).clamp(0.0, 1.0)
        : 1.0;
    final bowlerY = topY - 18 + runUpT * 28;
    final armRaise = phase == BallPhase.runUp ? sin(runUpT * pi) * 14 : 0.0;
    final bx = w * 0.5 + 14;
    canvas.drawCircle(
      Offset(bx, bowlerY - 10),
      6,
      Paint()..color = const Color(0xFFFFD6B0),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(bx, bowlerY + 2), width: 13, height: 17),
        const Radius.circular(4),
      ),
      Paint()..color = bowlerJerseyColor,
    );
    canvas.drawLine(
      Offset(bx - 5, bowlerY - 4),
      Offset(bx - 12, bowlerY - 16 - armRaise),
      Paint()
        ..color = const Color(0xFFFFD6B0)
        ..strokeWidth = 3.0,
    );

    // Near stumps (batsman end)
    final nearPaint = Paint()
      ..color = const Color(0xFFFFF3CD)
      ..strokeWidth = 3.2;
    if (!stumpsBroken) {
      for (final dx in [-11.0, 0.0, 11.0]) {
        canvas.drawLine(
          Offset(w * 0.5 + dx, botY - 58),
          Offset(w * 0.5 + dx, botY - 16),
          nearPaint,
        );
      }
      // Bails
      canvas.drawLine(
        Offset(w * 0.5 - 12, botY - 59),
        Offset(w * 0.5 + 12, botY - 59),
        Paint()
          ..color = const Color(0xFFFF6B2B)
          ..strokeWidth = 3.0,
      );
    } else {
      // Flying broken stumps!
      canvas.drawLine(
        Offset(w * 0.5 - 24, botY - 68),
        Offset(w * 0.5 - 8, botY - 30),
        nearPaint,
      );
      canvas.drawLine(
        Offset(w * 0.5 + 10, botY - 72),
        Offset(w * 0.5 + 26, botY - 36),
        nearPaint,
      );
      canvas.drawLine(
        Offset(w * 0.5, botY - 48),
        Offset(w * 0.5 + 2, botY - 16),
        nearPaint,
      );
    }
  }

  void _drawTimingRing(Canvas canvas, double w, double h) {
    if (isBowlingMode || phase != BallPhase.ballInFlight || hasSwung) return;
    final progress = (phaseTime / flightDuration).clamp(0.0, 1.0);
    final ideal = 0.90;
    final center = Offset(w * 0.5, h * 0.77);

    // Static target ring
    canvas.drawCircle(
      center,
      26,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = const Color(0xFF19C37D).withValues(alpha: 0.75),
    );

    // Shrinking approach ring
    final ringR = 26 + max(0.0, (ideal - progress)) * 78;
    final close = (progress - ideal).abs() < 0.08;
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = close ? 4.2 : 2.5
        ..color = close
            ? const Color(0xFFF5C542)
            : Colors.white.withValues(alpha: 0.65),
    );
  }

  void _drawBall(Canvas canvas, double w, double h) {
    final plan = currentPlan;
    if (plan == null || phase == BallPhase.idle || phase == BallPhase.runUp) {
      return;
    }

    Offset pos;
    double radius;
    double shadowOffset = 4.0;

    if (phase == BallPhase.ballInFlight) {
      final t = (phaseTime / flightDuration).clamp(0.0, 1.0);
      final swingCurve = sin(t * pi) * plan.swingAmount * 0.28;
      final bx = plan.targetX * t + swingCurve;
      final screenPt = _pitchToScreen(bx, t, w, h);

      // Parabolic bounce arc
      final bounceT = plan.targetY;
      double heightPx;
      if (t < bounceT) {
        final lt = t / max(0.05, bounceT);
        heightPx = sin(lt * pi * 0.92) * 34;
      } else {
        final rt = (t - bounceT) / max(0.05, 1.0 - bounceT);
        final bouncePeak = plan.length == DeliveryLength.bouncer ? 46 : 24;
        heightPx = sin(rt * pi) * bouncePeak;
      }

      pos = Offset(screenPt.dx, screenPt.dy - heightPx);
      radius = 4.0 + t * 5.8;
      shadowOffset = heightPx;

      // Pitch bounce marker puff
      if (bounceFlash > 0.05) {
        final bp = _pitchToScreen(plan.targetX, plan.targetY, w, h);
        canvas.drawOval(
          Rect.fromCenter(
            center: bp,
            width: 22 * (1.2 - bounceFlash * 0.4),
            height: 9,
          ),
          Paint()..color = Colors.white.withValues(alpha: bounceFlash * 0.55),
        );
      }
    } else if (phase == BallPhase.postHit && pendingOutcome != null) {
      final out = pendingOutcome!;
      final t = (phaseTime / 0.85).clamp(0.0, 1.0);
      final origin = Offset(w * 0.5, h * 0.78);
      final target = Offset(
        w * 0.5 + sin(out.ballAngle) * w * 0.48 * min(1.22, out.ballDistance),
        h * 0.56 - cos(out.ballAngle) * h * 0.30 * min(1.22, out.ballDistance),
      );
      final base = Offset.lerp(origin, target, t)!;
      final heightPx = sin(t * pi) * (out.ballApexHeight * 135);
      pos = Offset(base.dx, base.dy - heightPx);
      radius = max(3.5, 9.2 - t * 4.8);
      shadowOffset = heightPx;
    } else {
      return;
    }

    // Update trail
    _ballTrail.add(pos);
    if (_ballTrail.length > 10) _ballTrail.removeAt(0);

    // Draw trail
    for (var i = 0; i < _ballTrail.length - 1; i++) {
      final frac = (i + 1) / _ballTrail.length;
      final trailColor =
          (pendingOutcome?.isSix == true && phase == BallPhase.postHit)
          ? const Color(0xFFF5C542)
          : const Color(0xFFFF6B2B);
      canvas.drawCircle(
        _ballTrail[i],
        radius * frac * 0.65,
        Paint()..color = trailColor.withValues(alpha: frac * 0.42),
      );
    }

    // Shadow on ground
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pos.dx, pos.dy + shadowOffset),
        width: radius * 1.8,
        height: radius * 0.9,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.28),
    );

    // Cricket ball with seam
    canvas.drawCircle(pos, radius, Paint()..color = const Color(0xFFE53935));
    canvas.drawCircle(
      Offset(pos.dx - radius * 0.25, pos.dy - radius * 0.25),
      radius * 0.32,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  void _drawBatsman(Canvas canvas, double w, double h) {
    final bx = w * 0.5 - 24;
    final by = h * 0.78;

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(bx + 4, by + 34), width: 42, height: 12),
      Paint()..color = Colors.black.withValues(alpha: 0.32),
    );

    // Pads / legs
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bx - 12, by + 6, 10, 26),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.92),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bx + 2, by + 6, 10, 26),
        const Radius.circular(4),
      ),
      Paint()..color = Colors.white.withValues(alpha: 0.85),
    );

    // Torso (team/cosmetic jersey)
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(bx - 15, by - 26, 30, 34),
        const Radius.circular(7),
      ),
      Paint()..color = batterJerseyColor,
    );

    // Helmet & visor
    canvas.drawCircle(
      Offset(bx, by - 36),
      12,
      Paint()..color = const Color(0xFF14233F),
    );
    canvas.drawRect(
      Rect.fromLTWH(bx - 2, by - 40, 12, 6),
      Paint()..color = const Color(0xFF9FB0CF),
    );

    // Dynamic animated cricket bat
    canvas.save();
    canvas.translate(bx + 12, by - 8);
    final dirSign = lastShotDir.fieldAngle >= 0 ? -1.0 : 1.0;
    final swingAngle = swingAnim > 0
        ? dirSign *
              sin(swingAnim * pi) *
              (lastShotType == ShotType.lofted ? 1.85 : 1.35)
        : 0.28;
    canvas.rotate(swingAngle);

    // Handle
    canvas.drawRect(
      Rect.fromLTWH(-2.5, -2, 5, 16),
      Paint()..color = const Color(0xFF26385E),
    );
    // Blade
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-5.5, 12, 11, 36),
        const Radius.circular(3),
      ),
      Paint()..color = batColor,
    );
    canvas.restore();
  }

  void _drawParticles(Canvas canvas) {
    for (final p in _particles) {
      final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
      canvas.drawCircle(
        p.pos,
        p.radius * alpha,
        Paint()..color = p.color.withValues(alpha: alpha),
      );
    }
  }

  Offset _pitchToScreen(double normX, double normY, double w, double h) {
    final topY = h * 0.35;
    final botY = h * 0.80;
    final topHalfW = w * 0.055;
    final botHalfW = w * 0.145;
    final halfW = topHalfW + (botHalfW - topHalfW) * normY;
    return Offset(w * 0.5 + normX * halfW, topY + (botY - topY) * normY);
  }
}
