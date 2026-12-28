import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../core/modes/career_manager.dart';
import '../core/modes/daily_challenge.dart';
import '../services/game_store.dart';
import '../widgets/sport_art.dart';
import 'chase_master_screen.dart';
import 'daily_challenge_screen.dart';
import 'match_config_screen.dart';
import 'settings_screen.dart';
import 'tournament_screen.dart';

/// Cinematic V2 Game Lobby featuring full-bleed hero artwork, animated pulse PLAY CTA,
/// custom CricketMania wordmark, compact career rank strip, featured Daily banner,
/// and illustrated mode tiles.
class MainMenuScreen extends StatefulWidget {
  final GameStore store;
  final void Function(int tabIndex)? onSwitchTab;

  const MainMenuScreen({super.key, required this.store, this.onSwitchTab});

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  void _open(Widget screen) {
    widget.store.audio.tap();
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final profile = store.activeProfile;
        final career = store.snapshot.career;
        final daily = DailyChallengeGenerator.forDate(DateTime.now());
        final progress = CareerManager.progressToNextRank(career);

        return Scaffold(
          backgroundColor: CMTheme.bg,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Full-bleed stylized cricket stadium hero backdrop
              Image.asset(
                'assets/images/home_hero.jpg',
                fit: BoxFit.cover,
                alignment: Alignment.topRight,
                errorBuilder: (_, _, _) => Container(color: CMTheme.bg),
              ),
              // Subtle dark scrim for guaranteed typography contrast
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.36, 0.62, 1.0],
                    colors: [
                      Color(0x99070D19),
                      Color(0x28070D19),
                      Color(0xC2070D19),
                      Color(0xFA070D19),
                    ],
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  children: [
                    // Compact top bar: player rank chip + settings button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 10, 14, 0),
                      child: Row(
                        children: [
                          GestureDetector(
                            onTap: () => widget.onSwitchTab?.call(4),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(6, 5, 12, 5),
                              decoration: BoxDecoration(
                                color: const Color(0xCC0A1426),
                                borderRadius: BorderRadius.circular(30),
                                border: Border.all(
                                  color: CMTheme.gold.withValues(alpha: 0.45),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TeamCrest(team: store.favoriteTeam, size: 28),
                                  const SizedBox(width: 8),
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w900,
                                          color: Colors.white,
                                        ),
                                      ),
                                      Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            career.rank.label.toUpperCase(),
                                            style: const TextStyle(
                                              fontSize: 9,
                                              fontWeight: FontWeight.w800,
                                              color: CMTheme.gold,
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          SizedBox(
                                            width: 44,
                                            child: ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: LinearProgressIndicator(
                                                value: progress,
                                                minHeight: 4,
                                                color: CMTheme.gold,
                                                backgroundColor:
                                                    CMTheme.surfaceLight,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Spacer(),
                          _CircleAction(
                            icon: Icons.settings_rounded,
                            onTap: () => _open(SettingsScreen(store: store)),
                          ),
                        ],
                      ),
                    ),

                    // Wordmark floating over open upper-left stadium sky
                    const Padding(
                      padding: EdgeInsets.fromLTRB(20, 22, 20, 0),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: CricketManiaWordmark(scale: 0.92),
                      ),
                    ),

                    const Spacer(),

                    // Bottom Action Dock over dark turf scrim
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Column(
                        children: [
                          // Featured Daily Challenge Strip
                          InkWell(
                            borderRadius: BorderRadius.circular(16),
                            onTap: () =>
                                _open(DailyChallengeScreen(store: store)),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(16),
                              child: SizedBox(
                                height: 74,
                                child: Stack(
                                  fit: StackFit.expand,
                                  children: [
                                    Image.asset(
                                      'assets/images/banner_daily.jpg',
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) =>
                                          Container(color: CMTheme.surface),
                                    ),
                                    Container(
                                      decoration: const BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: [
                                            Color(0xE6070D19),
                                            Color(0x55070D19),
                                          ],
                                        ),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 14,
                                        vertical: 10,
                                      ),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                const Text(
                                                  'DAILY CHALLENGE',
                                                  style: TextStyle(
                                                    fontSize: 10,
                                                    color: CMTheme.gold,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 1.4,
                                                  ),
                                                ),
                                                const SizedBox(height: 2),
                                                Text(
                                                  'Chase ${daily.presetTarget} in ${daily.presetBalls} balls',
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: CMTheme.displayStyle(
                                                    size: 18,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: CMTheme.gold,
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: const Text(
                                              'PLAY',
                                              style: TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w900,
                                                color: Color(0xFF1A1200),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Quick Illustrated Mode Row (Super Over, Chase Master, Tournament)
                          Row(
                            children: [
                              Expanded(
                                child: _LobbyArtTile(
                                  title: 'SUPER OVER',
                                  imagePath:
                                      'assets/images/mode_super_over.jpg',
                                  accent: CMTheme.orange,
                                  onTap: () => _open(
                                    MatchConfigScreen(
                                      store: store,
                                      mode: GameMode.superOver,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _LobbyArtTile(
                                  title: 'CHASE',
                                  subtitle:
                                      '${store.snapshot.totalChaseStars}★',
                                  imagePath: 'assets/images/mode_chase.jpg',
                                  accent: CMTheme.gold,
                                  onTap: () =>
                                      _open(ChaseMasterScreen(store: store)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: _LobbyArtTile(
                                  title: 'CUP',
                                  imagePath: 'assets/images/trophy_cup.jpg',
                                  accent: CMTheme.cyan,
                                  onTap: () =>
                                      _open(TournamentScreen(store: store)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Animated Breathing Primary PLAY CTA
                          AnimatedBuilder(
                            animation: _pulseCtrl,
                            builder: (_, child) {
                              final scale = 1.0 + _pulseCtrl.value * 0.018;
                              return Transform.scale(
                                scale: scale,
                                child: child,
                              );
                            },
                            child: SportPlayButton(
                              label: 'PLAY MATCH',
                              icon: Icons.play_arrow_rounded,
                              height: 58,
                              onPressed: () => _open(
                                MatchConfigScreen(
                                  store: store,
                                  mode: GameMode.quickMatch,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CircleAction extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleAction({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xCC0A1426),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
      ),
    );
  }
}

class _LobbyArtTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final String imagePath;
  final Color accent;
  final VoidCallback onTap;

  const _LobbyArtTile({
    required this.title,
    this.subtitle,
    required this.imagePath,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 82,
          decoration: BoxDecoration(
            border: Border.all(
              color: accent.withValues(alpha: 0.55),
              width: 1.3,
            ),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(color: CMTheme.surface),
              ),
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x22070D19), Color(0xE0070D19)],
                  ),
                ),
              ),
              if (subtitle != null)
                Positioned(
                  top: 5,
                  right: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: CMTheme.gold,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      subtitle!,
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1A1200),
                      ),
                    ),
                  ),
                ),
              Positioned(
                left: 8,
                right: 6,
                bottom: 7,
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                    color: Colors.white,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
