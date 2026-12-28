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
  Offset normPos;
  Offset homePos;
  Offset targetPos;
  bool chasing = false;

  _FielderState(this.homePos) : normPos = homePos, targetPos = homePos;
}

/// Completely overhauled V2.0 stylized 2.5D arcade cricket Flame renderer.
/// Uses cached illustrated stadium panoramas, perspective outfield/pitch,
/// articulated cricket characters, smooth interpolated shot/bowl animations,
/// synchronized ball trajectories, stump collision physics, and dynamic camera follow.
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
  bool isBowlingMode;

  void Function(DeliveryOutcome outcome)? onDeliveryResolved;
  void Function()? onReadyForNextBall;
  void Function(TimingRating rating)? onSwingFeedback;
  void Function()? onBallBounce;

  CricketGame({
    this.stadium = StadiumTheme.nightStadium,
    this.pitch = PitchType.balanced,
    this.batterJerseyColor = const Color(0xFFFF6B1A),
    this.batterAccentColor = const Color(0xFFFFC83D),
    this.bowlerJerseyColor = const Color(0xFF1E88E5),
    this.bowlerAccentColor = const Color(0xFFFFC83D),
    String equippedBatId = 'bat_classic',
    this.reducedMotion = false,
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

  // Cached stadium backdrop images
  final Map<StadiumTheme, ui.Image> _stadiumImages = {};
  bool _loadingImages = false;

  // Delivery & animation state
  BallPhase phase = BallPhase.idle;
  DeliveryPlan? currentPlan;
  DeliveryOutcome? pendingOutcome;
  double phaseTime = 0.0;
  double totalTime = 0.0;
  double flightDuration = 0.88;
  bool hasSwung = false;
  double swingProgress = 0.0; // 0 = idle stance, 0..1 = swing -> follow-through
  ShotDirection lastShotDir = ShotDirection.straight;
  ShotType lastShotType = ShotType.grounded;
  ShotDirection previewAimDir = ShotDirection.straight;
  double screenShake = 0.0;
  bool stumpsBroken = false;
  double stumpBreakAnim = 0.0;
  double bounceFlash = 0.0;
  bool _bounceSoundFired = false;

  // Dynamic camera tracking on big hits
  Offset _camOffset = Offset.zero;
  double _camZoom = 1.0;

  // Player bowling aim target (normalized -1..1 x, 0.35..0.95 y)
  double bowlingTargetX = 0.0;
  double bowlingTargetY = 0.68;

  // Batting resolution buffer
  DeliveryPlan? _queuedDelivery;
  bool _outcomeDelivered = false;
  bool _isFreeHit = false;
  PlayerData? _batter;
  PlayerData? _bowler;
  Difficulty _difficulty = Difficulty.pro;
  int _careerBatBonus = 0;
  int _careerPowBonus = 0;
  Random _rng = Random(42);

  // Bounded trails & particles for smooth 60 FPS on budget devices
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
      // Fallback gradient renderer remains seamless if image is absent.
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
    Color? batterAccent,
    Color? bowlerAccent,
  }) {
    stadium = stadiumTheme;
    pitch = pitchType;
    batterJerseyColor = batterColor;
    bowlerJerseyColor = bowlerColor;
    if (batterAccent != null) batterAccentColor = batterAccent;
    if (bowlerAccent != null) bowlerAccentColor = bowlerAccent;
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

    // Slightly more readable flight pacing on Rookie so newcomers feel great immediately
    final speedNorm = ((plan.speedKph - 75) / 75).clamp(0.0, 1.0);
    final rookieEase = difficulty == Difficulty.rookie ? 0.14 : 0.0;
    flightDuration = 1.12 - speedNorm * 0.34 + rookieEase;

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
    flightDuration = 1.04 - speedNorm * 0.30;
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
        ? -0.35
        : (phaseTime / flightDuration);
    final deltaSeconds = (progress - 0.90) * flightDuration;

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

    if (progress >= 0.70) {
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
        const Color(0xFFFFC83D),
        22,
      );
      if (!reducedMotion) screenShake = 10.0;
    } else if (outcome.isSix) {
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.30),
        const Color(0xFFFFC83D),
        34,
      );
      if (!reducedMotion) screenShake = 7.0;
    } else if (outcome.isFour) {
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.36),
        const Color(0xFF1AD17F),
        26,
      );
      if (!reducedMotion) screenShake = 4.5;
    } else if (outcome.runsOffBat > 0 &&
        outcome.timing == TimingRating.perfect) {
      _spawnBurst(
        Offset(size.x * 0.5 - 12, size.y * 0.76),
        const Color(0xFFFFD659),
        12,
      );
    }

    // Dispatch nearest fielders toward actual landing point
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
    for (var i = 0; i < limit && _particles.length < 85; i++) {
      final angle = _rng.nextDouble() * 2 * pi;
      final speed = 70 + _rng.nextDouble() * 220;
      _particles.add(
        _Particle(
          pos: origin,
          vel: Offset(cos(angle) * speed, sin(angle) * speed - 65),
          color: i % 3 == 0
              ? Colors.white
              : (i.isEven ? color : const Color(0xFFFF6B1A)),
          maxLife: 0.45 + _rng.nextDouble() * 0.55,
          radius: 2.6 + _rng.nextDouble() * 4.2,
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
      bounceFlash = max(0.0, bounceFlash - safeDt * 3.4);
    }
    if (screenShake > 0) {
      screenShake = max(0.0, screenShake - safeDt * 25.0);
    }

    // Subtle dynamic camera follow for big hits
    var targetCamOffset = Offset.zero;
    var targetCamZoom = 1.0;
    if (!reducedMotion &&
        phase == BallPhase.postHit &&
        pendingOutcome != null) {
      final out = pendingOutcome!;
      if (out.isSix || out.isFour) {
        final t = sin((phaseTime / 1.15).clamp(0.0, 1.0) * pi);
        targetCamOffset = Offset(
          -sin(out.ballAngle) * 24 * t,
          (out.isSix ? 28 : 16) * t,
        );
        targetCamZoom = 1.0 + (out.isSix ? 0.075 : 0.045) * t;
      }
    }
    _camOffset = Offset.lerp(_camOffset, targetCamOffset, safeDt * 5.0)!;
    _camZoom += (targetCamZoom - _camZoom) * safeDt * 5.0;

    // Particles
    for (var i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.life -= safeDt;
      p.pos += p.vel * safeDt;
      p.vel = Offset(p.vel.dx * 0.96, p.vel.dy + 260 * safeDt);
      if (p.life <= 0) _particles.removeAt(i);
    }

    // Smooth fielder movement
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
        break;
      case BallPhase.runUp:
        if (phaseTime >= 0.48) {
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
        if (progress >= 0.92 && hasSwung && pendingOutcome != null) {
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
    // Apply camera tracking zoom + shake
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
    _drawAdvertisingBoardsAndRope(canvas, w, h);
    _drawPerspectivePitch(canvas, w, h);
    _drawFielders(canvas, w, h);
    _drawBowlingTarget(canvas, w, h);
    _drawFarStumpsAndBowler(canvas, w, h);
    _drawAimArcAndTimingRing(canvas, w, h);
    _drawBall(canvas, w, h);
    _drawBatsmanAndNearStumps(canvas, w, h);
    _drawParticles(canvas);

    canvas.restore();
  }

  void _drawStadiumPanoramaAndOutfield(Canvas canvas, double w, double h) {
    final horizonY = h * 0.34;
    final bgImg = _stadiumImages[stadium];

    if (bgImg != null) {
      final src = Rect.fromLTWH(
        0,
        0,
        bgImg.width.toDouble(),
        bgImg.height.toDouble(),
      );
      final dst = Rect.fromLTWH(0, 0, w, horizonY + h * 0.08);
      // Cover fit horizontally so there is never distortion or letterboxing
      final imgAspect = bgImg.width / bgImg.height;
      final dstAspect = dst.width / dst.height;
      Rect drawSrc = src;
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
      // Rich fallback sky & stands (never flat!)
      final skyColors = switch (stadium) {
        StadiumTheme.dayStadium => [
          const Color(0xFF1A6BBF),
          const Color(0xFF81C7F5),
        ],
        StadiumTheme.nightStadium => [
          const Color(0xFF060C1A),
          const Color(0xFF182C54),
        ],
        StadiumTheme.localGround => [
          const Color(0xFF394366),
          const Color(0xFFE08C52),
        ],
      };
      canvas.drawRect(
        Rect.fromLTWH(0, 0, w, horizonY + 24),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: skyColors,
          ).createShader(Rect.fromLTWH(0, 0, w, horizonY + 24)),
      );
      canvas.drawRect(
        Rect.fromLTWH(0, horizonY - 38, w, 58),
        Paint()..color = const Color(0xFF0F1B33),
      );
    }

    // Blend seamlessly from illustrated stadium grass into perspective outfield
    final turfColors = switch (stadium) {
      StadiumTheme.dayStadium => [
        const Color(0x00499B3E),
        const Color(0xFF288D48),
        const Color(0xFF1E753F),
      ],
      StadiumTheme.nightStadium => [
        const Color(0x00124F3A),
        const Color(0xFF176B4B),
        const Color(0xFF0B3A29),
      ],
      StadiumTheme.localGround => [
        const Color(0x00487035),
        const Color(0xFF568A41),
        const Color(0xFF375C2D),
      ],
    };
    final fieldRect = Rect.fromLTWH(0, horizonY - 6, w, h - horizonY + 6);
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

    // Subtle atmospheric horizon mist to ground the stands into the grass
    final mistColor = switch (stadium) {
      StadiumTheme.dayStadium => const Color(0xFFD6EEFF),
      StadiumTheme.nightStadium => const Color(0xFF1E3B5E),
      StadiumTheme.localGround => const Color(0xFFF3B078),
    };
    canvas.drawRect(
      Rect.fromLTWH(0, horizonY - 12, w, 46),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            mistColor.withValues(alpha: 0.0),
            mistColor.withValues(alpha: 0.24),
            mistColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromLTWH(0, horizonY - 12, w, 46)),
    );

    // Perspective mowing bands radiating toward camera
    final stripeLight = Paint()..color = Colors.white.withValues(alpha: 0.055);
    const numRows = 8;
    for (var i = 0; i < numRows; i++) {
      final t0 = pow(i / numRows, 1.45).toDouble();
      final t1 = pow((i + 1) / numRows, 1.45).toDouble();
      if (i.isEven) {
        final y0 = horizonY + t0 * (h - horizonY);
        final y1 = horizonY + t1 * (h - horizonY);
        canvas.drawRect(Rect.fromLTWH(0, y0, w, y1 - y0), stripeLight);
      }
    }

    // Subtle animated floodlight gleam overlay on Night Arena
    if (stadium == StadiumTheme.nightStadium && !reducedMotion) {
      final pulse = 0.05 + sin(totalTime * 1.4) * 0.015;
      canvas.drawCircle(
        Offset(w * 0.5, horizonY * 0.35),
        w * 0.55,
        Paint()..color = const Color(0xFFFFD885).withValues(alpha: pulse),
      );
    }
  }

  void _drawAdvertisingBoardsAndRope(Canvas canvas, double w, double h) {
    // Illustrated stadium panoramas already include crisp perimeter boards;
    // draw only the perspective boundary rope & 30-yard circle over the turf.

    // Crisp perspective boundary rope oval kept safely inside the turf
    final ovalRect = Rect.fromCenter(
      center: Offset(w * 0.5, h * 0.65),
      width: w * 0.94,
      height: h * 0.46,
    );
    canvas.drawOval(
      ovalRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.2
        ..color = Colors.black.withValues(alpha: 0.22),
    );
    canvas.drawOval(
      ovalRect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..color = const Color(0xFFF5F8FF).withValues(alpha: 0.78),
    );

    // 30-yard circle marking
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.63),
        width: w * 0.58,
        height: h * 0.25,
      ),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.30),
    );
  }

  void _drawPerspectivePitch(Canvas canvas, double w, double h) {
    final topW = w * 0.11;
    final botW = w * 0.38;
    final topY = h * 0.42;
    final botY = h * 0.99;

    final path = Path()
      ..moveTo(w * 0.5 - topW / 2, topY)
      ..lineTo(w * 0.5 + topW / 2, topY)
      ..lineTo(w * 0.5 + botW / 2, botY)
      ..lineTo(w * 0.5 - botW / 2, botY)
      ..close();

    // Soft turf shadow rim around the clay strip
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..color = Colors.black.withValues(alpha: 0.18),
    );

    final pitchStops = switch (pitch) {
      PitchType.balanced => [
        const Color(0xFFD5B582),
        const Color(0xFFE0C597),
        const Color(0xFFC8A570),
      ],
      PitchType.bouncy => [
        const Color(0xFFBAC086),
        const Color(0xFFCBC993),
        const Color(0xFFADB277),
      ],
      PitchType.spinning => [
        const Color(0xFFC79D68),
        const Color(0xFFD4AD7A),
        const Color(0xFFB58955),
      ],
      PitchType.batting => [
        const Color(0xFFDFC89D),
        const Color(0xFFEAD7B2),
        const Color(0xFFD2B788),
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

    // Subtle textured dust/wear patches near good length & bowler footmarks
    final wearPaint = Paint()
      ..color = const Color(0xFF8B6B44).withValues(alpha: 0.16);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5, h * 0.62),
        width: w * 0.10,
        height: 14,
      ),
      wearPaint,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(w * 0.5 + 8, h * 0.45),
        width: w * 0.05,
        height: 9,
      ),
      wearPaint,
    );

    // Crisp white crease markings (popping + bowling + return creases)
    final creasePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.90)
      ..strokeWidth = 2.2;
    // Far bowling crease
    canvas.drawLine(
      Offset(w * 0.5 - topW * 0.65, topY + 18),
      Offset(w * 0.5 + topW * 0.65, topY + 18),
      creasePaint,
    );
    // Near popping crease
    final nearCreaseY = botY - 118;
    canvas.drawLine(
      Offset(w * 0.5 - botW * 0.56, nearCreaseY),
      Offset(w * 0.5 + botW * 0.56, nearCreaseY),
      creasePaint..strokeWidth = 2.8,
    );
    // Return crease ticks
    canvas.drawLine(
      Offset(w * 0.5 - botW * 0.42, nearCreaseY),
      Offset(w * 0.5 - botW * 0.45, botY - 68),
      creasePaint..strokeWidth = 2.2,
    );
    canvas.drawLine(
      Offset(w * 0.5 + botW * 0.42, nearCreaseY),
      Offset(w * 0.5 + botW * 0.45, botY - 68),
      creasePaint,
    );
  }

  void _drawFielders(Canvas canvas, double w, double h) {
    final center = Offset(w * 0.5, h * 0.58);
    final rx = w * 0.44;
    final ry = h * 0.22;

    // Depth-sort far fielders first
    final sorted = [..._fielders]
      ..sort((a, b) => a.normPos.dy.compareTo(b.normPos.dy));
    for (final f in sorted) {
      final px = center.dx + f.normPos.dx * rx;
      final py = max(h * 0.37, center.dy + f.normPos.dy * ry);
      final depthScale = (0.42 + ((py - h * 0.36) / (h * 0.45)) * 0.38).clamp(
        0.40,
        0.80,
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
    final pulse = 1.0 + sin(totalTime * 6.0) * 0.12;
    canvas.drawOval(
      Rect.fromCenter(center: pt, width: 38 * pulse, height: 18 * pulse),
      Paint()..color = const Color(0xFFFF6B1A).withValues(alpha: 0.32),
    );
    canvas.drawOval(
      Rect.fromCenter(center: pt, width: 38 * pulse, height: 18 * pulse),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = const Color(0xFFFF6B1A),
    );
    canvas.drawCircle(pt, 4.0, Paint()..color = const Color(0xFFFFC83D));
  }

  void _drawFarStumpsAndBowler(Canvas canvas, double w, double h) {
    final topY = h * 0.42;
    // Far stumps
    for (final dx in [-5.5, 0.0, 5.5]) {
      canvas.drawLine(
        Offset(w * 0.5 + dx, topY + 2),
        Offset(w * 0.5 + dx, topY + 22),
        Paint()
          ..color = const Color(0xFFFFF4CC)
          ..strokeWidth = 2.2,
      );
    }
    canvas.drawLine(
      Offset(w * 0.5 - 6, topY + 1),
      Offset(w * 0.5 + 6, topY + 1),
      Paint()
        ..color = const Color(0xFFFF6B1A)
        ..strokeWidth = 2.2,
    );

    // Animated bowler run-up
    final runT = phase == BallPhase.runUp
        ? (phaseTime / 0.48).clamp(0.0, 1.0)
        : 1.0;
    final releasing = phase == BallPhase.ballInFlight && phaseTime < 0.25;
    final bowlerY = topY + 4 + runT * 26;
    CharacterPainter.drawBowler(
      canvas: canvas,
      basePos: Offset(w * 0.5 + 18, bowlerY),
      scale: 0.66 + runT * 0.14,
      jerseyColor: bowlerJerseyColor,
      accentColor: bowlerAccentColor,
      runProgress: releasing ? phaseTime * 4 : runT,
      releasing: releasing,
    );
  }

  void _drawAimArcAndTimingRing(Canvas canvas, double w, double h) {
    if (isBowlingMode) return;
    final center = Offset(w * 0.5, h * 0.78);

    // Subtle directional ground arc preview showing where the shot will go
    if (phase == BallPhase.idle ||
        phase == BallPhase.runUp ||
        phase == BallPhase.ballInFlight) {
      final aimX = sin(previewAimDir.fieldAngle);
      final aimY = -cos(previewAimDir.fieldAngle);
      final end = center + Offset(aimX * 68, aimY * 34);
      canvas.drawLine(
        center.translate(0, -10),
        end.translate(0, -10),
        Paint()
          ..color = const Color(0xFFFFC83D).withValues(alpha: 0.35)
          ..strokeWidth = 3.0
          ..strokeCap = StrokeCap.round,
      );
      canvas.drawCircle(
        end.translate(0, -10),
        4.5,
        Paint()..color = const Color(0xFFFFC83D).withValues(alpha: 0.55),
      );
    }

    if (phase != BallPhase.ballInFlight || hasSwung) return;
    final progress = (phaseTime / flightDuration).clamp(0.0, 1.0);
    final ideal = 0.90;
    final close = (progress - ideal).abs() < 0.085;

    // Target sweet-spot ring
    canvas.drawCircle(
      center,
      26,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = close ? 4.0 : 2.8
        ..color = (close ? const Color(0xFFFFC83D) : const Color(0xFF1AD17F))
            .withValues(alpha: close ? 0.95 : 0.72),
    );
    // Shrinking approach ring
    final ringR = 26 + max(0.0, (ideal - progress)) * 84;
    canvas.drawCircle(
      center,
      ringR,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = close ? 4.6 : 2.6
        ..color = close
            ? const Color(0xFFFFC83D)
            : Colors.white.withValues(alpha: 0.68),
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
      final swingCurve = sin(t * pi) * plan.swingAmount * 0.30;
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
      radius = 4.2 + t * 6.4;
      shadowOffset = heightPx;

      // Pitch bounce mark & dust ring
      if (bounceFlash > 0.05) {
        final bp = _pitchToScreen(plan.targetX, plan.targetY, w, h);
        canvas.drawOval(
          Rect.fromCenter(
            center: bp,
            width: 28 * (1.25 - bounceFlash * 0.35),
            height: 10,
          ),
          Paint()
            ..color = const Color(0xFFFFF0C4)
                .withValues(alpha: bounceFlash * 0.62),
        );
      }
    } else if (phase == BallPhase.postHit && pendingOutcome != null) {
      final out = pendingOutcome!;
      final rawT = (phaseTime / 0.88).clamp(0.0, 1.0);
      // Slight deceleration curve for realistic ground-shot rolling
      final t = out.isSix ? rawT : Curves.easeOutQuad.transform(rawT);
      final origin = Offset(w * 0.5, h * 0.78);
      final distScale = out.isSix ? 1.32 : min(1.16, out.ballDistance);
      final target = Offset(
        w * 0.5 + sin(out.ballAngle) * w * 0.48 * distScale,
        h * 0.60 - cos(out.ballAngle) * h * 0.28 * distScale,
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
    if (_ballTrail.length > 12) _ballTrail.removeAt(0);

    // Kinetic tapered trail ribbon
    for (var i = 0; i < _ballTrail.length - 1; i++) {
      final frac = (i + 1) / _ballTrail.length;
      final trailColor =
          (pendingOutcome?.isSix == true && phase == BallPhase.postHit)
          ? const Color(0xFFFFC83D)
          : (pendingOutcome?.isFour == true && phase == BallPhase.postHit
                ? const Color(0xFF1AD17F)
                : const Color(0xFFFF6B1A));
      canvas.drawCircle(
        _ballTrail[i],
        radius * frac * 0.68,
        Paint()..color = trailColor.withValues(alpha: frac * 0.46),
      );
    }

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(pos.dx, pos.dy + shadowOffset),
        width: radius * 2.0,
        height: radius * 0.95,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.30),
    );

    // Glossy leather cricket ball with stitched white seam
    canvas.drawCircle(pos, radius, Paint()..color = const Color(0xFFD92B2B));
    canvas.drawLine(
      pos.translate(-radius * 0.65, -radius * 0.35),
      pos.translate(radius * 0.65, radius * 0.35),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..strokeWidth = max(1.0, radius * 0.16),
    );
    canvas.drawCircle(
      pos.translate(-radius * 0.28, -radius * 0.28),
      radius * 0.32,
      Paint()..color = Colors.white.withValues(alpha: 0.55),
    );
  }

  void _drawBatsmanAndNearStumps(Canvas canvas, double w, double h) {
    final botY = h * 0.89;
    final stumpBaseY = botY - 26;

    // Near stumps & animated tumbling physics on bowled
    final woodPaint = Paint()
      ..color = const Color(0xFFFFEAB5)
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round;
    if (!stumpsBroken) {
      for (final dx in [-12.0, 0.0, 12.0]) {
        canvas.drawLine(
          Offset(w * 0.5 + dx, stumpBaseY - 46),
          Offset(w * 0.5 + dx, stumpBaseY),
          woodPaint,
        );
      }
      // Orange bails
      canvas.drawLine(
        Offset(w * 0.5 - 13, stumpBaseY - 47),
        Offset(w * 0.5 + 13, stumpBaseY - 47),
        Paint()
          ..color = const Color(0xFFFF6B1A)
          ..strokeWidth = 3.4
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

    // Articulated hero batsman in front of stumps (behind-keeper camera angle)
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
    final topY = h * 0.40;
    final botY = h * 0.81;
    final topHalfW = w * 0.052;
    final botHalfW = w * 0.165;
    final halfW = topHalfW + (botHalfW - topHalfW) * normY;
    return Offset(w * 0.5 + normX * halfW, topY + (botY - topY) * normY);
  }
}
