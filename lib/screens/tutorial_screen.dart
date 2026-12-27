import 'dart:math';

import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/gameplay/bowling_engine.dart';
import '../game/cricket_game.dart';
import '../services/game_store.dart';
import '../widgets/sport_art.dart';
import 'app_shell.dart';

/// Playable on-pitch interactive batting tutorial!
/// Players face 3 real animated deliveries on the Day Stadium pitch to learn timing & shots.
class TutorialScreen extends StatefulWidget {
  final GameStore store;
  final bool isFirstLaunch;

  const TutorialScreen({
    super.key,
    required this.store,
    this.isFirstLaunch = false,
  });

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  late final CricketGame _game;
  final Random _rng = Random(42);
  int _shotsCompleted = 0;
  static const int _goalShots = 3;
  String _prompt = 'Watch the shrinking ring — tap DRIVE when it turns gold!';
  String? _feedback;
  Color _feedbackColor = CMTheme.gold;

  @override
  void initState() {
    super.initState();
    _game = CricketGame(
      stadium: StadiumTheme.dayStadium,
      pitch: PitchType.batting,
      batterJerseyColor: Color(widget.store.favoriteTeam.primaryColorHex),
      batterAccentColor: Color(widget.store.favoriteTeam.accentColorHex),
      bowlerJerseyColor: Color(TeamsData.all[1].primaryColorHex),
      bowlerAccentColor: Color(TeamsData.all[1].accentColorHex),
      equippedBatId: widget.store.snapshot.equippedBatId,
      reducedMotion: widget.store.snapshot.settings.reducedMotion,
      onSwingFeedback: (rating) {
        final (text, col) = switch (rating) {
          TimingRating.perfect => ('PERFECT!', CMTheme.gold),
          TimingRating.good => ('NICE SHOT!', CMTheme.green),
          TimingRating.early => ('TOO EARLY', CMTheme.orange),
          TimingRating.late => ('TOO LATE', CMTheme.orange),
          TimingRating.missed => ('TRY AGAIN!', CMTheme.cyan),
        };
        setState(() {
          _feedback = text;
          _feedbackColor = col;
        });
      },
      onDeliveryResolved: (outcome) {
        widget.store.audio.batHit(
          perfect: outcome.timing == TimingRating.perfect,
        );
        if (outcome.timing != TimingRating.missed) {
          setState(
            () => _shotsCompleted = min(_goalShots, _shotsCompleted + 1),
          );
        }
      },
      onReadyForNextBall: () {
        if (!mounted) return;
        if (_shotsCompleted >= _goalShots) {
          setState(() {
            _prompt = 'Awesome timing! You are ready for the stadium.';
          });
        } else {
          setState(() {
            _feedback = null;
            _prompt = _shotsCompleted == 1
                ? 'Now try a LOFT shot for a big six!'
                : 'Try swiping left or right, then swing!';
          });
          _bowlPracticeBall();
        }
      },
      onBallBounce: widget.store.audio.bounce,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) => _bowlPracticeBall());
  }

  void _bowlPracticeBall() {
    final plan = BowlingEngine.createDelivery(
      type: _shotsCompleted == 1
          ? DeliveryType.normalPace
          : DeliveryType.goodLength,
      targetX: 0.0,
      targetY: 0.72,
      bowler: TeamsData.all[1].players[5],
      difficulty: Difficulty.rookie,
      pitch: PitchType.batting,
      careerBowlingBonus: 0,
      rng: _rng,
      allowExtras: false,
    );
    _game.startBattingDelivery(
      plan: plan,
      batter: widget.store.favoriteTeam.players.first,
      bowler: TeamsData.all[1].players[5],
      difficulty: Difficulty.rookie,
      isFreeHit: true,
      careerBattingBonus: 0,
      careerPowerBonus: 0,
      rng: _rng,
    );
  }

  Future<void> _finish() async {
    await widget.store.completeTutorial();
    if (!mounted) return;
    if (widget.isFirstLaunch) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => AppShell(store: widget.store)),
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _shotsCompleted >= _goalShots;
    return Scaffold(
      backgroundColor: CMTheme.bg,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              onHorizontalDragEnd: (d) {
                final vx = d.velocity.pixelsPerSecond.dx;
                if (vx.abs() > 110) {
                  _game.setPreviewDirection(
                    vx > 0 ? ShotDirection.cover : ShotDirection.onDrive,
                  );
                }
              },
              child: GameWidget(game: _game),
            ),
          ),
          // Top coaching bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CMTheme.bg.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: CMTheme.gold.withValues(alpha: 0.55),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'PRACTICE DRILL  •  $_shotsCompleted / $_goalShots',
                              style: const TextStyle(
                                fontSize: 11,
                                color: CMTheme.gold,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 1.0,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _prompt,
                              style: const TextStyle(
                                fontSize: 13,
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _finish,
                        child: const Text(
                          'SKIP',
                          style: TextStyle(
                            color: CMTheme.textMuted,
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
          if (_feedback != null)
            Positioned(
              top: MediaQuery.of(context).size.height * 0.28,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(
                  child: Text(
                    _feedback!,
                    style: TextStyle(
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                      fontStyle: FontStyle.italic,
                      color: _feedbackColor,
                      shadows: const [
                        Shadow(blurRadius: 12, color: Colors.black),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Positioned(
            left: 16,
            right: 16,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: done
                    ? SportPlayButton(
                        label: 'ENTER STADIUM',
                        icon: Icons.sports_cricket_rounded,
                        onPressed: _finish,
                      )
                    : Row(
                        children: [
                          Expanded(
                            child: SportPlayButton(
                              label: 'DRIVE',
                              icon: Icons.sports_cricket_rounded,
                              colorStart: const Color(0xFF28E391),
                              colorEnd: const Color(0xFF12A364),
                              onPressed: () => _game.triggerShot(
                                ShotType.grounded,
                                ShotDirection.straight,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SportPlayButton(
                              label: 'LOFT SIX',
                              icon: Icons.rocket_launch_rounded,
                              onPressed: () => _game.triggerShot(
                                ShotType.lofted,
                                ShotDirection.straight,
                              ),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
