import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../services/game_store.dart';
import 'career_screen.dart';
import 'chase_master_screen.dart';
import 'daily_challenge_screen.dart';
import 'match_config_screen.dart';
import 'pass_and_play_screen.dart';
import 'tournament_screen.dart';
import 'tutorial_screen.dart';

class _ModeCardSpec {
  final GameMode mode;
  final String tagline;
  final String imagePath;
  final Color accent;
  final String badge;

  const _ModeCardSpec({
    required this.mode,
    required this.tagline,
    required this.imagePath,
    required this.accent,
    required this.badge,
  });
}

/// Visually distinct illustrated Game Mode Hub for all 9 CricketMania modes.
class ModeSelectScreen extends StatelessWidget {
  final GameStore store;
  final bool embedded;

  const ModeSelectScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  static const _specs = <_ModeCardSpec>[
    _ModeCardSpec(
      mode: GameMode.quickMatch,
      tagline: 'Pick teams, overs & stadium',
      imagePath: 'assets/images/mode_quick.jpg',
      accent: CMTheme.orange,
      badge: '1–20 OV',
    ),
    _ModeCardSpec(
      mode: GameMode.superOver,
      tagline: '6 balls • 2 wickets • Pure drama',
      imagePath: 'assets/images/mode_super_over.jpg',
      accent: CMTheme.red,
      badge: 'FAST',
    ),
    _ModeCardSpec(
      mode: GameMode.chaseMaster,
      tagline: '32 thrilling target scenarios',
      imagePath: 'assets/images/mode_chase.jpg',
      accent: CMTheme.gold,
      badge: '32 LEVELS',
    ),
    _ModeCardSpec(
      mode: GameMode.tournament,
      tagline: '8-team league & knockout trophy',
      imagePath: 'assets/images/trophy_cup.jpg',
      accent: CMTheme.cyan,
      badge: 'CUP',
    ),
    _ModeCardSpec(
      mode: GameMode.endlessBatting,
      tagline: 'Swing till you drop • Chase high scores',
      imagePath: 'assets/images/mode_endless.jpg',
      accent: CMTheme.green,
      badge: 'ARCADE',
    ),
    _ModeCardSpec(
      mode: GameMode.dailyChallenge,
      tagline: 'One fresh target every single day',
      imagePath: 'assets/images/banner_daily.jpg',
      accent: CMTheme.gold,
      badge: 'TODAY',
    ),
    _ModeCardSpec(
      mode: GameMode.career,
      tagline: 'Rise from Rookie to Cricket Legend',
      imagePath: 'assets/images/stadium_night.jpg',
      accent: CMTheme.green,
      badge: 'RANKS',
    ),
    _ModeCardSpec(
      mode: GameMode.passAndPlay,
      tagline: 'Head-to-head with a friend on one phone',
      imagePath: 'assets/images/stadium_day.jpg',
      accent: CMTheme.orange,
      badge: '2 PLAYER',
    ),
    _ModeCardSpec(
      mode: GameMode.practice,
      tagline: 'Dial in your timing against any delivery',
      imagePath: 'assets/images/stadium_local.jpg',
      accent: CMTheme.cyan,
      badge: 'NETS',
    ),
  ];

  void _openMode(BuildContext context, GameMode mode) {
    store.audio.tap();
    final Widget screen = switch (mode) {
      GameMode.chaseMaster => ChaseMasterScreen(store: store),
      GameMode.career => CareerScreen(store: store),
      GameMode.tournament => TournamentScreen(store: store),
      GameMode.dailyChallenge => DailyChallengeScreen(store: store),
      GameMode.passAndPlay => PassAndPlayScreen(store: store),
      _ => MatchConfigScreen(store: store, mode: mode),
    };
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CMTheme.bg,
      appBar: embedded
          ? AppBar(
              title: Text('CHOOSE MODE', style: CMTheme.displayStyle(size: 22)),
              actions: [
                TextButton.icon(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TutorialScreen(store: store),
                    ),
                  ),
                  icon: const Icon(
                    Icons.school_rounded,
                    color: CMTheme.cyan,
                    size: 18,
                  ),
                  label: const Text(
                    'DRILL',
                    style: TextStyle(
                      color: CMTheme.cyan,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            )
          : AppBar(
              title: Text('CHOOSE MODE', style: CMTheme.displayStyle(size: 22)),
            ),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 24),
          itemCount: _specs.length,
          separatorBuilder: (_, _) => const SizedBox(height: 11),
          itemBuilder: (context, idx) {
            final spec = _specs[idx];
            return InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: () => _openMode(context, spec.mode),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: Container(
                  height: idx == 0 ? 116 : 92,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: spec.accent.withValues(alpha: 0.55),
                      width: 1.4,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        spec.imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            Container(color: CMTheme.surface),
                      ),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [
                              const Color(0xF0070D19),
                              const Color(0xB8070D19),
                              spec.accent.withValues(alpha: 0.12),
                            ],
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 7,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: spec.accent,
                                      borderRadius: BorderRadius.circular(5),
                                    ),
                                    child: Text(
                                      spec.badge,
                                      style: const TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w900,
                                        color: Color(0xFF0A101D),
                                        letterSpacing: 0.9,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 5),
                                  Text(
                                    spec.mode.label.toUpperCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: CMTheme.displayStyle(
                                      size: idx == 0 ? 22 : 18,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    spec.tagline,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Color(0xFFD5E2FA),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.35),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.35),
                                ),
                              ),
                              child: const Icon(
                                Icons.play_arrow_rounded,
                                color: Colors.white,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
