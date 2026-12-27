import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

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

  String _commentary = 'Get ready! Watch the ring and swing.';
  String? _bannerText;
  Color _bannerColor = CMTheme.gold;
  String? _timingBadge;
  Color _timingColor = CMTheme.green;

  InningsState get _activeInnings =>
      _onSecondInnings ? (_innings2 ?? _innings1) : _innings1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _rng = Random(widget.config.seed);
    _setupMatch();

    final jersey = _resolveBatterJersey();
    _game = CricketGame(
      stadium: widget.config.stadium,
      pitch: widget.config.pitch,
      batterJerseyColor: jersey,
      bowlerJerseyColor: Color(widget.config.opponentTeam.primaryColorHex),
      equippedBatId: widget.store.snapshot.equippedBatId,
      reducedMotion: widget.store.snapshot.settings.reducedMotion,
      isBowlingMode: _isBowlingNow,
      onDeliveryResolved: _handleDeliveryResolved,
      onReadyForNextBall: _handleReadyForNextBall,
      onSwingFeedback: _handleSwingFeedback,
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
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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
      // Chase Master / Daily Challenge: start directly at chasing innings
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
        // Sim opposition innings instantly for batting-only chase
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
            targetX: (_rng.nextDouble() - 0.5) * 0.55,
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

    setState(() {
      _waitingNextBall = false;
      _timingBadge = null;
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

    // Audio feedback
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
    Color bColor = CMTheme.gold;
    if (outcome.isWicket) {
      banner = 'WICKET!';
      bColor = CMTheme.red;
    } else if (outcome.isSix) {
      banner = 'SIX! 6';
      bColor = CMTheme.gold;
    } else if (outcome.isFour) {
      banner = 'FOUR! 4';
      bColor = CMTheme.green;
    } else if (outcome.extraType == ExtraType.wide) {
      banner = 'WIDE +1';
      bColor = CMTheme.orange;
    } else if (outcome.extraType == ExtraType.noBall) {
      banner = 'NO BALL • FREE HIT';
      bColor = CMTheme.orange;
    }

    setState(() {
      _commentary = outcome.commentary;
      _bannerText = banner;
      _bannerColor = bColor;
    });
  }

  void _handleReadyForNextBall() {
    if (!mounted || _matchFinished) return;
    setState(() => _bannerText = null);

    // Practice mode endless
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
        bowlerColor: Color(c.playerTeam.primaryColorHex),
        batId: widget.store.snapshot.equippedBatId,
        reduced: widget.store.snapshot.settings.reducedMotion,
        bowlingMode: false,
      );
      _showInningsBreakDialog(
        'Innings Break',
        '${c.playerOneName ?? "Player 1"} scored ${_innings1.scoreString}.\nHand phone to ${c.playerTwoName ?? "Player 2"} — Target: $target',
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
          _commentary = 'Defend $target! Aim on the pitch and tap BOWL.';
        });
        _game.updateVisuals(
          stadiumTheme: c.stadium,
          pitchType: c.pitch,
          batterColor: Color(c.opponentTeam.primaryColorHex),
          bowlerColor: _resolveBatterJersey(),
          batId: widget.store.snapshot.equippedBatId,
          reduced: widget.store.snapshot.settings.reducedMotion,
          bowlingMode: true,
        );
        _showInningsBreakDialog(
          'Time to Bowl!',
          'You posted ${_innings1.scoreString} (${_innings1.oversFormatted} ov).\nDefend $target runs!',
        );
      } else {
        // Simulate opponent chase automatically for batting-only mode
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
        _commentary = 'Chase $target runs in $maxBalls balls!';
      });
      _game.updateVisuals(
        stadiumTheme: c.stadium,
        pitchType: c.pitch,
        batterColor: _resolveBatterJersey(),
        bowlerColor: Color(c.opponentTeam.primaryColorHex),
        batId: widget.store.snapshot.equippedBatId,
        reduced: widget.store.snapshot.settings.reducedMotion,
        bowlingMode: false,
      );
      _showInningsBreakDialog(
        'Your Turn to Bat!',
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
        backgroundColor: CMTheme.surface,
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w900)),
        content: Text(body, style: const TextStyle(color: CMTheme.textMuted)),
        actions: [
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              onContinue?.call();
            },
            child: const Text('CONTINUE'),
          ),
        ],
      ),
    );
  }

  Future<void> _finishMatch() async {
    if (_matchFinished) return;
    _matchFinished = true;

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

    final bool isTie = !c.isEndless && playerInn.totalRuns == oppInn.totalRuns;
    final bool playerWon = c.isEndless
        ? playerInn.totalRuns > 0
        : (c.presetTarget != null
              ? playerInn.targetReached
              : playerInn.totalRuns > oppInn.totalRuns);

    if (playerWon) {
      widget.store.audio.victory();
    } else {
      widget.store.audio.defeat();
    }

    int stars = 0;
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
      GameMode.endlessBatting => 'Innings Over: ${playerInn.totalRuns} Runs',
      GameMode.passAndPlay =>
        isTie
            ? 'Match Tied!'
            : (playerWon
                  ? '${c.playerOneName ?? "Player 1"} Wins!'
                  : '${c.playerTwoName ?? "Player 2"} Wins!'),
      _ => isTie ? 'Match Tied!' : (playerWon ? 'VICTORY!' : 'DEFEAT'),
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
      } else {
        _game.resumeEngine();
      }
    });
  }

  void _onSwipeDirection(DragEndDetails details) {
    if (_isBowlingNow) return;
    final vx = details.velocity.pixelsPerSecond.dx;
    if (vx.abs() < 120) return;
    setState(() {
      if (vx > 0) {
        _selectedDir = vx > 550 ? ShotDirection.cut : ShotDirection.cover;
      } else {
        _selectedDir = vx < -550 ? ShotDirection.pull : ShotDirection.onDrive;
      }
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
        body: Stack(
          children: [
            // Fullscreen Flame 2D Canvas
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
                        final size = box.size;
                        final local = details.localPosition;
                        if (local.dy > size.height * 0.34 &&
                            local.dy < size.height * 0.78) {
                          final nx =
                              ((local.dx - size.width * 0.5) /
                                      (size.width * 0.16))
                                  .clamp(-1.05, 1.05);
                          final ny =
                              ((local.dy - size.height * 0.35) /
                                      (size.height * 0.45))
                                  .clamp(0.35, 0.95);
                          setState(() => _game.setBowlingTarget(nx, ny));
                        }
                      }
                    : null,
                child: GameWidget(game: _game),
              ),
            ),

            // Top Scoreboard HUD
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: CMTheme.bg.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: CMTheme.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        '${inn.battingTeam.code} ${inn.scoreString}',
                                        style: const TextStyle(
                                          fontSize: 20,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        '(${inn.oversFormatted} ov)',
                                        style: const TextStyle(
                                          fontSize: 12,
                                          color: CMTheme.textMuted,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (inn.nextBallIsFreeHit) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: CMTheme.gold,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: const Text(
                                            'FREE HIT',
                                            style: TextStyle(
                                              color: Colors.black,
                                              fontSize: 9,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    inn.targetRuns != null
                                        ? 'Need ${inn.runsNeeded} off ${inn.ballsRemaining} • RRR ${inn.requiredRunRate.toStringAsFixed(1)}'
                                        : '${inn.currentStriker.shortName} ${inn.strikerStats.runs}(${inn.strikerStats.balls}) • CRR ${inn.runRate.toStringAsFixed(1)}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: inn.targetRuns != null
                                          ? CMTheme.gold
                                          : CMTheme.green,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: _togglePause,
                              icon: const Icon(
                                Icons.pause_rounded,
                                color: Colors.white,
                              ),
                              tooltip: 'Pause',
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 6),
                      // Current over chips & commentary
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
                                          right: 5,
                                        ),
                                        child: DeliveryChip(text: r.chipText),
                                      ),
                                    )
                                    .toList(),
                              ),
                            ),
                          ),
                          if (widget.config.mode == GameMode.practice)
                            DropdownButton<DeliveryType?>(
                              value: _practiceDelivery,
                              dropdownColor: CMTheme.surface,
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.white,
                              ),
                              underline: const SizedBox.shrink(),
                              hint: const Text(
                                'Random Ball',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: CMTheme.gold,
                                ),
                              ),
                              items: [
                                const DropdownMenuItem<DeliveryType?>(
                                  value: null,
                                  child: Text('Random'),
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
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Timing & Celebration Overlay
            if (_bannerText != null || _timingBadge != null)
              Positioned(
                top: MediaQuery.of(context).size.height * 0.24,
                left: 0,
                right: 0,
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
                            border: Border.all(color: _timingColor, width: 1.8),
                          ),
                          child: Text(
                            _timingBadge!,
                            style: TextStyle(
                              color: _timingColor,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 1.1,
                            ),
                          ),
                        ),
                      if (_bannerText != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          _bannerText!,
                          style: TextStyle(
                            fontSize: 38,
                            fontWeight: FontWeight.w900,
                            color: _bannerColor,
                            letterSpacing: 1.5,
                            shadows: const [
                              Shadow(blurRadius: 16, color: Colors.black87),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

            // Bottom Controls Panel (Batting or Bowling)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        CMTheme.bg.withValues(alpha: 0.0),
                        CMTheme.bg.withValues(alpha: 0.90),
                        CMTheme.bg,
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
                          fontSize: 12,
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (!_isBowlingNow) ...[
                        // Shot direction quick chips
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: ShotDirection.values.map((dir) {
                              final sel = _selectedDir == dir;
                              return Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: ChoiceChip(
                                  visualDensity: VisualDensity.compact,
                                  label: Text(
                                    dir.label,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  selected: sel,
                                  selectedColor: CMTheme.orange,
                                  onSelected: (_) =>
                                      setState(() => _selectedDir = dir),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        // 3 big accessible shot buttons
                        Row(children: _buildShotButtons(leftHanded)),
                      ] else ...[
                        // Bowling controls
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
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: CMTheme.cyan,
                              foregroundColor: const Color(0xFF041A26),
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                            icon: const Icon(Icons.sports_baseball),
                            label: Text(
                              _waitingNextBall
                                  ? 'BOWL DELIVERY'
                                  : 'DELIVERING...',
                            ),
                            onPressed: _playerBowlBall,
                          ),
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
                  color: Colors.black.withValues(alpha: 0.76),
                  child: Center(
                    child: Container(
                      margin: const EdgeInsets.all(28),
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: CMTheme.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: CMTheme.border),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text(
                            'PAUSED',
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('RESUME'),
                              onPressed: _togglePause,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton.icon(
                              icon: const Icon(Icons.refresh),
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
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text(
                                'QUIT TO MENU',
                                style: TextStyle(color: CMTheme.red),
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
        child: _ShotButton(
          label: 'DEFEND',
          icon: Icons.shield_outlined,
          color: CMTheme.cyan,
          onTap: () => _game.triggerShot(ShotType.defensive, _selectedDir),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _ShotButton(
          label: 'DRIVE',
          icon: Icons.sports_cricket,
          color: CMTheme.green,
          onTap: () => _game.triggerShot(ShotType.grounded, _selectedDir),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _ShotButton(
          label: 'LOFT',
          icon: Icons.rocket_launch,
          color: CMTheme.orange,
          onTap: () => _game.triggerShot(ShotType.lofted, _selectedDir),
        ),
      ),
    ];
    return leftHanded ? btns.reversed.toList() : btns;
  }
}

class _ShotButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ShotButton({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: Colors.white, size: 22),
              const SizedBox(height: 3),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
