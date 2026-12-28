import 'dart:math';
import 'dart:ui' as ui;

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/data/cosmetics_data.dart';
import '../core/enums.dart';
import '../core/gameplay/batting_engine.dart';
import '../core/gameplay/delivery_trajectory.dart';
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
  static const battingRunUp = 0.56;
  static const bowlingRunUp = 1.05;
  static const idealRelease = 0.72;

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
  void Function(DeliveryOutcome outcome)? onBatContact;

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
    this.onBatContact,
  }) : batBladeColor = Color(CosmeticsData.byId(equippedBatId).primaryColorHex),
       batGripColor = Color(
         CosmeticsData.byId(equippedBatId).secondaryColorHex,
       ) {
    _initFielders();
  }

  final Map<StadiumTheme, ui.Image> _stadiumImages = {};
  final Set<StadiumTheme> _loadingImages = {};
  ui.Picture? _groundPicture;
  (double, double, StadiumTheme, PitchType, ui.Image?)? _groundKey;
  bool _removed = false;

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
  bool _celebrated = false;
  VoidCallback? _commitBowlingRelease;
  double? _releaseQuality;
  double? get releaseQuality => _releaseQuality;
  double _contactProgress = DeliveryTrajectory.contactTime;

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
    await _loadStadiumBackdrop(stadium);
  }

  Future<void> _loadStadiumBackdrop(StadiumTheme theme) async {
    if (_stadiumImages.containsKey(theme) || !_loadingImages.add(theme)) return;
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
      try {
        final frame = await codec.getNextFrame();
        if (_removed) {
          frame.image.dispose();
        } else {
          _stadiumImages[theme] = frame.image;
        }
      } finally {
        codec.dispose();
      }
    } catch (_) {
      // Seamless gradient fallback if asset load unavailable.
    } finally {
      _loadingImages.remove(theme);
    }
  }

  @override
  void onRemove() {
    _removed = true;
    _groundPicture?.dispose();
    _groundPicture = null;
    _groundKey = null;
    for (final image in _stadiumImages.values) {
      image.dispose();
    }
    _stadiumImages.clear();
    super.onRemove();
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
    bool released = false,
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
    for (final f in _fielders) {
      f.normPos = f.homePos;
      f.targetPos = f.homePos;
      f.chasing = false;
    }
    final speedNorm = ((plan.speedKph - 75) / 75).clamp(0.0, 1.0);
    flightDuration = 1.18 - speedNorm * 0.26;
    phase = released ? BallPhase.ballInFlight : BallPhase.runUp;
    phaseTime = 0.0;
  }

  void startBowlingRunUp(Difficulty difficulty, VoidCallback onRelease) {
    if (phase != BallPhase.idle || !isBowlingMode) return;
    _commitBowlingRelease = onRelease;
    _difficulty = difficulty;
    _releaseQuality = null;
    hasSwung = false;
    swingProgress = 0;
    stumpsBroken = false;
    phase = BallPhase.runUp;
    phaseTime = 0;
  }

  void timeBowlingRelease() {
    if (_commitBowlingRelease == null || _releaseQuality != null) return;
    final side = _difficulty.timingWindowScale;
    final error = (phaseTime / bowlingRunUp - idealRelease).abs();
    _releaseQuality = (1 - error / (0.30 * side)).clamp(0.0, 1.0);
  }

  void triggerShot(ShotType shotType, ShotDirection direction) {
    if (isBowlingMode) return;
    if (phase != BallPhase.ballInFlight) return;
    if (hasSwung) return;

    final plan = _queuedDelivery;
    if (plan == null || _batter == null || _bowler == null) return;

    final progress = phaseTime / flightDuration;
    final deltaSeconds =
        (progress - DeliveryTrajectory.contactTime) * flightDuration;
    if (deltaSeconds < -0.275 * _difficulty.timingWindowScale) return;

    final rating = BattingEngine.classifyTiming(
      deltaSeconds: deltaSeconds,
      difficulty: _difficulty,
    );

    hasSwung = true;
    swingProgress = 0.06;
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

    if (progress >= DeliveryTrajectory.contactTime &&
        outcome.timing != TimingRating.missed &&
        outcome.extraType != ExtraType.wide) {
      _enterPostHit(outcome, progress);
    }
  }

  void skipCelebration() {
    if (phase == BallPhase.postHit || phase == BallPhase.resultPause) {
      if (!_outcomeDelivered && pendingOutcome != null) {
        _resolveOutcome(pendingOutcome!);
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

  void aimAt(Offset position) {
    final depth = ((position.dy / size.y - 0.42) / 0.39).clamp(0.35, 0.95);
    final halfWidth = size.x * (0.05 + 0.11 * depth);
    setBowlingTarget((position.dx - size.x * 0.5) / halfWidth, depth);
  }

  bool _hasContact(DeliveryOutcome outcome) =>
      outcome.timing != TimingRating.missed &&
      outcome.extraType != ExtraType.wide;

  double _shotTravelTime(DeliveryOutcome outcome) {
    if (!_hasContact(outcome)) return 0.15;
    return outcome.ballApexHeight > 0.22
        ? 0.48 + outcome.ballApexHeight * 0.87
        : (0.91 - outcome.ballDistance * 0.38).clamp(0.46, 0.86);
  }

  void _enterPostHit(DeliveryOutcome outcome, double contactProgress) {
    phase = BallPhase.postHit;
    phaseTime = 0.0;
    _contactProgress = contactProgress;
    _celebrated = false;
    _ballTrail.clear();
    if (_hasContact(outcome)) {
      swingProgress = 0.42;
      onBatContact?.call(outcome);
    }

    if (outcome.isWicket && outcome.dismissalType == DismissalType.bowled) {
      stumpsBroken = true;
      stumpBreakAnim = 0.01;
      _spawnBurst(
        Offset(size.x * 0.5, size.y * 0.79),
        const Color(0xFFF05D5E),
        18,
      );
      if (!reducedMotion) screenShake = 8.0;
    }

    final index = outcome.fielderIndex;
    if (index != null && index >= 0 && index < _fielders.length) {
      final f = _fielders[index];
      f.targetPos = Offset(
        sin(outcome.ballAngle) * outcome.ballDistance,
        -cos(outcome.ballAngle) * outcome.ballDistance,
      );
      f.chasing = true;
    }
  }

  void _resolveOutcome(DeliveryOutcome outcome) {
    if (_celebrated) return;
    _celebrated = true;
    if (outcome.isSix) {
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

    if (!_outcomeDelivered) {
      _outcomeDelivered = true;
      onDeliveryResolved?.call(outcome);
    }
  }

  void _spawnBurst(Offset origin, Color color, int count) {
    final limit = reducedMotion ? (count ~/ 3) : count;
    for (var i = 0; i < limit && _particles.length < 70; i++) {
      final angle = i * 2.399963;
      final speed = 60 + (i % 9) * 19.0;
      _particles.add(
        _Particle(
          pos: origin,
          vel: Offset(cos(angle) * speed, sin(angle) * speed - 55),
          color: i % 3 == 0 ? const Color(0xFFF3F1E7) : color,
          maxLife: 0.42 + (i % 7) * 0.065,
          radius: 2.2 + (i % 6) * 0.60,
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
        final commit = _commitBowlingRelease;
        if (commit != null && phaseTime >= bowlingRunUp) {
          _commitBowlingRelease = null;
          commit();
        } else if (commit == null && phaseTime >= battingRunUp) {
          phase = BallPhase.ballInFlight;
          phaseTime = 0.0;
        }
        break;
      case BallPhase.ballInFlight:
        final progress = (phaseTime / flightDuration).clamp(0.0, 1.0);
        final plan = currentPlan!;
        final bounceT = DeliveryTrajectory.bounceTime(plan);
        if (!_bounceSoundFired && progress >= bounceT) {
          bounceFlash = 1.0;
          _bounceSoundFired = true;
          onBallBounce?.call();
        }
        final queued = pendingOutcome;
        if (progress >= DeliveryTrajectory.contactTime &&
            queued != null &&
            _hasContact(queued)) {
          lastShotDir = queued.shotDirection;
          lastShotType = queued.shotType;
          _enterPostHit(queued, DeliveryTrajectory.contactTime);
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
            _enterPostHit(pendingOutcome!, 1);
          } else {
            phase = BallPhase.idle;
          }
        }
        break;
      case BallPhase.postHit:
        final outcome = pendingOutcome!;
        final travel = _shotTravelTime(outcome);
        final dur =
            travel +
            (outcome.isFour || outcome.isSix || outcome.isWicket ? 0.6 : 0.31);
        final runOut = outcome.dismissalType == DismissalType.runOut;
        if (phaseTime >= travel + (runOut ? 0.32 : 0)) {
          if (runOut) stumpsBroken = true;
          _resolveOutcome(outcome);
        }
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
    if (hasLayout && !reducedMotion) {
      final sample = _ballPosition(size.x, size.y);
      if (sample != null) {
        _ballTrail.add(sample.$1);
        if (_ballTrail.length > 8) _ballTrail.removeAt(0);
      }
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
        sin(totalTime * 79) * screenShake * 0.48,
        cos(totalTime * 93) * screenShake * 0.48,
      );
    }

    final key = (w, h, stadium, pitch, _stadiumImages[stadium]);
    if (_groundKey != key) {
      final recorder = ui.PictureRecorder();
      final ground = Canvas(recorder);
      _drawStadiumPanoramaAndOutfield(ground, w, h);
      _drawSubtleFieldMarkings(ground, w, h);
      _drawPerspectivePitch(ground, w, h);
      _groundPicture?.dispose();
      _groundPicture = recorder.endRecording();
      _groundKey = key;
    }
    canvas.drawPicture(_groundPicture!);
    _drawFielders(canvas, w, h);
    _drawBowlingTarget(canvas, w, h);
    _drawBattingAim(canvas, w, h);
    _drawFarStumpsAndBowler(canvas, w, h);
    _drawTimingAssistMeter(canvas, w, h);
    _drawBatsmanAndNearStumps(canvas, w, h);
    _drawBall(canvas, w, h);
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

    final stripeLight = Paint()..color = const Color(0x12C8E890);
    const numRows = 13;
    for (var i = 0; i < numRows; i++) {
      final t0 = pow(i / numRows, 1.48).toDouble();
      final t1 = pow((i + 1) / numRows, 1.48).toDouble();
      if (i.isEven) {
        final y0 = horizonY + t0 * (h - horizonY);
        final y1 = horizonY + t1 * (h - horizonY);
        canvas.drawRect(Rect.fromLTWH(0, y0, w, y1 - y0), stripeLight);
      }
    }

    final grassDetail = Random(54);
    final blade = Paint()..strokeWidth = 0.75;
    for (var i = 0; i < 630; i++) {
      final spread = grassDetail.nextDouble();
      final depth = sqrt(grassDetail.nextDouble());
      final x = spread * w;
      final y = horizonY + depth * (h - horizonY);
      blade.color = i.isEven
          ? const Color(0x215C7C3B)
          : const Color(0x1B101E15);
      canvas.drawLine(Offset(x, y), Offset(x - 0.6, y - 1.4 * depth), blade);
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

  void _drawSubtleFieldMarkings(Canvas canvas, double w, double h) {
    final rope = Path();
    for (var i = -20; i <= 20; i++) {
      final a = i * pi / 32;
      final point = _fieldToScreen(Offset(sin(a), -cos(a)), w, h);
      if (i == -20) {
        rope.moveTo(point.dx, point.dy);
      } else {
        rope.lineTo(point.dx, point.dy);
      }
    }
    canvas.drawPath(
      rope,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.8
        ..color = const Color(0x60324329),
    );
    canvas.drawPath(
      rope.shift(const Offset(0, -1)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.25
        ..color = const Color(0xB7DBD5AA),
    );
    final dots = Paint()..color = const Color(0x65E2DBBF);
    for (var i = -12; i <= 12; i++) {
      final a = i * pi / 18;
      final p = _fieldToScreen(Offset(sin(a), -cos(a)) * 0.55, w, h);
      canvas.drawCircle(p, 0.95, dots);
    }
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

    canvas.save();
    canvas.clipPath(path);
    final grain = Paint()..color = const Color(0x27855A36);
    final random = Random(9);
    for (var i = 0; i < 220; i++) {
      final depth = random.nextDouble();
      final point = _pitchToScreen(
        random.nextDouble() * 2.1 - 1.05,
        depth,
        w,
        h,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: point,
          width: 1 + depth * 2.3,
          height: 0.5 + depth,
        ),
        grain,
      );
    }
    canvas.restore();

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
    final nearCreaseY = h * 0.795;
    canvas.drawLine(
      Offset(w * 0.5 - botW * 0.56, nearCreaseY),
      Offset(w * 0.5 + botW * 0.56, nearCreaseY),
      crease..strokeWidth = 2.6,
    );
    canvas.drawLine(
      Offset(w * 0.5 - botW * 0.42, nearCreaseY),
      Offset(w * 0.5 - botW * 0.44, h * 0.85),
      crease..strokeWidth = 2.0,
    );
    canvas.drawLine(
      Offset(w * 0.5 + botW * 0.42, nearCreaseY),
      Offset(w * 0.5 + botW * 0.44, h * 0.85),
      crease,
    );
  }

  void _drawFielders(Canvas canvas, double w, double h) {
    final out = phase == BallPhase.postHit ? pendingOutcome : null;
    final deliveryTime = out == null ? 0.0 : _shotTravelTime(out);
    for (var i = 0; i < _fielders.length; i++) {
      final f = _fielders[i];
      final point = _fieldToScreen(f.normPos, w, h);
      final depthScale = (0.30 + (point.dy / h - 0.35) * 0.70).clamp(
        0.30,
        0.69,
      );
      CharacterPainter.drawFielder(
        canvas: canvas,
        basePos: point,
        scale: depthScale,
        jerseyColor: bowlerJerseyColor,
        accentColor: bowlerAccentColor,
        chasing: f.chasing && phaseTime < deliveryTime,
        phase: totalTime,
        catchPose: out?.fielderIndex == i && out!.wasCaught
            ? (1 - (phaseTime - deliveryTime).abs() * 4).clamp(0.0, 1.0)
            : 0,
        throwPose: out?.fielderIndex == i && !out!.wasCaught
            ? (1 - (phaseTime - deliveryTime - 0.13).abs() * 7).clamp(0.0, 1.0)
            : 0,
      );
    }
  }

  void _drawBowlingTarget(Canvas canvas, double w, double h) {
    if (!isBowlingMode || phase != BallPhase.idle) return;
    final pt = _pitchToScreen(bowlingTargetX, bowlingTargetY, w, h);
    final pulse = reducedMotion ? 1.0 : 1.0 + sin(totalTime * 5.0) * 0.10;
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

  void _drawBattingAim(Canvas canvas, double w, double h) {
    if (isBowlingMode || hasSwung || phase == BallPhase.postHit) return;
    final direction = Offset(
      sin(previewAimDir.fieldAngle),
      -cos(previewAimDir.fieldAngle),
    );
    final start = _fieldToScreen(direction * 0.31, w, h);
    final end = _fieldToScreen(direction * 0.48, w, h);
    final delta = end - start;
    final unit = delta / delta.distance;
    final turn = Offset(-unit.dy, unit.dx) * 4.5;
    final p = Paint()
      ..color = const Color(0x90D1FF63)
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    final neck = end - unit * 8;
    canvas.drawLine(start, end, p);
    canvas.drawLine(neck + turn, end, p);
    canvas.drawLine(neck - turn, end, p);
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

    final running = phase == BallPhase.runUp;
    final runT = running
        ? (phaseTime /
                  (_commitBowlingRelease == null ? battingRunUp : bowlingRunUp))
              .clamp(0.0, 1.0)
        : 0.0;
    final releasing = phase == BallPhase.ballInFlight && phaseTime < 0.26;
    final follow = phase == BallPhase.ballInFlight
        ? (phaseTime / 0.24).clamp(0.0, 1.0)
        : 1.0;
    final bowlerY = running
        ? topY - 11 + runT * 26
        : topY + (releasing ? 15 + follow * 11 : 26);
    CharacterPainter.drawBowler(
      canvas: canvas,
      basePos: Offset(w * 0.5 + (running ? 40 - runT * 30 : 10), bowlerY),
      scale: 0.64 + (running ? runT : 1) * 0.14,
      jerseyColor: bowlerJerseyColor,
      accentColor: bowlerAccentColor,
      runProgress: releasing ? follow : runT,
      releasing: releasing,
    );

    final out = phase == BallPhase.postHit ? pendingOutcome : null;
    final runningBetweenWickets =
        out != null && out.runsOffBat > 0 && out.runsOffBat <= 3;
    final run = runningBetweenWickets
        ? (phaseTime / (_shotTravelTime(out) + 0.31) * out.runsOffBat)
        : 0.0;
    final completed = run.floor();
    final stride = run - completed;
    final depth = completed.isEven ? stride : 1.0 - stride;
    CharacterPainter.drawBatsman(
      canvas: canvas,
      basePos: Offset(w * (0.39 - depth * 0.05), h * (0.465 + depth * 0.35)),
      scale: 0.36 + depth * 0.35,
      jerseyColor: batterJerseyColor,
      accentColor: batterAccentColor,
      batBladeColor: batBladeColor,
      batGripColor: batGripColor,
      shotType: ShotType.defensive,
      shotDir: ShotDirection.straight,
      swingProgress: 0,
      idleTime: reducedMotion ? 0 : totalTime,
      runnerStride: runningBetweenWickets ? sin(run * 6 * pi) : 0,
    );
  }

  /// Sleek, unobtrusive horizontal timing meter below the far pitch (only when timingAssist is enabled!).
  /// Replaces the giant circle cluttering the batsman!
  void _drawTimingAssistMeter(Canvas canvas, double w, double h) {
    if (_commitBowlingRelease != null) {
      _drawTimingTrack(
        canvas,
        w,
        h,
        phaseTime / bowlingRunUp,
        idealRelease,
        0.075 * _difficulty.timingWindowScale,
        locked: _releaseQuality != null,
      );
      return;
    }
    if (isBowlingMode || !timingAssist) return;
    if (phase != BallPhase.ballInFlight || hasSwung) return;

    final progress = (phaseTime / flightDuration).clamp(0.0, 1.0);
    _drawTimingTrack(
      canvas,
      w,
      h,
      progress,
      DeliveryTrajectory.contactTime,
      0.080 * _difficulty.timingWindowScale / flightDuration,
    );
  }

  void _drawTimingTrack(
    Canvas canvas,
    double w,
    double h,
    double progress,
    double center,
    double halfWindow, {
    bool locked = false,
  }) {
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
    final start = max(0.0, center - halfWindow);
    final end = min(1.0, center + halfWindow);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          barLeft + barW * start,
          barTop - 1,
          barW * (end - start),
          barH + 2,
        ),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFFC6F64E).withValues(alpha: 0.85),
    );
    // Moving chalk marker
    final markerX = barLeft + barW * progress;
    final inSweetSpot = locked || (progress >= start && progress <= end);
    canvas.drawCircle(
      Offset(markerX, barTop + barH / 2),
      inSweetSpot ? 6.5 : 5.0,
      Paint()
        ..color = inSweetSpot
            ? const Color(0xFFC6F64E)
            : const Color(0xFFF3F1E7),
    );
  }

  (Offset, double, double)? _ballPosition(double w, double h) {
    final plan = currentPlan;
    if (plan == null || w <= 0 || h <= 0) return null;
    if (phase == BallPhase.ballInFlight) {
      final t = (phaseTime / flightDuration).clamp(0.0, 1.0);
      final (line, depth, height) = DeliveryTrajectory.sample(plan, t);
      final ground = _pitchToScreen(line, depth, w, h);
      final lift = height * h * (0.055 + t * 0.075);
      return (ground.translate(0, -lift), 3.3 + t * 3.6, lift);
    }
    final out = pendingOutcome;
    if (phase != BallPhase.postHit || out == null) return null;
    final travel = _shotTravelTime(out);
    final raw = (phaseTime / travel).clamp(0.0, 1.0);
    if (raw == 1 && (out.isFour || out.isSix)) return null;
    final (line, depth, height) = DeliveryTrajectory.sample(
      plan,
      _contactProgress,
    );
    final contact = _pitchToScreen(line, depth, w, h);
    final initialLift = height * h * (0.055 + _contactProgress * 0.075);
    if (!_hasContact(out)) {
      if (stumpsBroken) return null;
      final lift = initialLift * (1 - raw * 0.45);
      return (contact.translate(0, raw * h * 0.034 - lift), 6.9, lift);
    }
    final t = out.ballApexHeight > 0.22
        ? raw
        : Curves.easeOutQuad.transform(raw);
    final target = _fieldToScreen(
      Offset(sin(out.ballAngle), -cos(out.ballAngle)) * out.ballDistance,
      w,
      h,
    );
    final interceptor = out.fielderIndex;
    if (raw == 1 && interceptor != null && interceptor >= 0) {
      if (out.wasCaught) return null;
      final t = ((phaseTime - travel - 0.07) / 0.25).clamp(0.0, 1.0);
      if (t >= 1) return null;
      final throwBall = Offset.lerp(target, contact, t)!;
      final throwLift = sin(t * pi) * h * 0.075;
      return (throwBall.translate(0, -throwLift), 4.5 + t * 2, throwLift);
    }
    final ground = Offset.lerp(contact, target, t)!;
    final lift =
        initialLift * (1 - t) + sin(t * pi) * out.ballApexHeight * h * 0.205;
    return (ground.translate(0, -lift), 6.5 - t * 3.4, lift);
  }

  void _drawBall(Canvas canvas, double w, double h) {
    final sample = _ballPosition(w, h);
    if (sample == null) return;
    final (pos, radius, shadowOffset) = sample;
    final plan = currentPlan!;
    if (phase == BallPhase.ballInFlight && bounceFlash > 0.05) {
      final bp = _pitchToScreen(plan.targetX, plan.targetY, w, h);
      canvas.drawOval(
        Rect.fromCenter(center: bp, width: 22, height: 7),
        Paint()
          ..color = const Color(0xFFE4C298)
              .withValues(alpha: bounceFlash * 0.65),
      );
    }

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
    final botY = h * 0.87;
    final stumpBaseY = h * 0.829;
    final out = phase == BallPhase.postHit ? pendingOutcome : null;
    final keeperReach = out != null && !_hasContact(out) && !stumpsBroken;
    CharacterPainter.drawFielder(
      canvas: canvas,
      basePos: Offset(w * 0.5 + 32, h * 0.858),
      scale: (h / 790).clamp(0.69, 1.08),
      jerseyColor: bowlerJerseyColor,
      accentColor: bowlerAccentColor,
      chasing: false,
      phase: totalTime,
      keeping: true,
      catchPose: keeperReach ? 0.6 : 0.0,
    );

    final woodPaint = Paint()
      ..color = const Color(0xFFEDE2C4)
      ..strokeWidth = 3.6
      ..strokeCap = StrokeCap.round;
    if (!stumpsBroken) {
      for (final dx in [-12.0, 0.0, 12.0]) {
        canvas.drawLine(
          Offset(w * 0.5 + dx, stumpBaseY - h * 0.052),
          Offset(w * 0.5 + dx, stumpBaseY),
          woodPaint,
        );
      }
      canvas.drawLine(
        Offset(w * 0.5 - 13, stumpBaseY - h * 0.053),
        Offset(w * 0.5 + 13, stumpBaseY - h * 0.053),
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
      final bails = Paint()
        ..color = const Color(0xFFD7AB58)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round;
      for (final side in [-1.0, 1.0]) {
        final center = Offset(
          w * 0.5 + side * (5 + 37 * t),
          stumpBaseY - 38 - sin(t * pi) * 37 + t * t * 21,
        );
        final spin = Offset(cos(t * 9 * side), sin(t * 9 * side)) * 4.5;
        canvas.drawLine(center - spin, center + spin, bails);
      }
    }

    Offset? contact;
    final plan = currentPlan;
    if (out != null && plan != null && _hasContact(out)) {
      final (x, depth, height) = DeliveryTrajectory.sample(
        plan,
        _contactProgress,
      );
      contact = _pitchToScreen(
        x,
        depth,
        w,
        h,
      ).translate(0, -height * h * (0.055 + _contactProgress * 0.075));
    }
    final running =
        out != null &&
        out.runsOffBat > 0 &&
        out.runsOffBat < 4 &&
        phaseTime > 0.25;
    final run = running
        ? ((phaseTime - 0.25) /
                  max(0.15, _shotTravelTime(out) + 0.06) *
                  out.runsOffBat)
              .clamp(0.0, out.runsOffBat.toDouble())
        : 0.0;
    final completed = run.floor();
    final fraction = run - completed;
    final depth = running
        ? (completed.isEven ? fraction : 1.0 - fraction)
        : 0.0;
    CharacterPainter.drawBatsman(
      canvas: canvas,
      basePos: Offset(w * 0.5 - 24 + depth * 64, botY - 22 - depth * h * 0.37),
      scale: (h / 760).clamp(0.76, 1.12) * (1 - depth * 0.58),
      jerseyColor: batterJerseyColor,
      accentColor: batterAccentColor,
      batBladeColor: batBladeColor,
      batGripColor: batGripColor,
      shotType: lastShotType,
      shotDir: lastShotDir,
      swingProgress: running ? 0 : swingProgress,
      idleTime: reducedMotion ? 0 : totalTime,
      runnerStride: running ? sin(run * 6 * pi) : 0,
      contact: running ? null : contact,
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

  Offset _fieldToScreen(Offset p, double w, double h) => Offset(
    w * (0.5 + p.dx * (0.47 + 0.14 * p.dy + 0.28 * pow(p.dx.abs(), 4))),
    h * (0.795 + p.dy * (p.dy < 0 ? 0.43 : 0.18)),
  );
}
