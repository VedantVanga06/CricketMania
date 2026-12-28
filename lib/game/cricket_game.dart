import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/data/cosmetics_data.dart';
import '../core/enums.dart';
import '../core/gameplay/batting_engine.dart';
import '../core/gameplay/fielding_sim.dart';
import '../core/models.dart';
import 'character_painter.dart';

enum BallPhase {
  idle,
  ready, // Explicit ready-to-bat wait state (prevents ambush ball-1 wickets!)
  runUp,
  ballInFlight,
  postHit,
  resultPause,
}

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
  Offset normPos;
  Offset homePos;
  Offset targetPos;
  bool chasing = false;

  _FielderState(this.homePos) : normPos = homePos, targetPos = homePos;
}

/// CricketMania V3 Stadium Edition — 2.5D Flame Gameplay Renderer.
/// Cohesive dusk/day/sunset turf lighting, natural perspective pitch (NO giant white oval!),
/// sleek optional crease timing meter (NO cluttered rings around the batsman!),
/// readable ball speeds, explicit ready-to-bat state, articulated cricket characters,
/// realistic willow bat, and smooth dynamic camera tracking on big shots.
class CricketGame extends FlameGame {
  StadiumTheme stadium;
  PitchType pitch;
  Color batterJerseyColor;
  Color batterAccentColor;
  Color bowlerJerseyColor;
  Color bowlerAccentColor;
  Color batBladeColor;
  Color batGripColor;
  bool reducedMotion;
  bool timingAssist;
  bool isBowlingMode;

  void Function(DeliveryOutcome outcome)? onDeliveryResolved;
  void Function()? onReadyForNextBall;
  void Function(TimingRating rating)? onSwingFeedback;
  void Function()? onBallBounce;

  CricketGame({
    this.stadium = StadiumTheme.nightStadium,
    this.pitch = PitchType.balanced,
    this.batterJerseyColor = const Color(0xFF202923),
    this.batterAccentColor = const Color(0xFFC6F64E),
    this.bowlerJerseyColor = const Color(0xFF2E4D3E),
    this.bowlerAccentColor = const Color(0xFFD7AB58),
    String equippedBatId = 'bat_classic',
    this.reducedMotion = false,
    this.timingAssist = true,
    this.isBowlingMode = false,
    this.onDeliveryResolved,
    this.onReadyForNextBall,
    this.onSwingFeedback,
    this.onBallBounce,
  }) : batBladeColor = Color(CosmeticsData.byId(equippedBatId).primaryColorHex),
       batGripColor = Color(
         CosmeticsData.byId(equippedBatId).secondaryColorHex,
       ) {
    _initFielders();
  }

  final Map<StadiumTheme, ui.Image> _stadiumImages = {};
  bool _loadingImages = false;

  BallPhase phase = BallPhase.idle;
  DeliveryPlan? currentPlan;
  DeliveryOutcome? pendingOutcome;
  double phaseTime = 0.0;
  double totalTime = 0.0;
  double flightDuration = 1.28;
  bool hasSwung = false;
  double swingProgress = 0.0;
  ShotDirection lastShotDir = ShotDirection.straight;
  ShotType lastShotType = ShotType.grounded;
  ShotDirection previewAimDir = ShotDirection.straight;
  double screenShake = 0.0;
  bool stumpsBroken = false;
  double stumpBreakAnim = 0.0;
  double bounceFlash = 0.0;
  bool _bounceSoundFired = false;

  Offset _camOffset = Offset.zero;
  double _camZoom = 1.0;

  double bowlingTargetX = 0.0;
  double bowlingTargetY = 0.68;

  DeliveryPlan? _queuedDelivery;
  bool _outcomeDelivered = false;
  bool _isFreeHit = false;
  PlayerData? _batter;
  PlayerData? _bowler;
  Difficulty _difficulty = Difficulty.rookie;
  int _careerBatBonus = 0;
  int _careerPowBonus = 0;
  Random _rng = Random(42);

