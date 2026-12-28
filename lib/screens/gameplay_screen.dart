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
import '../core/gameplay/delivery_trajectory.dart';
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
  final _audioOwner = Object();

  late InningsState _innings1;
  InningsState? _innings2;
  bool _onSecondInnings = false;
  bool _isBowlingNow = false;
  bool _paused = false;
  bool _matchFinished = false;
  bool _waitingNextBall = false;
  bool _waitingReady = false;
  bool _waitingRelease = false;

  ShotDirection _selectedDir = ShotDirection.straight;
  DeliveryType _selectedDelivery = DeliveryType.goodLength;
  DeliveryType? _practiceDelivery;

  String _commentary = 'Watch the crease meter — tap DRIVE in the lime zone.';
  String? _bannerText;
  String? _bannerSub;
  Color _bannerColor = CMTheme.lime;
  String? _timingBadge;
  Color _timingColor = CMTheme.lime;
  int _lastMilestone = 0;

  InningsState get _activeInnings =>
      _onSecondInnings ? (_innings2 ?? _innings1) : _innings1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    widget.store.audio.startAmbience(owner: _audioOwner);

    _rng = Random(widget.config.seed);
    _setupMatch();
    if (_isBowlingNow) {
      _waitingNextBall = true;
      _commentary = 'Tap the pitch to aim. Then start your run-up.';
    }

    final jersey = _resolveBatterJersey();
    _game = CricketGame(
      stadium: widget.config.stadium,
      pitch: widget.config.pitch,
      batterJerseyColor: _isBowlingNow
          ? Color(widget.config.opponentTeam.primaryColorHex)
          : jersey,
      batterAccentColor: Color(_activeInnings.battingTeam.accentColorHex),
      bowlerJerseyColor: _isBowlingNow
          ? jersey
          : Color(widget.config.opponentTeam.primaryColorHex),
      bowlerAccentColor: Color(_activeInnings.bowlingTeam.accentColorHex),
      equippedBatId: widget.store.snapshot.equippedBatId,
      reducedMotion: widget.store.snapshot.settings.reducedMotion,
      timingAssist: widget.store.snapshot.settings.timingAssist,
      isBowlingMode: _isBowlingNow,
      onDeliveryResolved: _handleDeliveryResolved,
      onReadyForNextBall: _handleReadyForNextBall,
      onSwingFeedback: _handleSwingFeedback,
      onBallBounce: widget.store.audio.bounce,
      onBatContact: (outcome) {
        setState(
          () => _commentary = outcome.ballApexHeight > 0.22
              ? 'In the air…'
              : 'Off the bat.',
        );
        if (outcome.timing == TimingRating.early ||
            outcome.timing == TimingRating.late) {
          widget.store.audio.edge();
        } else {
          widget.store.audio.batHit(
            perfect: outcome.timing == TimingRating.perfect,
          );
        }
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _isBowlingNow || _matchFinished) return;
      _game.enterReadyState();
      setState(() {
        _waitingReady = true;
        _commentary = 'Watch the bounce, then time your shot at the crease.';
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      if (mounted && !_paused && !_matchFinished) {
        setState(() => _paused = true);
        _game.pauseEngine();
        widget.store.audio.stopAmbience(owner: _audioOwner);
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.store.audio.stopAmbience(owner: _audioOwner);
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

  void _confirmReadyAndStart() {
    if (!_waitingReady || !_game.isLoaded || _paused) return;
    widget.store.audio.tap();
    setState(() {
      _waitingReady = false;
      _commentary = 'Bowler running in. Get ready for the bounce.';
    });
    _launchNextAiDelivery();
  }

  void _launchNextAiDelivery() {
    if (_matchFinished || _paused || _activeInnings.isComplete) return;
    final innings = _activeInnings;
    final plan = _practiceDelivery != null
        ? BowlingEngine.createDelivery(
            type: _practiceDelivery!,
            targetX: (_rng.nextDouble() - 0.5) * 0.48,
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
      _waitingReady = false;
      _timingBadge = null;
      if (!innings.isEndless &&
          innings.ballsRemaining == 1 &&
          innings.targetRuns != null) {
        _bannerText = 'LAST BALL';
        _bannerSub = 'Need ${innings.runsNeeded}';
        _bannerColor = CMTheme.gold;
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
    if (_waitingRelease) {
      _game.timeBowlingRelease();
      setState(() {
        _waitingRelease = false;
        _commentary = 'Release set.';
      });
      return;
    }
    if (!_waitingNextBall || !_game.isLoaded || _game.phase != BallPhase.idle) {
      return;
    }
    setState(() {
      _waitingNextBall = false;
      _waitingRelease = true;
      _timingBadge = null;
      _commentary = 'Tap RELEASE when the marker reaches lime.';
    });
    _game.startBowlingRunUp(widget.config.difficulty, _releaseBall);
  }

  void _releaseBall() {
    final release = _game.releaseQuality;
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
      releaseQuality: release ?? 0.25,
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
      _waitingRelease = false;
      _timingBadge = release == null
          ? 'LATE RELEASE'
          : release >= 0.75
          ? 'ON TARGET'
          : release >= 0.35
          ? 'GOOD RELEASE'
          : 'POOR RELEASE';
      _timingColor = (release ?? 0) >= 0.75 ? CMTheme.lime : CMTheme.gold;
      final line = BowlingEngine.classifyLine(
        DeliveryTrajectory.creaseLine(plan.targetX, plan.swingAmount),
      );
      final length = plan.length.name.replaceAllMapped(
        RegExp('[A-Z]'),
        (m) => ' ${m[0]!.toLowerCase()}',
      );
      _commentary =
          '${plan.speedKph.round()} km/h  ·  $length  ·  ${line.name.replaceAllMapped(RegExp('[A-Z]'), (m) => ' ${m[0]!.toLowerCase()}')}';
    });
    _game.startPreResolvedDelivery(
      plan: plan,
      outcome: outcome,
      released: true,
    );
  }

  void _handleSwingFeedback(TimingRating rating) {
    final (text, color) = switch (rating) {
      TimingRating.perfect => ('PERFECT', CMTheme.lime),
      TimingRating.good => ('GOOD', CMTheme.chalk),
      TimingRating.early => ('EARLY', CMTheme.gold),
      TimingRating.late => ('LATE', CMTheme.gold),
      TimingRating.missed => ('MISSED', CMTheme.wicket),
    };
    setState(() {
      _timingBadge = text;
      _timingColor = color;
    });
  }

  void _handleDeliveryResolved(DeliveryOutcome outcome) {
    if (_matchFinished) return;
    final innings = _activeInnings;
    if (!innings.applyOutcome(outcome)) return;

    if (outcome.isWicket) {
      if (outcome.dismissalType == DismissalType.bowled) {
        widget.store.audio.stumps();
      } else {
        widget.store.audio.wicket();
      }
    } else if (outcome.isSix) {
      widget.store.audio.six();
    } else if (outcome.isFour) {
      widget.store.audio.boundary();
    } else if (outcome.timing == TimingRating.missed) {
      widget.store.audio.dot();
    }

    String? banner;
    String? sub;
    Color bColor = CMTheme.gold;
    final batterRuns = innings.strikerStats.runs;

    if (outcome.isWicket) {
      banner = 'WICKET';
      sub = outcome.dismissalType?.name.toUpperCase() ?? 'OUT';
      bColor = CMTheme.wicket;
    } else if (outcome.isSix) {
      banner = 'SIX';
      sub = '+6 RUNS';
      bColor = CMTheme.gold;
    } else if (outcome.isFour) {
      banner = 'FOUR';
      sub = '+4 RUNS';
      bColor = CMTheme.lime;
    } else if (batterRuns >= 100 && _lastMilestone < 100) {
      _lastMilestone = 100;
      banner = 'CENTURY';
      sub = '100 UP';
      bColor = CMTheme.gold;
    } else if (batterRuns >= 50 && _lastMilestone < 50) {
      _lastMilestone = 50;
      banner = 'FIFTY';
      sub = 'HALF CENTURY';
      bColor = CMTheme.gold;
    } else if (outcome.extraType == ExtraType.wide) {
      banner = 'WIDE';
      sub = '+1';
      bColor = CMTheme.gold;
    } else if (outcome.extraType == ExtraType.noBall) {
      banner = 'NO BALL';
      sub = 'FREE HIT';
      bColor = CMTheme.gold;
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
        _commentary = '${c.playerTwoName ?? "Player 2"} needs $target to win.';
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
        showTimingAssist: widget.store.snapshot.settings.timingAssist,
        bowlingMode: false,
      );
      _showInningsBreakDialog(
        'Innings Break',
        '${c.playerOneName ?? "Player 1"} scored ${_innings1.scoreString}.\nPass to ${c.playerTwoName ?? "Player 2"} — target $target.',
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
          _commentary = 'Defend $target — tap the pitch to aim.';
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
          showTimingAssist: widget.store.snapshot.settings.timingAssist,
          bowlingMode: true,
        );
        _showInningsBreakDialog(
          'Your Turn to Bowl',
          'You posted ${_innings1.scoreString} (${_innings1.oversFormatted} ov).\nDefend $target runs.',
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
        _commentary = 'Chase $target in $maxBalls balls.';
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
        showTimingAssist: widget.store.snapshot.settings.timingAssist,
        bowlingMode: false,
      );
      _showInningsBreakDialog(
        'Your Turn to Bat',
        '${c.opponentTeam.name} posted ${_innings1.scoreString}.\nTarget: $target runs.',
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
          style: CMTheme.displayStyle(size: 24, color: CMTheme.chalk),
        ),
        content: Text(body, style: CMTheme.bodyStyle(color: CMTheme.sage)),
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
    widget.store.audio.stopAmbience(owner: _audioOwner);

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
      GameMode.endlessBatting => '${playerInn.totalRuns} Runs',
      GameMode.passAndPlay =>
        isTie
            ? 'Match Tied'
            : (playerWon
                  ? '${c.playerOneName ?? "Player 1"} Wins'
                  : '${c.playerTwoName ?? "Player 2"} Wins'),
      _ => isTie ? 'Match Tied' : (playerWon ? 'Victory' : 'Match Over'),
    };

    final subtitle = switch (c.mode) {
      GameMode.endlessBatting =>
        'Faced ${playerInn.legalBalls} balls • ${playerInn.sixes} sixes',
      _ =>
        isTie
            ? 'Level on ${playerInn.totalRuns} runs'
            : (playerWon
                  ? (c.playerBatsFirst
                        ? 'Won by ${playerInn.totalRuns - oppInn.totalRuns} runs'
                        : 'Won with ${playerInn.ballsRemaining} balls left')
                  : (c.playerBatsFirst
                        ? 'Lost with ${oppInn.ballsRemaining} balls left'
                        : 'Short by ${max(1, oppInn.totalRuns - playerInn.totalRuns)} runs')),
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
      dailyDateKey: c.dailyDateKey,
      tournamentFixtureIndex: c.tournamentFixtureIndex,
      playerBattedFirst: c.playerBatsFirst,
    );

    final snapshot = widget.store.snapshot;
    final rankBefore = snapshot.career.rank;
    final personalBest = switch (c.mode) {
      GameMode.endlessBatting =>
        playerInn.totalRuns > snapshot.stats.endlessBestScore,
      GameMode.superOver => playerInn.totalRuns > snapshot.stats.superOverBest,
      _ => playerInn.highestIndividualScore > snapshot.stats.highestInnings,
    };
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
          personalBest: personalBest,
          newCareerRank: snapshot.career.rank != rankBefore
              ? snapshot.career.rank
              : null,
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
        widget.store.audio.stopAmbience(owner: _audioOwner);
      } else {
        _game.resumeEngine();
        widget.store.audio.startAmbience(owner: _audioOwner);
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
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  if (_game.phase == BallPhase.postHit) {
                    _game.skipCelebration();
                  }
                },
                onHorizontalDragEnd: _isBowlingNow ? null : _onSwipeDirection,
                onTapDown: _isBowlingNow && _waitingNextBall
                    ? (details) {
                        final box = context.findRenderObject() as RenderBox?;
                        if (box == null) return;
                        final s = box.size;
                        final local = details.localPosition;
                        if (local.dy > s.height * 0.36 &&
                            local.dy < s.height * 0.80) {
                          setState(() => _game.aimAt(local));
                        }
                      }
                    : null,
                child: GameWidget(game: _game),
              ),
            ),

            // Sleek Compact Broadcast Score Strip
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
                      _BroadcastScoreStrip(innings: inn, onPause: _togglePause),
                      const SizedBox(height: 5),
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
                                color: CMTheme.bg.withValues(alpha: 0.82),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: CMTheme.border),
                              ),
                              child: DropdownButton<DeliveryType?>(
                                value: _practiceDelivery,
                                dropdownColor: CMTheme.surface,
                                style: const TextStyle(
                                  fontFamily: CMTheme.bodyFont,
                                  fontSize: 11,
                                  color: CMTheme.chalk,
                                ),
                                underline: const SizedBox.shrink(),
                                isDense: true,
                                hint: const Text(
                                  'Mix',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: CMTheme.lime,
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
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Contextual Editorial Callout
            if (_bannerText != null || _timingBadge != null)
              Positioned(
                top: MediaQuery.of(context).size.height * 0.22,
                left: 16,
                right: 16,
                child: IgnorePointer(
                  child: Column(
                    children: [
                      if (_timingBadge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: CMTheme.bg.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: _timingColor, width: 1.5),
                          ),
                          child: Text(
                            _timingBadge!,
                            style: CMTheme.displayStyle(
                              size: 14,
                              color: _timingColor,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                      if (_bannerText != null) ...[
                        const SizedBox(height: 6),
                        Text(
                          _bannerText!,
                          textAlign: TextAlign.center,
                          style:
                              CMTheme.displayStyle(
                                size: 46,
                                color: _bannerColor,
                                letterSpacing: 1.4,
                              ).copyWith(
                                shadows: const [
                                  Shadow(blurRadius: 14, color: Colors.black),
                                ],
                              ),
                        ),
                        if (_bannerSub != null)
                          Container(
                            margin: const EdgeInsets.only(top: 3),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 2,
                            ),
                            color: _bannerColor,
                            child: Text(
                              _bannerSub!,
                              style: CMTheme.labelStyle(
                                size: 9.5,
                                color: CMTheme.onLime,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),

            // Bottom Compact Arcade Control Dock
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        CMTheme.bg.withValues(alpha: 0.0),
                        CMTheme.bg.withValues(alpha: 0.72),
                        CMTheme.bg.withValues(alpha: 0.94),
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
                        style: CMTheme.bodyStyle(
                          size: 11.5,
                          color: CMTheme.chalk,
                          weight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 6),
                      if (_waitingReady)
                        SportPlayButton(
                          label: 'READY TO BAT',
                          icon: Icons.play_arrow_rounded,
                          height: 48,
                          onPressed: _confirmReadyAndStart,
                        )
                      else if (!_isBowlingNow) ...[
                        // Compact aim switcher pill
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            InkWell(
                              onTap: () => _cycleDir(1),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.chevron_left_rounded,
                                  color: CMTheme.chalk,
                                  size: 22,
                                ),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: CMTheme.bg.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: CMTheme.border),
                              ),
                              child: Text(
                                'AIM: ${_selectedDir.label.toUpperCase()}',
                                style: CMTheme.labelStyle(
                                  size: 10,
                                  color: CMTheme.lime,
                                  letterSpacing: 1.0,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () => _cycleDir(-1),
                              child: const Padding(
                                padding: EdgeInsets.all(4),
                                child: Icon(
                                  Icons.chevron_right_rounded,
                                  color: CMTheme.chalk,
                                  size: 22,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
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
                                  onSelected: !_waitingNextBall
                                      ? null
                                      : (_) => setState(() {
                                          _selectedDelivery = dt;
                                          _game.setBowlingTarget(
                                            _game.bowlingTargetX,
                                            switch (dt) {
                                              DeliveryType.yorker => 0.94,
                                              DeliveryType.bouncer => 0.39,
                                              DeliveryType.goodLength => 0.68,
                                              _ => _game.bowlingTargetY,
                                            },
                                          );
                                        }),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 8),
                        SportPlayButton(
                          label: _waitingNextBall
                              ? 'START RUN-UP'
                              : _waitingRelease
                              ? 'RELEASE'
                              : 'DELIVERING...',
                          icon: Icons.sports_baseball_rounded,
                          height: 48,
                          onPressed: _playerBowlBall,
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),

            // Flat Matte Premium Pause Overlay (no blue dialog / orange border!)
            if (_paused)
              Positioned.fill(
                child: Container(
                  color: CMTheme.bg.withValues(alpha: 0.80),
                  child: Center(
                    child: Container(
                      width: 286,
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: CMTheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: CMTheme.border, width: 1),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('PAUSED', style: CMTheme.displayStyle(size: 30)),
                          const SizedBox(height: 4),
                          Text(
                            '${inn.battingTeam.code} ${inn.scoreString} • ${inn.oversFormatted} ov',
                            style: CMTheme.bodyStyle(
                              size: 13,
                              color: CMTheme.sage,
                            ),
                          ),
                          const SizedBox(height: 18),
                          SportPlayButton(
                            label: 'RESUME',
                            icon: Icons.play_arrow_rounded,
                            height: 48,
                            onPressed: _togglePause,
                          ),
                          const SizedBox(height: 8),
                          SizedBox(
                            width: double.infinity,
                            child: OutlinedButton(
                              onPressed: () {
                                Navigator.pushReplacement(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => GameplayScreen(
                                      store: widget.store,
                                      config: widget.config.newAttempt(),
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Restart match'),
                            ),
                          ),
                          const SizedBox(height: 4),
                          TextButton(
                            onPressed: () =>
                                Navigator.of(context)
                                    .popUntil((r) => r.isFirst),
                            child: Text(
                              'Quit to lobby',
                              style: CMTheme.bodyStyle(
                                size: 13,
                                color: CMTheme.wicket,
                                weight: FontWeight.w600,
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
        child: _ShotPad(
          label: 'DEFEND',
          bg: CMTheme.surfaceElevated,
          fg: CMTheme.chalk,
          borderColor: CMTheme.border,
          onTap: () => _game.triggerShot(ShotType.defensive, _selectedDir),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        flex: 2,
        child: _ShotPad(
          label: 'DRIVE',
          bg: CMTheme.lime,
          fg: CMTheme.onLime,
          borderColor: CMTheme.lime,
          onTap: () => _game.triggerShot(ShotType.grounded, _selectedDir),
        ),
      ),
      const SizedBox(width: 8),
      Expanded(
        child: _ShotPad(
          label: 'LOFT',
          bg: CMTheme.surfaceElevated,
          fg: CMTheme.gold,
          borderColor: CMTheme.gold.withValues(alpha: 0.55),
          onTap: () => _game.triggerShot(ShotType.lofted, _selectedDir),
        ),
      ),
    ];
    return leftHanded ? btns.reversed.toList() : btns;
  }
}

class _BroadcastScoreStrip extends StatelessWidget {
  final InningsState innings;
  final VoidCallback onPause;

  const _BroadcastScoreStrip({required this.innings, required this.onPause});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: CMTheme.bg.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: CMTheme.border, width: 1),
      ),
      padding: const EdgeInsets.fromLTRB(8, 5, 4, 5),
      child: Row(
        children: [
          TeamCrest(team: innings.battingTeam, size: 32),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      innings.scoreString,
                      style: CMTheme.displayStyle(size: 22),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '${innings.oversFormatted} ov',
                      style: CMTheme.bodyStyle(size: 11, color: CMTheme.sage),
                    ),
                    if (innings.nextBallIsFreeHit) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        color: CMTheme.lime,
                        child: Text(
                          'FREE HIT',
                          style: CMTheme.labelStyle(
                            size: 8.5,
                            color: CMTheme.onLime,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                Text(
                  innings.targetRuns != null
                      ? 'Need ${innings.runsNeeded} off ${innings.ballsRemaining} • RRR ${innings.requiredRunRate.toStringAsFixed(1)}'
                      : '${innings.currentStriker.shortName} ${innings.strikerStats.runs}(${innings.strikerStats.balls}) • CRR ${innings.runRate.toStringAsFixed(1)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: CMTheme.bodyStyle(
                    size: 10.5,
                    color: innings.targetRuns != null
                        ? CMTheme.gold
                        : CMTheme.lime,
                    weight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onPause,
            visualDensity: VisualDensity.compact,
            icon: const Icon(
              Icons.pause_rounded,
              color: CMTheme.chalk,
              size: 22,
            ),
            tooltip: 'Pause',
          ),
        ],
      ),
    );
  }
}

class _ShotPad extends StatelessWidget {
  final String label;
  final Color bg;
  final Color fg;
  final Color borderColor;
  final VoidCallback onTap;

  const _ShotPad({
    required this.label,
    required this.bg,
    required this.fg,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: borderColor, width: 1),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Text(
              label,
              style: CMTheme.displayStyle(
                size: 17,
                color: fg,
                letterSpacing: 1.0,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
