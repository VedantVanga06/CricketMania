import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../core/data/cosmetics_data.dart';
import '../core/enums.dart';
import '../core/gameplay/ai_opponent.dart';
import '../core/gameplay/batting_engine.dart';
import '../core/gameplay/bowling_engine.dart';
import '../core/models.dart';
import '../core/rules/cricket_rules.dart';
import '../game/cricket_game.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import '../widgets/sport_art.dart';
import 'result_screen.dart';

class GameplayScreen extends StatefulWidget {
  final GameStore store;
  final MatchConfig config;

  const GameplayScreen({super.key, required this.store, required this.config});

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen>
    with WidgetsBindingObserver {
  late final CricketGame _game;
  late final Random _rng;

  late InningsState _innings1;
  InningsState? _innings2;
  bool _onSecondInnings = false;
  bool _isBowlingNow = false;
  bool _paused = false;
  bool _matchFinished = false;
  bool _waitingNextBall = false;

  ShotDirection _selectedDir = ShotDirection.straight;
  DeliveryType _selectedDelivery = DeliveryType.goodLength;
  DeliveryType? _practiceDelivery;

  String _commentary = 'Eyes on the seam — swing on gold!';
  String? _bannerText;
  String? _bannerSub;
  Color _bannerColor = CMTheme.gold;
  String? _timingBadge;
  Color _timingColor = CMTheme.green;
  int _lastMilestone = 0;

  InningsState get _activeInnings =>
      _onSecondInnings ? (_innings2 ?? _innings1) : _innings1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    widget.store.audio.startAmbience();

    _rng = Random(widget.config.seed);
    _setupMatch();

    final jersey = _resolveBatterJersey();
    _game = CricketGame(
      stadium: widget.config.stadium,
      pitch: widget.config.pitch,
      batterJerseyColor: jersey,
      batterAccentColor: Color(widget.config.playerTeam.accentColorHex),
      bowlerJerseyColor: Color(widget.config.opponentTeam.primaryColorHex),
      bowlerAccentColor: Color(widget.config.opponentTeam.accentColorHex),
      equippedBatId: widget.store.snapshot.equippedBatId,
      reducedMotion: widget.store.snapshot.settings.reducedMotion,
      isBowlingMode: _isBowlingNow,
      onDeliveryResolved: _handleDeliveryResolved,
      onReadyForNextBall: _handleReadyForNextBall,
      onSwingFeedback: _handleSwingFeedback,
      onBallBounce: widget.store.audio.bounce,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_isBowlingNow && !_matchFinished) {
        _launchNextAiDelivery();
      }
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.detached) {
      if (mounted && !_paused && !_matchFinished) {
        setState(() => _paused = true);
        _game.pauseEngine();
        widget.store.audio.stopAmbience();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.store.audio.stopAmbience();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setSystemUIOverlayStyle(CMTheme.darkOverlay);
    super.dispose();
  }

  Color _resolveBatterJersey() {
    final equippedId = widget.store.snapshot.equippedJerseyId;
    if (equippedId == 'jersey_team') {
      return Color(widget.config.playerTeam.primaryColorHex);
    }
    return Color(CosmeticsData.byId(equippedId).primaryColorHex);
  }

  void _setupMatch() {
    final c = widget.config;
    final maxBalls = c.presetBalls ?? (c.maxOvers * 6);

    if (c.presetTarget != null) {
      _innings1 = InningsState(
        battingTeam: c.opponentTeam,
        bowlingTeam: c.playerTeam,
        maxBalls: maxBalls,
        maxWickets: c.maxWickets,
      )..totalRuns = c.presetTarget! - 1;
      _innings1.isComplete = true;

      _innings2 = InningsState(
        battingTeam: c.playerTeam,
        bowlingTeam: c.opponentTeam,
        maxBalls: maxBalls,
        maxWickets: c.maxWickets,
        targetRuns: c.presetTarget!,
      );
      _onSecondInnings = true;
      _isBowlingNow = false;
      return;
    }

    if (c.mode == GameMode.passAndPlay) {
      _innings1 = InningsState(
        battingTeam: c.playerTeam,
        bowlingTeam: c.opponentTeam,
        maxBalls: maxBalls,
        maxWickets: c.maxWickets,
      );
      _onSecondInnings = false;
      _isBowlingNow = false;
      return;
    }

    if (c.isEndless) {
      _innings1 = InningsState(
        battingTeam: c.playerTeam,
        bowlingTeam: c.opponentTeam,
        maxBalls: 9999,
        maxWickets: c.maxWickets,
        isEndless: true,
      );
      _onSecondInnings = false;
      _isBowlingNow = false;
      return;
    }

    if (c.playerBatsFirst) {
      _innings1 = InningsState(
        battingTeam: c.playerTeam,
        bowlingTeam: c.opponentTeam,
        maxBalls: maxBalls,
        maxWickets: c.maxWickets,
      );
      _onSecondInnings = false;
      _isBowlingNow = false;
    } else {
      if (c.format == MatchFormat.fullMatch) {
        _innings1 = InningsState(
          battingTeam: c.opponentTeam,
          bowlingTeam: c.playerTeam,
          maxBalls: maxBalls,
          maxWickets: c.maxWickets,
        );
        _onSecondInnings = false;
        _isBowlingNow = true;
      } else {
        _innings1 = AiOpponent.simulateInnings(
          battingTeam: c.opponentTeam,
          bowlingTeam: c.playerTeam,
          maxOvers: c.maxOvers,
          maxWickets: c.maxWickets,
          difficulty: c.difficulty,
          pitch: c.pitch,
          rng: _rng,
        );
        _innings2 = InningsState(
          battingTeam: c.playerTeam,
          bowlingTeam: c.opponentTeam,
          maxBalls: maxBalls,
          maxWickets: c.maxWickets,
          targetRuns: _innings1.totalRuns + 1,
        );
        _onSecondInnings = true;
        _isBowlingNow = false;
      }
    }
  }

  void _launchNextAiDelivery() {
    if (_matchFinished || _paused || _activeInnings.isComplete) return;
    final innings = _activeInnings;
    final plan = _practiceDelivery != null
        ? BowlingEngine.createDelivery(
            type: _practiceDelivery!,
            targetX: (_rng.nextDouble() - 0.5) * 0.50,
            targetY: _practiceDelivery == DeliveryType.yorker
                ? 0.92
                : (_practiceDelivery == DeliveryType.bouncer ? 0.39 : 0.68),
            bowler: innings.currentBowler,
            difficulty: widget.config.difficulty,
            pitch: widget.config.pitch,
            careerBowlingBonus: 0,
            rng: _rng,
            allowExtras: false,
          )
        : AiOpponent.planAiDelivery(
            bowler: innings.currentBowler,
            difficulty: widget.config.difficulty,
            pitch: widget.config.pitch,
            ballsRemaining: innings.ballsRemaining,
            rng: _rng,
            allowExtras: widget.config.mode != GameMode.practice,
          );

    String? preBallHint;
    if (!innings.isEndless &&
        innings.ballsRemaining == 1 &&
        innings.targetRuns != null) {
      preBallHint = 'LAST BALL';
    }

    setState(() {
      _waitingNextBall = false;
      _timingBadge = null;
      if (preBallHint != null) {
        _bannerText = preBallHint;
        _bannerSub = 'Need ${innings.runsNeeded}';
        _bannerColor = CMTheme.orange;
      }
    });

    _game.startBattingDelivery(
      plan: plan,
      batter: innings.currentStriker,
      bowler: innings.currentBowler,
      difficulty: widget.config.difficulty,
      isFreeHit: innings.nextBallIsFreeHit,
      careerBattingBonus: widget.store.snapshot.career.battingBonus,
      careerPowerBonus: widget.store.snapshot.career.powerBonus,
      rng: _rng,
    );
  }

  void _playerBowlBall() {
    if (_matchFinished || _paused || !_isBowlingNow) return;
    if (_game.phase != BallPhase.idle) return;
    widget.store.audio.tap();

    final innings = _activeInnings;
    final plan = BowlingEngine.createDelivery(
      type: _selectedDelivery,
      targetX: _game.bowlingTargetX,
      targetY: _game.bowlingTargetY,
      bowler: innings.currentBowler,
      difficulty: widget.config.difficulty,
      pitch: widget.config.pitch,
      careerBowlingBonus: widget.store.snapshot.career.bowlingBonus,
      rng: _rng,
    );

    final (shot, dir, timing) = AiOpponent.decideAiShot(
      delivery: plan,
      batter: innings.currentStriker,
      difficulty: widget.config.difficulty,
      chasePressure:
          innings.targetRuns != null && innings.requiredRunRate > 9.0,
      rng: _rng,
    );
    final outcome = BattingEngine.resolveShot(
      delivery: plan,
      shotType: shot,
      direction: dir,
      timing: timing,
      batter: innings.currentStriker,
      bowler: innings.currentBowler,
      difficulty: widget.config.difficulty,
      pitch: widget.config.pitch,
      isFreeHit: innings.nextBallIsFreeHit,
      careerBattingBonus: 0,
      careerPowerBonus: 0,
      rng: _rng,
    );

    setState(() {
      _waitingNextBall = false;
      _timingBadge = null;
    });
    _game.startPreResolvedDelivery(plan: plan, outcome: outcome);
  }

  void _handleSwingFeedback(TimingRating rating) {
    final (text, color) = switch (rating) {
      TimingRating.perfect => ('PERFECT!', CMTheme.gold),
      TimingRating.good => ('GOOD', CMTheme.green),
      TimingRating.early => ('EARLY', CMTheme.orange),
      TimingRating.late => ('LATE', CMTheme.orange),
      TimingRating.missed => ('MISSED', CMTheme.red),
    };
    setState(() {
      _timingBadge = text;
      _timingColor = color;
    });
  }

  void _handleDeliveryResolved(DeliveryOutcome outcome) {
    if (_matchFinished) return;
    final innings = _activeInnings;
    final applied = innings.applyOutcome(outcome);
    if (!applied) return;

    if (outcome.isWicket) {
      widget.store.audio.wicket();
    } else if (outcome.isSix) {
      widget.store.audio.six();
    } else if (outcome.isFour) {
      widget.store.audio.boundary();
    } else if (outcome.runsOffBat > 0) {
      widget.store.audio.batHit(
        perfect: outcome.timing == TimingRating.perfect,
      );
    } else if (outcome.timing == TimingRating.early ||
        outcome.timing == TimingRating.late) {
      widget.store.audio.edge();
    } else {
      widget.store.audio.dot();
    }

    String? banner;
    String? sub;
    Color bColor = CMTheme.gold;
    final batterRuns = innings.strikerStats.runs;

    if (outcome.isWicket) {
      banner = 'OUT!';
      sub = outcome.dismissalType?.name.toUpperCase() ?? 'WICKET';
      bColor = CMTheme.red;
    } else if (outcome.isSix) {
      banner = 'SIX!';
      sub = '+6 HUGE HIT';
      bColor = CMTheme.gold;
    } else if (outcome.isFour) {
      banner = 'FOUR!';
      sub = '+4 BOUNDARY';
      bColor = CMTheme.green;
    } else if (batterRuns >= 100 && _lastMilestone < 100) {
      _lastMilestone = 100;
      banner = 'CENTURY!';
      sub = '100 UP!';
      bColor = CMTheme.gold;
    } else if (batterRuns >= 50 && _lastMilestone < 50) {
      _lastMilestone = 50;
      banner = 'FIFTY!';
      sub = 'HALF CENTURY';
      bColor = CMTheme.gold;
    } else if (outcome.extraType == ExtraType.wide) {
      banner = 'WIDE';
      sub = '+1 EXTRA';
      bColor = CMTheme.orange;
    } else if (outcome.extraType == ExtraType.noBall) {
      banner = 'NO BALL';
      sub = 'FREE HIT NEXT';
      bColor = CMTheme.orange;
    }

    setState(() {
      _commentary = outcome.commentary;
      _bannerText = banner;
      _bannerSub = sub;
      _bannerColor = bColor;
    });
  }

  void _handleReadyForNextBall() {
    if (!mounted || _matchFinished) return;
    setState(() {
      _bannerText = null;
      _bannerSub = null;
    });

    if (widget.config.mode == GameMode.practice) {
      if (_activeInnings.isComplete) {
        _innings1 = InningsState(
          battingTeam: widget.config.playerTeam,
          bowlingTeam: widget.config.opponentTeam,
          maxBalls: 9999,
          maxWickets: 99,
          isEndless: true,
        );
      }
      _launchNextAiDelivery();
      return;
    }

    if (_activeInnings.isComplete) {
      if (!_onSecondInnings && !widget.config.isEndless) {
        _transitionToSecondInnings();
      } else {
        _finishMatch();
      }
      return;
    }

    if (_isBowlingNow) {
      setState(() => _waitingNextBall = true);
    } else {
      _launchNextAiDelivery();
    }
  }

  void _transitionToSecondInnings() {
    final c = widget.config;
    final maxBalls = c.presetBalls ?? (c.maxOvers * 6);
    final target = _innings1.totalRuns + 1;
    _lastMilestone = 0;

    if (c.mode == GameMode.passAndPlay) {
      _innings2 = InningsState(
        battingTeam: c.opponentTeam,
        bowlingTeam: c.playerTeam,
        maxBalls: maxBalls,
        maxWickets: c.maxWickets,
        targetRuns: target,
      );
      setState(() {
        _onSecondInnings = true;
        _isBowlingNow = false;
        _commentary = '${c.playerTwoName ?? "Player 2"} needs $target to win!';
      });
      _game.updateVisuals(
        stadiumTheme: c.stadium,
        pitchType: c.pitch,
        batterColor: Color(c.opponentTeam.primaryColorHex),
        batterAccent: Color(c.opponentTeam.accentColorHex),
        bowlerColor: Color(c.playerTeam.primaryColorHex),
        bowlerAccent: Color(c.playerTeam.accentColorHex),
        batId: widget.store.snapshot.equippedBatId,
        reduced: widget.store.snapshot.settings.reducedMotion,
        bowlingMode: false,
      );
      _showInningsBreakDialog(
        'INNINGS BREAK',
        '${c.playerOneName ?? "Player 1"} scored ${_innings1.scoreString}.\nPass to ${c.playerTwoName ?? "Player 2"} • Target $target',
        onContinue: _launchNextAiDelivery,
      );
      return;
    }

    if (c.playerBatsFirst) {
      if (c.format == MatchFormat.fullMatch) {
        _innings2 = InningsState(
          battingTeam: c.opponentTeam,
          bowlingTeam: c.playerTeam,
          maxBalls: maxBalls,
          maxWickets: c.maxWickets,
          targetRuns: target,
        );
        setState(() {
          _onSecondInnings = true;
          _isBowlingNow = true;
          _waitingNextBall = true;
          _commentary = 'Defend $target! Tap the pitch to aim.';
        });
        _game.updateVisuals(
          stadiumTheme: c.stadium,
          pitchType: c.pitch,
          batterColor: Color(c.opponentTeam.primaryColorHex),
          batterAccent: Color(c.opponentTeam.accentColorHex),
          bowlerColor: _resolveBatterJersey(),
          bowlerAccent: Color(c.playerTeam.accentColorHex),
          batId: widget.store.snapshot.equippedBatId,
          reduced: widget.store.snapshot.settings.reducedMotion,
          bowlingMode: true,
        );
        _showInningsBreakDialog(
          'TIME TO BOWL',
          'You posted ${_innings1.scoreString} (${_innings1.oversFormatted} ov).\nDefend $target runs!',
        );
      } else {
        _innings2 = AiOpponent.simulateInnings(
          battingTeam: c.opponentTeam,
          bowlingTeam: c.playerTeam,
          maxOvers: c.maxOvers,
          maxWickets: c.maxWickets,
          difficulty: c.difficulty,
          pitch: c.pitch,
          targetRuns: target,
          rng: _rng,
        );
        _onSecondInnings = true;
        _finishMatch();
      }
    } else {
      _innings2 = InningsState(
        battingTeam: c.playerTeam,
        bowlingTeam: c.opponentTeam,
        maxBalls: maxBalls,
        maxWickets: c.maxWickets,
        targetRuns: target,
      );
      setState(() {
        _onSecondInnings = true;
        _isBowlingNow = false;
        _commentary = 'Chase $target in $maxBalls balls!';
      });
      _game.updateVisuals(
        stadiumTheme: c.stadium,
        pitchType: c.pitch,
        batterColor: _resolveBatterJersey(),
        batterAccent: Color(c.playerTeam.accentColorHex),
        bowlerColor: Color(c.opponentTeam.primaryColorHex),
        bowlerAccent: Color(c.opponentTeam.accentColorHex),
        batId: widget.store.snapshot.equippedBatId,
        reduced: widget.store.snapshot.settings.reducedMotion,
        bowlingMode: false,
      );
      _showInningsBreakDialog(
        'YOUR TURN TO BAT',
        '${c.opponentTeam.name} posted ${_innings1.scoreString}.\nTarget: $target runs!',
        onContinue: _launchNextAiDelivery,
      );
    }
  }

  void _showInningsBreakDialog(
    String title,
    String body, {
    VoidCallback? onContinue,
  }) {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(
          title,
          style: CMTheme.displayStyle(size: 22, color: CMTheme.gold),
        ),
        content: Text(
          body,
          style: const TextStyle(color: CMTheme.textMuted, height: 1.4),
        ),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onContinue?.call();
            },
            child: const Text('LET\'S GO'),
          ),
        ],
      ),
    );
  }

  Future<void> _finishMatch() async {
    if (_matchFinished) return;
    _matchFinished = true;
    widget.store.audio.stopAmbience();

    final c = widget.config;
    final InningsState playerInn;
    final InningsState oppInn;

    if (c.isEndless) {
      playerInn = _innings1;
      oppInn = _innings1;
    } else if (c.presetTarget != null) {
      oppInn = _innings1;
      playerInn = _innings2!;
    } else if (c.playerBatsFirst) {
      playerInn = _innings1;
      oppInn = _innings2 ?? _innings1;
    } else {
      oppInn = _innings1;
      playerInn = _innings2 ?? _innings1;
    }

    final isTie = !c.isEndless && playerInn.totalRuns == oppInn.totalRuns;
    final playerWon = c.isEndless
        ? playerInn.totalRuns > 0
        : (c.presetTarget != null
              ? playerInn.targetReached
              : playerInn.totalRuns > oppInn.totalRuns);

    if (playerWon) {
      widget.store.audio.victory();
    } else {
      widget.store.audio.defeat();
    }

    var stars = 0;
    if (c.mode == GameMode.chaseMaster && playerWon) {
      stars = playerInn.wickets == 0
          ? 3
          : (playerInn.ballsRemaining >= 2 ? 2 : 1);
    }

    final xp =
        ((playerWon ? 65 : 25) +
                playerInn.totalRuns * 1.2 +
                playerInn.sixes * 6 +
                playerInn.fours * 3)
            .round() *
        c.difficulty.xpMultiplier;

    final headline = switch (c.mode) {
      GameMode.endlessBatting => '${playerInn.totalRuns} RUNS',
      GameMode.passAndPlay =>
        isTie
            ? 'MATCH TIED!'
            : (playerWon
                  ? '${(c.playerOneName ?? "PLAYER 1").toUpperCase()} WINS!'
                  : '${(c.playerTwoName ?? "PLAYER 2").toUpperCase()} WINS!'),
      _ => isTie ? 'MATCH TIED!' : (playerWon ? 'MATCH WON!' : 'MATCH LOST'),
    };

    final subtitle = switch (c.mode) {
      GameMode.endlessBatting =>
        'Faced ${playerInn.legalBalls} balls • ${playerInn.sixes} sixes',
      _ =>
        isTie
            ? 'Level on ${playerInn.totalRuns} runs!'
            : (playerWon
                  ? (c.playerBatsFirst
                        ? 'Won by ${playerInn.totalRuns - oppInn.totalRuns} runs'
                        : 'Won with ${playerInn.ballsRemaining} balls left')
                  : (c.playerBatsFirst
                        ? 'Lost with ${oppInn.ballsRemaining} balls left'
                        : 'Fell short by ${max(1, oppInn.totalRuns - playerInn.totalRuns)} runs')),
    };

    final (bestW, bestR) = oppInn.bestBowlerFigures;

    final summary = MatchResultSummary(
      matchId: c.matchId,
      mode: c.mode,
      playerWon: playerWon,
      isTie: isTie,
      headline: headline,
      subtitle: subtitle,
      playerScore: playerInn.totalRuns,
      playerWickets: playerInn.wickets,
      playerOvers: playerInn.oversFormatted,
      opponentScore: c.presetTarget != null
          ? c.presetTarget! - 1
          : oppInn.totalRuns,
      opponentWickets: oppInn.wickets,
      opponentOvers: oppInn.oversFormatted,
      playerFours: playerInn.fours,
      playerSixes: playerInn.sixes,
      highestIndividualScore: playerInn.highestIndividualScore,
      bestBowlerWickets: c.format == MatchFormat.fullMatch ? bestW : 0,
      bestBowlerRuns: c.format == MatchFormat.fullMatch ? bestR : 0,
      xpEarned: xp.round(),
      starsEarned: stars,
      playerTeamName: c.mode == GameMode.passAndPlay
          ? (c.playerOneName ?? c.playerTeam.name)
          : c.playerTeam.name,
      opponentTeamName: c.mode == GameMode.passAndPlay
          ? (c.playerTwoName ?? c.opponentTeam.name)
          : c.opponentTeam.name,
      scenarioId: c.scenarioId,
      tournamentFixtureIndex: c.tournamentFixtureIndex,
      playerBattedFirst: c.playerBatsFirst,
    );

    final unlocked = await widget.store.recordMatchResult(
      summary,
      maxConsecutiveSixes: playerInn.maxConsecutiveSixes,
      ballsToFifty: playerInn.ballsToFifty,
      ballsToCentury: playerInn.ballsToCentury,
      endlessBallsFaced: c.isEndless ? playerInn.legalBalls : 0,
    );

    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          store: widget.store,
          config: c,
          result: summary,
          innings1: _innings1,
          innings2: _innings2,
          newlyUnlockedAchievements: unlocked,
        ),
      ),
    );
  }

  void _togglePause() {
    widget.store.audio.tap();
    setState(() {
      _paused = !_paused;
      if (_paused) {
        _game.pauseEngine();
        widget.store.audio.stopAmbience();
      } else {
        _game.resumeEngine();
        widget.store.audio.startAmbience();
      }
    });
  }

  void _onSwipeDirection(DragEndDetails details) {
    if (_isBowlingNow) return;
    final vx = details.velocity.pixelsPerSecond.dx;
    if (vx.abs() < 110) return;
    widget.store.audio.swipe();
    setState(() {
      if (vx > 0) {
        _selectedDir = vx > 520 ? ShotDirection.cut : ShotDirection.cover;
      } else {
        _selectedDir = vx < -520 ? ShotDirection.pull : ShotDirection.onDrive;
      }
      _game.setPreviewDirection(_selectedDir);
    });
  }

  void _cycleDir(int step) {
    final dirs = ShotDirection.values;
    final nextIdx =
        (dirs.indexOf(_selectedDir) + step + dirs.length) % dirs.length;
    widget.store.audio.swipe();
    setState(() {
      _selectedDir = dirs[nextIdx];
      _game.setPreviewDirection(_selectedDir);
    });
  }

  @override
  Widget build(BuildContext context) {
    final inn = _activeInnings;
    final leftHanded = widget.store.snapshot.settings.leftHandedControls;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_paused) _togglePause();
      },
      child: Scaffold(
        backgroundColor: CMTheme.bg,
        body: Stack(
          children: [
            // Fullscreen 2.5D Flame canvas
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  if (_game.phase == BallPhase.postHit) {
                    _game.skipCelebration();
                  }
                },
                onHorizontalDragEnd: _isBowlingNow ? null : _onSwipeDirection,
                onTapDown: _isBowlingNow
                    ? (details) {
                        final box = context.findRenderObject() as RenderBox?;
                        if (box == null) return;
                        final s = box.size;
                        final local = details.localPosition;
                        if (local.dy > s.height * 0.36 &&
                            local.dy < s.height * 0.80) {
                          final nx =
                              ((local.dx - s.width * 0.5) / (s.width * 0.165))
                                  .clamp(-1.05, 1.05);
                          final ny =
                              ((local.dy - s.height * 0.40) / (s.height * 0.41))
                                  .clamp(0.35, 0.95);
                          setState(() => _game.setBowlingTarget(nx, ny));
                        }
                      }
                    : null,
                child: GameWidget(game: _game),
              ),
            ),

            // Compact TV-Broadcast Scoreboard HUD
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 6, 10, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _BroadcastScorebar(innings: inn, onPause: _togglePause),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: inn.currentOverBalls
                                    .map(
                                      (r) => Padding(
                                        padding: const EdgeInsets.only(
                                          right: 4,
                                        ),
                                        child: DeliveryChip(text: r.chipText),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                          if (widget.config.mode == GameMode.practice)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                              ),
                              decoration: BoxDecoration(
                                color: CMTheme.bg.withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: CMTheme.border),
                              ),
                              child: DropdownButton<DeliveryType?>(
                                value: _practiceDelivery,
                                dropdownColor: CMTheme.surface,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.white,
                                ),
                                underline: const SizedBox.shrink(),
                                isDense: true,
                                hint: const Text(
                                  'Mix',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: CMTheme.gold,
                                  ),
                                ),
                                items: [
                                  const DropdownMenuItem<DeliveryType?>(
                                    value: null,
                                    child: Text('Random Mix'),
                                  ),
                                  ...DeliveryType.values.map(
                                    (d) => DropdownMenuItem<DeliveryType?>(
                                      value: d,
                                      child: Text(d.shortLabel),
                                    ),
                                  ),
                                ],
                                onChanged: (v) =>
                                    setState(() => _practiceDelivery = v),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Kinetic Broadcast Callout Overlay
            if (_bannerText != null || _timingBadge != null)
              Positioned(
                top: MediaQuery.of(context).size.height * 0.21,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  child: Column(
                    children: [
                      if (_timingBadge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: CMTheme.bg.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: _timingColor, width: 2),
                          ),
                          child: Text(
                            _timingBadge!,
                            style: TextStyle(
                              color: _timingColor,
                              fontWeight: FontWeight.w900,
                              fontStyle: FontStyle.italic,
                              fontSize: 13,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      if (_bannerText != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _bannerText!,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 42,
                            fontWeight: FontWeight.w900,
                            fontStyle: FontStyle.italic,
                            color: _bannerColor,
                            letterSpacing: 1.6,
                            height: 1.0,
                            shadows: const [
                              Shadow(blurRadius: 18, color: Colors.black),
                              Shadow(
                                offset: Offset(0, 3),
                                color: Colors.black54,
                              ),
                            ],
                          ),
                        ),
                        if (_bannerSub != null)
                          Container(
                            margin: const EdgeInsets.only(top: 3),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _bannerColor,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _bannerSub!,
                              style: const TextStyle(
                                color: Color(0xFF0A101E),
                                fontSize: 10,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),

            // Minimal, Uncluttered Bottom Arcade Control Dock
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        CMTheme.bg.withValues(alpha: 0.0),
                        CMTheme.bg.withValues(alpha: 0.65),
                        CMTheme.bg.withValues(alpha: 0.90),
                      ],
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _commentary,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          shadows: [Shadow(color: Colors.black, blurRadius: 4)],
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (!_isBowlingNow) ...[
                        // Compact aim switcher pill (also swipe screen anytime!)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _AimArrowButton(
                              icon: Icons.chevron_left_rounded,
                              onTap: () => _cycleDir(1),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: CMTheme.bg.withValues(alpha: 0.80),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: CMTheme.gold.withValues(alpha: 0.65),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(
                                    Icons.explore_outlined,
                                    size: 13,
                                    color: CMTheme.gold,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    _selectedDir.label.toUpperCase(),
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w900,
                                      color: CMTheme.gold,
                                      letterSpacing: 0.9,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            _AimArrowButton(
                              icon: Icons.chevron_right_rounded,
                              onTap: () => _cycleDir(-1),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(children: _buildShotButtons(leftHanded)),
                      ] else ...[
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: DeliveryType.values.map((dt) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    dt.shortLabel,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  selected: _selectedDelivery == dt,
                                  selectedColor: CMTheme.cyan,
                                  onSelected: (_) =>
                                      setState(() => _selectedDelivery = dt),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SportPlayButton(
                          label: _waitingNextBall
                              ? 'BOWL DELIVERY'
                              : 'DELIVERING...',
                          icon: Icons.sports_baseball_rounded,
                          colorStart: const Color(0xFF39C8FF),
                          colorEnd: const Color(0xFF0B85D6),
                          height: 52,
                          onPressed: _playerBowlBall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Pause Overlay
            if (_paused)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withValues(alpha: 0.78),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.all(28),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: CMTheme.surface,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: CMTheme.orange, width: 1.8),
                        boxShadow: [
                          BoxShadow(
                            color: CMTheme.orange.withValues(alpha: 0.25),
                            blurRadius: 30,
                          ),
                        ],
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'TIME OUT',
                            style: CMTheme.displayStyle(
                              size: 28,
                              color: CMTheme.gold,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            '${inn.battingTeam.code} ${inn.scoreString} (${inn.oversFormatted} ov)',
                            style: const TextStyle(
                              color: CMTheme.textMuted,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 20),
                          SportPlayButton(
                            label: 'RESUME',
                            icon: Icons.play_arrow_rounded,
                            height: 50,
                            onPressed: _togglePause,
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('RESTART MATCH'),
                              onPressed: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => GameplayScreen(
                                      store: widget.store,
                                      config: MatchConfig(
                                        matchId:
                                            'm_${DateTime.now().millisecondsSinceEpoch}',
                                        mode: widget.config.mode,
                                        playerTeam: widget.config.playerTeam,
                                        opponentTeam:
                                            widget.config.opponentTeam,
                                        maxOvers: widget.config.maxOvers,
                                        maxWickets: widget.config.maxWickets,
                                        difficulty: widget.config.difficulty,
                                        format: widget.config.format,
                                        pitch: widget.config.pitch,
                                        stadium: widget.config.stadium,
                                        playerBatsFirst:
                                            widget.config.playerBatsFirst,
                                        presetTarget:
                                            widget.config.presetTarget,
                                        presetBalls: widget.config.presetBalls,
                                        seed: DateTime.now()
                                            .millisecondsSinceEpoch,
                                        scenarioId: widget.config.scenarioId,
                                        tournamentFixtureIndex: widget
                                            .config
                                            .tournamentFixtureIndex,
                                        isEndless: widget.config.isEndless,
                                        playerOneName:
                                            widget.config.playerOneName,
                                        playerTwoName:
                                            widget.config.playerTwoName,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text(
                              'QUIT TO LOBBY',
                              style: TextStyle(
                                color: CMTheme.red,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _buildShotButtons(bool leftHanded) {
    final btns = [
      Expanded(
        child: _ArcadeShotPad(
          label: 'DEFEND',
          icon: Icons.shield_rounded,
          color: CMTheme.cyan,
          onTap: () => _game.triggerShot(ShotType.defensive, _selectedDir),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        flex: 2,
        child: _ArcadeShotPad(
          label: 'DRIVE',
          icon: Icons.sports_cricket_rounded,
          color: CMTheme.green,
          onTap: () => _game.triggerShot(ShotType.grounded, _selectedDir),
          emphasized: true,
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _ArcadeShotPad(
          label: 'LOFT',
          icon: Icons.rocket_launch_rounded,
          color: CMTheme.orange,
          onTap: () => _game.triggerShot(ShotType.lofted, _selectedDir),
        ),
      ),
    ];
    return leftHanded ? btns.reversed.toList() : btns;
  }
}

class _BroadcastScorebar extends StatelessWidget {
  final InningsState innings;
  final VoidCallback onPause;

  const _BroadcastScorebar({required this.innings, required this.onPause});

  @override
  Widget build(BuildContext context) {
    final teamColor = Color(innings.battingTeam.primaryColorHex);
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xE0070E1C),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 12)],
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          // Team color ribbon strip
          Container(
            width: 58,
            padding: const EdgeInsets.symmetric(vertical: 10),
            color: teamColor,
            alignment: Alignment.center,
            child: Text(
              innings.battingTeam.code,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
                fontSize: 15,
                letterSpacing: 0.6,
              ),
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        innings.scoreString,
                        style: const TextStyle(
                          fontSize: 21,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(width: 7),
                      Text(
                        '${innings.oversFormatted} OV',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: CMTheme.textMuted,
                        ),
                      ),
                      if (innings.nextBallIsFreeHit) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: CMTheme.gold,
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'FREE HIT',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w900,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  Text(
                    innings.targetRuns != null
                        ? 'NEED ${innings.runsNeeded} OFF ${innings.ballsRemaining}  •  RRR ${innings.requiredRunRate.toStringAsFixed(1)}'
                        : '${innings.currentStriker.shortName} ${innings.strikerStats.runs}(${innings.strikerStats.balls})  •  CRR ${innings.runRate.toStringAsFixed(1)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: innings.targetRuns != null
                          ? CMTheme.gold
                          : CMTheme.green,
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            onPressed: onPause,
            icon: const Icon(
              Icons.pause_rounded,
              color: Colors.white,
              size: 22,
            ),
            tooltip: 'Pause',
          ),
        ],
      ),
    );
  }
}

class _AimArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _AimArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }
}

class _ArcadeShotPad extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  final bool emphasized;

  const _ArcadeShotPad({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
    this.emphasized = false,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color.withValues(alpha: emphasized ? 0.92 : 0.80),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: EdgeInsets.symmetric(vertical: emphasized ? 13 : 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: Colors.white.withValues(alpha: emphasized ? 0.55 : 0.28),
              width: 1.4,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: emphasized ? 23 : 20),
              const SizedBox(height: 2),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontStyle: FontStyle.italic,
                  fontSize: 12,
                  letterSpacing: 0.8,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