  final List<Offset> _ballTrail = [];
  final List<_Particle> _particles = [];
  final List<_FielderState> _fielders = [];

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _loadStadiumBackdrop(stadium);
  }

  Future<void> _loadStadiumBackdrop(StadiumTheme theme) async {
    if (_stadiumImages.containsKey(theme) || _loadingImages) return;
    _loadingImages = true;
    final path = switch (theme) {
      StadiumTheme.dayStadium => 'assets/images/stadium_day.jpg',
      StadiumTheme.nightStadium => 'assets/images/stadium_night.jpg',
      StadiumTheme.localGround => 'assets/images/stadium_local.jpg',
    };
    try {
      final data = await rootBundle.load(path);
      final codec = await ui.instantiateImageCodec(
        data.buffer.asUint8List(),
        targetWidth: 960,
      );
      final frame = await codec.getNextFrame();
      _stadiumImages[theme] = frame.image;
    } catch (_) {
      // Seamless gradient fallback if asset load unavailable.
    } finally {
      _loadingImages = false;
    }
  }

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
    bool? showTimingAssist,
    Color? batterAccent,
    Color? bowlerAccent,
  }) {
    stadium = stadiumTheme;
    pitch = pitchType;
    batterJerseyColor = batterColor;
    bowlerJerseyColor = bowlerColor;
    if (batterAccent != null) batterAccentColor = batterAccent;
    if (bowlerAccent != null) bowlerAccentColor = bowlerAccent;
    if (showTimingAssist != null) timingAssist = showTimingAssist;
    final bat = CosmeticsData.byId(batId);
    batBladeColor = Color(bat.primaryColorHex);
    batGripColor = Color(bat.secondaryColorHex);
    reducedMotion = reduced;
    isBowlingMode = bowlingMode;
    _loadStadiumBackdrop(stadiumTheme);
  }

  void setPreviewDirection(ShotDirection dir) {
    previewAimDir = dir;
  }

  /// Places the game into a calm ready-to-bat state so the player is never ambushed.
  void enterReadyState() {
    phase = BallPhase.ready;
    phaseTime = 0.0;
    hasSwung = false;
    swingProgress = 0.0;
    _ballTrail.clear();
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
    swingProgress = 0.0;
    stumpsBroken = false;
    stumpBreakAnim = 0.0;
    _bounceSoundFired = false;
    pendingOutcome = null;
    _outcomeDelivered = false;
    _ballTrail.clear();
    for (final f in _fielders) {
      f.targetPos = f.homePos;
      f.chasing = false;
    }

    // Readable, responsive flight timings (Rookie genuinely welcoming!)
    final speedNorm = ((plan.speedKph - 75) / 75).clamp(0.0, 1.0);
    flightDuration = switch (difficulty) {
      Difficulty.rookie => 1.44 - speedNorm * 0.24, // 1.20s–1.44s
      Difficulty.pro => 1.26 - speedNorm * 0.26, // 1.00s–1.26s
      Difficulty.expert => 1.12 - speedNorm * 0.24, // 0.88s–1.12s
      Difficulty.legend => 1.02 - speedNorm * 0.22, // 0.80s–1.02s
    };

    phase = BallPhase.runUp;
    phaseTime = 0.0;
  }

  void startPreResolvedDelivery({
    required DeliveryPlan plan,
    required DeliveryOutcome outcome,
  }) {
    currentPlan = plan;
    pendingOutcome = outcome;
    _outcomeDelivered = false;
    hasSwung = false;
    swingProgress = 0.0;
    stumpsBroken = false;
    stumpBreakAnim = 0.0;
    _bounceSoundFired = false;
    _ballTrail.clear();
    final speedNorm = ((plan.speedKph - 75) / 75).clamp(0.0, 1.0);
    flightDuration = 1.18 - speedNorm * 0.26;
    phase = BallPhase.runUp;
    phaseTime = 0.0;
  }

  void triggerShot(ShotType shotType, ShotDirection direction) {
    if (isBowlingMode) return;
    if (phase != BallPhase.ballInFlight && phase != BallPhase.runUp) return;
    if (hasSwung) return;

    final plan = _queuedDelivery;
    if (plan == null || _batter == null || _bowler == null) return;

    final progress = phase == BallPhase.runUp
        ? -0.30
        : (phaseTime / flightDuration);
    final deltaSeconds = (progress - 0.88) * flightDuration;

    final rating = BattingEngine.classifyTiming(
      deltaSeconds: deltaSeconds,
      difficulty: _difficulty,
    );

    hasSwung = true;
    swingProgress = 0.01;
    lastShotDir = direction;
    lastShotType = shotType;
    previewAimDir = direction;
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

    if (progress >= 0.68) {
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
      stumpBreakAnim = 0.01;
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.79),
        const Color(0xFFF05D5E),
        18,
      );
      if (!reducedMotion) screenShake = 8.0;
    } else if (outcome.isSix) {
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.30),
        const Color(0xFFD7AB58),
        28,
      );
      if (!reducedMotion) screenShake = 5.5;
    } else if (outcome.isFour) {
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.36),
        const Color(0xFFC6F64E),
        22,
      );
      if (!reducedMotion) screenShake = 3.5;
    } else if (outcome.runsOffBat > 0 &&
        outcome.timing == TimingRating.perfect) {
      _spawnBurst(
        Offset(size.x * 0.5 - 10, size.y * 0.76),
        const Color(0xFFC6F64E),
        10,
      );
    }

    final hitNorm = Offset(
      sin(outcome.ballAngle) * min(0.95, outcome.ballDistance),
      -cos(outcome.ballAngle) * min(0.95, outcome.ballDistance),
    );
    for (final f in _fielders) {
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
      final speed = 60 + _rng.nextDouble() * 195;
      _particles.add(
        _Particle(
          pos: origin,
          vel: Offset(cos(angle) * speed, sin(angle) * speed - 55),
          color: i % 3 == 0 ? const Color(0xFFF3F1E7) : color,
          maxLife: 0.42 + _rng.nextDouble() * 0.48,
          radius: 2.2 + _rng.nextDouble() * 3.6,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    final safeDt = min(dt, 0.05);
    totalTime += safeDt;
    phaseTime += safeDt;

    if (swingProgress > 0 && swingProgress < 1.0) {
      swingProgress = min(1.0, swingProgress + safeDt * 2.15);
    }
    if (stumpsBroken && stumpBreakAnim < 1.0) {
      stumpBreakAnim = min(1.0, stumpBreakAnim + safeDt * 2.4);
    }
    if (bounceFlash > 0) {
      bounceFlash = max(0.0, bounceFlash - safeDt * 3.2);
    }
    if (screenShake > 0) {
      screenShake = max(0.0, screenShake - safeDt * 25.0);
    }

    // Subtle smooth camera follow on boundaries
    var targetCamOffset = Offset.zero;
    var targetCamZoom = 1.0;
    if (!reducedMotion &&
        phase == BallPhase.postHit &&
        pendingOutcome != null) {
      final out = pendingOutcome!;
      if (out.isSix || out.isFour) {
        final t = sin((phaseTime / 1.15).clamp(0.0, 1.0) * pi);
        targetCamOffset = Offset(
          -sin(out.ballAngle) * 20 * t,
          (out.isSix ? 24 : 14) * t,
        );
        targetCamZoom = 1.0 + (out.isSix ? 0.065 : 0.038) * t;
      }
    }
    _camOffset = Offset.lerp(_camOffset, targetCamOffset, safeDt * 5.0)!;
    _camZoom += (targetCamZoom - _camZoom) * safeDt * 5.0;

    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= safeDt;
      p.pos += p.vel * safeDt;
      p.vel = Offset(p.vel.dx * 0.96, p.vel.dy + 250 * safeDt);
      if (p.life <= 0) _particles.removeAt(i);
    }

    for (final f in _fielders) {
      final diff = f.targetPos - f.normPos;
      final dist = diff.distance;
      if (dist > 0.008) {
        final step = min(dist, safeDt * (f.chasing ? 0.62 : 0.34));
        f.normPos += diff / dist * step;
      }
    }

    switch (phase) {
      case BallPhase.idle:
      case BallPhase.ready:
        break;
      case BallPhase.runUp:
        if (phaseTime >= 0.56) {
          phase = BallPhase.ballInFlight;
          phaseTime = 0.0;
        }
        break;
      case BallPhase.ballInFlight:
        final progress = (phaseTime / flightDuration).clamp(0.0, 1.0);
        final bounceT = currentPlan?.targetY ?? 0.68;
        if ((progress - bounceT).abs() < 0.045) {
          bounceFlash = 1.0;
          if (!_bounceSoundFired) {
            _bounceSoundFired = true;
            onBallBounce?.call();
          }
        }
        if (progress >= 0.90 && hasSwung && pendingOutcome != null) {
          _enterPostHit(pendingOutcome!);
          break;
        }
        if (isBowlingMode && progress >= 0.88 && pendingOutcome != null) {
          hasSwung = true;
          swingProgress = 0.01;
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
            ? 1.25
            : (pendingOutcome?.isWicket == true ? 1.15 : 0.88);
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
    canvas.translate(w * 0.5 + _camOffset.dx, h * 0.5 + _camOffset.dy);
    canvas.scale(_camZoom);
    canvas.translate(-w * 0.5, -h * 0.5);

    if (screenShake > 0.2 && !reducedMotion) {
      canvas.translate(
        (_rng.nextDouble() - 0.5) * screenShake,
        (_rng.nextDouble() - 0.5) * screenShake,
      );
    }

    _drawStadiumPanoramaAndOutfield(canvas, w, h);
    _drawSubtleFieldMarkings(canvas, w, h);
    _drawPerspectivePitch(canvas, w, h);
    _drawFielders(canvas, w, h);
    _drawBowlingTarget(canvas, w, h);
    _drawFarStumpsAndBowler(canvas, w, h);
    _drawTimingAssistMeter(canvas, w, h);
    _drawBall(canvas, w, h);
    _drawBatsmanAndNearStumps(canvas, w, h);
    _drawParticles(canvas);

    canvas.restore();
  }

  void _drawStadiumPanoramaAndOutfield(Canvas canvas, double w, double h) {
    final horizonY = h * 0.34;
    final bgImg = _stadiumImages[stadium];

    if (bgImg != null) {
      final dst = Rect.fromLTWH(0, 0, w, horizonY + h * 0.09);
      final imgAspect = bgImg.width / bgImg.height;
      final dstAspect = dst.width / dst.height;
      Rect drawSrc = Rect.fromLTWH(
        0,
        0,
        bgImg.width.toDouble(),
        bgImg.height.toDouble(),
      );
      if (imgAspect > dstAspect) {
        final cropW = bgImg.height * dstAspect;
        drawSrc = Rect.fromLTWH(
          (bgImg.width - cropW) / 2,
          0,
          cropW,
          bgImg.height.toDouble(),
        );
      } else {
        final cropH = bgImg.width / dstAspect;
        drawSrc = Rect.fromLTWH(
          0,
          (bgImg.height - cropH) * 0.35,
          bgImg.width.toDouble(),
          cropH,
        );
      }
      canvas.drawImageRect(
        bgImg,
        drawSrc,
        dst,
        Paint()..filterQuality = FilterQuality.medium,
      );
    } else {
      final skyColors = switch (stadium) {
        StadiumTheme.dayStadium => [
          const Color(0xFF4284B0),
          const Color(0xFF9AC5DC),
        ],
        StadiumTheme.nightStadium => [
          const Color(0xFF101411),
          const Color(0xFF202923),
        ],
        StadiumTheme.localGround => [
          const Color(0xFF40443B),
          const Color(0xFFC2905E),
        ],
      };
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, horizonY + 28),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: skyColors,
          ).createShader(Rect.fromLTWH(0, 0, w, horizonY + 28)),
      );
    }

    // Cohesive natural grass blending straight from the illustrated horizon turf
    final turfColors = switch (stadium) {
      StadiumTheme.dayStadium => [
        const Color(0x00499B3E),
        const Color(0xFF2F7E41),
        const Color(0xFF216131),
      ],
      StadiumTheme.nightStadium => [
        const Color(0x00243C29),
        const Color(0xFF23422B),
        const Color(0xFF162B1D),
      ],
      StadiumTheme.localGround => [
        const Color(0x00487035),
        const Color(0xFF4A7138),
        const Color(0xFF2F4E24),
      ],
    };
    final fieldRect = Rect.fromLTWH(0, horizonY - 8, w, h - horizonY + 8);
    canvas.drawRect(
      fieldRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.16, 1.0],
          colors: turfColors,
        ).createShader(fieldRect),
    );

    // Subtle perspective grass mowing bands
    final stripeLight = Paint()..color = Colors.white.withValues(alpha: 0.036);
    const numRows = 9;
    for (var i = 0; i < numRows; i++) {
      final t0 = pow(i / numRows, 1.48).toDouble();
      final t1 = pow((i + 1) / numRows, 1.48).toDouble();
      if (i.isEven) {
        final y0 = horizonY + t0 * (h - horizonY);
        final y1 = horizonY + t1 * (h - horizonY);
        canvas.drawRect(Rect.fromLTWH(0, y0, w, y1 - y0), stripeLight);
      }
    }

    // Subtle horizon atmospheric mist for natural depth
    final mist = switch (stadium) {
      StadiumTheme.dayStadium => const Color(0xFFD6E6EE),
      StadiumTheme.nightStadium => const Color(0xFF2A382D),
      StadiumTheme.localGround => const Color(0xFFE0B482),
    };
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY - 10, w, 40),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            mist.withValues(alpha: 0.0),
            mist.withValues(alpha: 0.20),
            mist.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, horizonY - 10, w, 40)),
    );
  }

  /// Replaces the ugly giant white oval with subtle, realistic perspective field lines!
  void _drawSubtleFieldMarkings(Canvas canvas, double w, double h) {
    // Faint 30-yard fielding ring nestled gently in perspective
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.62),
        width: w * 0.80,
        height: h * 0.24,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = const Color(0xFFF3F1E7).withValues(alpha: 0.22),
    );
  }

  void _drawPerspectivePitch(Canvas canvas, double w, double h) {
    final topW = w * 0.10;
    final botW = w * 0.36;
    final topY = h * 0.42;
    final botY = h * 1.02;

    final path = Path()
      ..moveTo(w * 0.5 - topW / 2, topY)
      ..lineTo(w * 0.5 + topW / 2, topY)
      ..lineTo(w * 0.5 + botW / 2, botY)
      ..lineTo(w * 0.5 - botW / 2, botY)
      ..close();

    // Soft feathered grass edge shadow
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..color = Colors.black.withValues(alpha: 0.16),
    );

    final pitchStops = switch (pitch) {
      PitchType.balanced => [
        const Color(0xFFC2A77B),
        const Color(0xFFD0B78D),
        const Color(0xFFB59A6E),
      ],
      PitchType.bouncy => [
        const Color(0xFFA3A978),
        const Color(0xFFB4B886),
        const Color(0xFF93996A),
      ],
      PitchType.spinning => [
        const Color(0xFFB58E62),
        const Color(0xFFC49E72),
        const Color(0xFFA37E54),
      ],
      PitchType.batting => [
        const Color(0xFFCBB690),
        const Color(0xFFD9C6A2),
        const Color(0xFFBDA67E),
      ],
    };
    canvas.drawPath(
      path,
      Paint()
        ..shader =
            LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: pitchStops,
            ).createShader(
              Rect.fromLTWH(w * 0.5 - botW / 2, topY, botW, botY - topY),
            ),
    );

    // Subtle rolled clay footmarks & good-length wear patches
    final wear = Paint()
      ..color = const Color(0xFF6B5335).withValues(alpha: 0.15);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.62),
        width: w * 0.10,
        height: 13,
      ),
      wear,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5 + 8, h * 0.46),
        width: w * 0.048,
        height: 8,
      ),
      wear,
    );

    // Crisp painted chalk crease lines
    final crease = Paint()
      ..color = const Color(0xFFF3F1E7).withValues(alpha: 0.85)
      ..strokeWidth = 2.0;
    canvas.drawLine(
      Offset(w * 0.5 - topW * 0.66, topY + 18),
      Offset(w * 0.5 + topW * 0.66, topY + 18),
      crease,
    );
    final nearCreaseY = botY - 140;
    canvas.drawLine(
      Offset(w * 0.5 - botW * 0.56, nearCreaseY),
      Offset(w * 0.5 + botW * 0.56, nearCreaseY),
      crease..strokeWidth = 2.6,
    );
    canvas.drawLine(
      Offset(w * 0.5 - botW * 0.42, nearCreaseY),
      Offset(w * 0.5 - botW * 0.44, botY - 94),
      crease..strokeWidth = 2.0,
    );
    canvas.drawLine(
      Offset(w * 0.5 + botW * 0.42, nearCreaseY),
      Offset(w * 0.5 + botW * 0.44, botY - 94),
      crease,
    );
  }

  void _drawFielders(Canvas canvas, double w, double h) {
    final center = Offset(w * 0.5, h * 0.59);
    final rx = w * 0.42;
    final ry = h * 0.20;
    final sorted = [..._fielders]
      ..sort((a, b) => a.normPos.dy.compareTo(b.normPos.dy));
    for (final f in sorted) {
      final px = center.dx + f.normPos.dx * rx;
      final py = max(h * 0.39, center.dy + f.normPos.dy * ry);
      final depthScale = (0.40 + ((py - h * 0.38) / (h * 0.44)) * 0.36).clamp(
        0.38,
        0.76,
      );
      CharacterPainter.drawFielder(
        canvas: canvas,
        basePos: Offset(px, py),
        scale: depthScale,
        jerseyColor: bowlerJerseyColor,
        accentColor: bowlerAccentColor,
        chasing: f.chasing,
        phase: totalTime,
      );
    }
  }

  void _drawBowlingTarget(Canvas canvas, double w, double h) {
    if (!isBowlingMode) return;
    final pt = _pitchToScreen(bowlingTargetX, bowlingTargetY, w, h);
    final pulse = 1.0 + sin(totalTime * 5.0) * 0.10;
    canvas.drawOval(
      Rect.fromCenter(center: pt, width: 34 * pulse, height: 15 * pulse),
      Paint()..color = const Color(0xFFC6F64E).withValues(alpha: 0.28),
    );
    canvas.drawOval(
      Rect.fromCenter(center: pt, width: 34 * pulse, height: 15 * pulse),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = const Color(0xFFC6F64E),
    );
    canvas.drawCircle(pt, 3.2, Paint()..color = const Color(0xFFF3F1E7));
  }

  void _drawFarStumpsAndBowler(Canvas canvas, double w, double h) {
    final topY = h * 0.42;
    for (final dx in [-5.0, 0.0, 5.0]) {
      canvas.drawLine(
        Offset(w * 0.5 + dx, topY + 2),
        Offset(w * 0.5 + dx, topY + 21),
        Paint()
          ..color = const Color(0xFFEDE2C4)
          ..strokeWidth = 2.0,
      );
    }
    canvas.drawLine(
      Offset(w * 0.5 - 5.5, topY + 1),
      Offset(w * 0.5 + 5.5, topY + 1),
      Paint()
        ..color = const Color(0xFFD7AB58)
        ..strokeWidth = 2.0,
    );

    final runT = phase == BallPhase.runUp
        ? (phaseTime / 0.56).clamp(0.0, 1.0)
        : 1.0;
    final releasing = phase == BallPhase.ballInFlight && phaseTime < 0.26;
    final bowlerY = phase == BallPhase.ready ? topY + 4 : topY + 4 + runT * 24;
    CharacterPainter.drawBowler(
      canvas: canvas,
      basePos: Offset(w * 0.5 + 18, bowlerY),
      scale: 0.64 + (phase == BallPhase.ready ? 0.0 : runT * 0.14),
      jerseyColor: bowlerJerseyColor,
      accentColor: bowlerAccentColor,
      runProgress: releasing
          ? phaseTime * 4
          : (phase == BallPhase.ready ? 0.0 : runT),
      releasing: releasing,
    );
  }

  /// Sleek, unobtrusive horizontal timing meter below the far pitch (only when timingAssist is enabled!).
  /// Replaces the giant circle cluttering the batsman!
  void _drawTimingAssistMeter(Canvas canvas, double w, double h) {
    if (isBowlingMode || !timingAssist) return;
    if (phase != BallPhase.ballInFlight || hasSwung) return;

    final progress = (phaseTime / flightDuration).clamp(0.0, 1.0);
    final barW = min(180.0, w * 0.46);
    final barH = 6.0;
    final barLeft = (w - barW) / 2;
    final barTop = h * 0.665;

    // Subtle track
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barLeft, barTop, barW, barH),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xB8101411),
    );
    // Sweet-spot zone near 80%–96%
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(barLeft + barW * 0.78, barTop - 1, barW * 0.18, barH + 2),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFC6F64E).withValues(alpha: 0.85),
    );
    // Moving chalk marker
    final markerX = barLeft + barW * progress;
    final inSweetSpot = progress >= 0.78 && progress <= 0.96;
    canvas.drawCircle(
      Offset(markerX, barTop + barH / 2),
      inSweetSpot ? 6.5 : 5.0,
      Paint()
        ..color = inSweetSpot
            ? const Color(0xFFC6F64E)
            : const Color(0xFFF3F1E7),
    );
  }

  void _drawBall(Canvas canvas, double w, double h) {
    final plan = currentPlan;
    if (plan == null ||
        phase == BallPhase.idle ||
        phase == BallPhase.ready ||
        phase == BallPhase.runUp) {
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

      final bounceT = plan.targetY;
      double heightPx;
      if (t < bounceT) {
        final lt = t / max(0.05, bounceT);
        heightPx = sin(lt * pi * 0.92) * 38;
      } else {
        final rt = (t - bounceT) / max(0.05, 1.0 - bounceT);
        final bouncePeak = plan.length == DeliveryLength.bouncer ? 52 : 26;
        heightPx = sin(rt * pi) * bouncePeak;
      }
      pos = Offset(screenPt.dx, screenPt.dy - heightPx);
      radius = 4.4 + t * 6.4;
      shadowOffset = heightPx;

      if (bounceFlash > 0.05) {
        final bp = _pitchToScreen(plan.targetX, plan.targetY, w, h);
        canvas.drawOval(
          Rect.fromCenter(
            center: bp,
            width: 26 * (1.25 - bounceFlash * 0.35),
            height: 9,
          ),
          Paint()
            ..color = const Color(0xFFF3F1E7)
                .withValues(alpha: bounceFlash * 0.50),
        );
      }
    } else if (phase == BallPhase.postHit && pendingOutcome != null) {
      final out = pendingOutcome!;
      final rawT = (phaseTime / 0.88).clamp(0.0, 1.0);
      final t = out.isSix ? rawT : Curves.easeOutQuad.transform(rawT);
      final origin = Offset(w * 0.5, h * 0.78);
      final distScale = out.isSix ? 1.32 : min(1.16, out.ballDistance);
      final target = Offset(
        w * 0.5 + sin(out.ballAngle) * w * 0.48 * distScale,
        h * 0.58 - cos(out.ballAngle) * h * 0.30 * distScale,
      );
      final base = Offset.lerp(origin, target, t)!;
      final heightPx = sin(t * pi) * (out.ballApexHeight * 155);
      pos = Offset(base.dx, base.dy - heightPx);
      radius = max(3.6, 10.0 - t * 5.2);
      shadowOffset = heightPx;
    } else {
      return;
    }

    _ballTrail.add(pos);
    if (_ballTrail.length > 10) _ballTrail.removeAt(0);

    for (var i = 0; i < _ballTrail.length - 1; i++) {
      final frac = (i + 1) / _ballTrail.length;
      final trailColor =
          (pendingOutcome?.isSix == true && phase == BallPhase.postHit)
          ? const Color(0xFFD7AB58)
          : (pendingOutcome?.isFour == true && phase == BallPhase.postHit
                ? const Color(0xFFC6F64E)
                : const Color(0xFFF3F1E7));
      canvas.drawCircle(
        _ballTrail[i],
        radius * frac * 0.62,
        Paint()..color = trailColor.withValues(alpha: frac * 0.36),
      );
    }

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pos.dx, pos.dy + shadowOffset),
        width: radius * 2.0,
        height: radius * 0.90,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.32),
    );

    canvas.drawCircle(pos, radius, Paint()..color = const Color(0xFFC83434));
    canvas.drawLine(
      pos.translate(-radius * 0.65, -radius * 0.35),
      pos.translate(radius * 0.65, radius * 0.35),
      Paint()
        ..color = const Color(0xFFF3F1E7).withValues(alpha: 0.88)
        ..strokeWidth = max(1.0, radius * 0.16),
    );
    canvas.drawCircle(
      pos.translate(-radius * 0.28, -radius * 0.28),
      radius * 0.28,
      Paint()..color = Colors.white.withValues(alpha: 0.45),
    );
  }

  void _drawBatsmanAndNearStumps(Canvas canvas, double w, double h) {
    final botY = h * 0.89;
    final stumpBaseY = botY - 26;

    final woodPaint = Paint()
      ..color = const Color(0xFFEDE2C4)
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;
    if (!stumpsBroken) {
      for (final dx in [-12.0, 0.0, 12.0]) {
        canvas.drawLine(
          Offset(w * 0.5 + dx, stumpBaseY - 46),
          Offset(w * 0.5 + dx, stumpBaseY),
          woodPaint,
        );
      }
      canvas.drawLine(
        Offset(w * 0.5 - 13, stumpBaseY - 47),
        Offset(w * 0.5 + 13, stumpBaseY - 47),
        Paint()
          ..color = const Color(0xFFD7AB58)
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round,
      );
    } else {
      final t = stumpBreakAnim;
      canvas.save();
      canvas.translate(
        w * 0.5 - 18 - t * 28,
        stumpBaseY - 24 - sin(t * pi) * 32,
      );
      canvas.rotate(-t * 2.2);
      canvas.drawLine(const Offset(0, -22), const Offset(0, 22), woodPaint);
      canvas.restore();
      canvas.save();
      canvas.translate(
        w * 0.5 + 14 + t * 34,
        stumpBaseY - 26 - sin(t * pi) * 40,
      );
      canvas.rotate(t * 2.8);
      canvas.drawLine(const Offset(0, -22), const Offset(0, 22), woodPaint);
      canvas.restore();
      canvas.drawLine(
        Offset(w * 0.5, stumpBaseY - 40),
        Offset(w * 0.5 + 3, stumpBaseY),
        woodPaint,
      );
    }

    CharacterPainter.drawBatsman(
      canvas: canvas,
      basePos: Offset(w * 0.5 - 24, botY - 22),
      scale: (h / 760).clamp(0.76, 1.12),
      jerseyColor: batterJerseyColor,
      accentColor: batterAccentColor,
      batBladeColor: batBladeColor,
      batGripColor: batGripColor,
      shotType: lastShotType,
      shotDir: lastShotDir,
      swingProgress: swingProgress,
      idleTime: totalTime,
    );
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
    final topY = h * 0.42;
    final botY = h * 0.81;
    final topHalfW = w * 0.050;
    final botHalfW = w * 0.160;
    final halfW = topHalfW + (botHalfW - topHalfW) * normY;
    return Offset(w * 0.5 + normX * halfW, topY + (botY - topY) * normY);
  }
}
