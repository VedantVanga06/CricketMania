import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../core/modes/daily_challenge.dart';
import '../services/game_store.dart';
import '../widgets/sport_art.dart';
import 'achievements_screen.dart';
import 'chase_master_screen.dart';
import 'daily_challenge_screen.dart';
import 'gameplay_screen.dart';
import 'match_config_screen.dart';
import 'profiles_screen.dart';
import 'settings_screen.dart';
import 'stats_records_screen.dart';
import 'tournament_screen.dart';
import 'tutorial_screen.dart';

/// V3 Stadium Edition Editorial Game Lobby.
/// Full-bleed hero artwork, clean upright display typography, one solid lime QUICK PLAY button,
/// editorial Daily Challenge feature, asymmetric Super Over / Chase / Cup entries,
/// and compact Player Identity menu (Profile, Records, Medals, Drill, Settings).
class MainMenuScreen extends StatelessWidget {
  final GameStore store;
  final void Function(int tabIndex)? onSwitchTab;

  const MainMenuScreen({super.key, required this.store, this.onSwitchTab});

  void _open(BuildContext context, Widget screen) {
    store.audio.tap();
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _quickPlay(BuildContext context) {
    store.audio.tap();
    final player = store.favoriteTeam;
    final opp = TeamsData.all.firstWhere(
      (t) => t.id != player.id,
      orElse: () => TeamsData.all.last,
    );
    final cfg = MatchConfig(
      matchId:
          'q_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}',
      mode: GameMode.quickMatch,
      playerTeam: player,
      opponentTeam: opp,
      maxOvers: 2,
      difficulty: store.snapshot.settings.defaultDifficulty,
      pitch: PitchType.balanced,
      stadium: store.snapshot.settings.preferredStadium,
      seed: DateTime.now().millisecondsSinceEpoch,
    );
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => GameplayScreen(store: store, config: cfg),
      ),
    );
  }

  void _showIdentitySheet(BuildContext context) {
    store.audio.tap();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: CMTheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  TeamCrest(team: store.favoriteTeam, size: 44),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.activeProfile.name,
                          style: CMTheme.displayStyle(size: 22),
                        ),
                        Text(
                          '${store.snapshot.career.rank.label} • ${store.snapshot.career.xp} XP',
                          style: CMTheme.bodyStyle(
                            size: 12,
                            color: CMTheme.gold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(),
              _SheetRow(
                icon: Icons.person_outline_rounded,
                label: 'Player Profiles',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, ProfilesScreen(store: store));
                },
              ),
              _SheetRow(
                icon: Icons.leaderboard_outlined,
                label: 'Records & Stats',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, StatsRecordsScreen(store: store));
                },
              ),
              _SheetRow(
                icon: Icons.military_tech_outlined,
                label: 'Medals & Milestones',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, AchievementsScreen(store: store));
                },
              ),
              _SheetRow(
                icon: Icons.school_outlined,
                label: 'Batting Drill',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, TutorialScreen(store: store));
                },
              ),
              _SheetRow(
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: () {
                  Navigator.pop(ctx);
                  _open(context, SettingsScreen(store: store));
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final daily = DailyChallengeGenerator.forDate(DateTime.now());
        final profile = store.activeProfile;
        final career = store.snapshot.career;

        return Scaffold(
          backgroundColor: CMTheme.bg,
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Full-bleed editorial dusk cricket hero illustration
              Positioned.fill(
                child: Image.asset(
                  'assets/images/home_hero.jpg',
                  fit: BoxFit.cover,
                  alignment: Alignment.topRight,
                  errorBuilder: (_, _, _) => Container(color: CMTheme.bg),
                ),
              ),
              // Subtle matte charcoal fade for editorial legibility (NO neon tint!)
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: const [0.0, 0.25, 0.56, 0.80, 1.0],
                      colors: [
                        CMTheme.bg.withValues(alpha: 0.72),
                        CMTheme.bg.withValues(alpha: 0.14),
                        CMTheme.bg.withValues(alpha: 0.36),
                        CMTheme.bg.withValues(alpha: 0.90),
                        CMTheme.bg,
                      ],
                    ),
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Minimal top header: wordmark + compact player identity button
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
                      child: Row(
                        children: [
                          const Expanded(
                            child: CricketManiaWordmark(
                              scale: 0.76,
                              showEdition: true,
                            ),
                          ),
                          InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () => _showIdentitySheet(context),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 4,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        profile.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: CMTheme.bodyStyle(
                                          size: 12,
                                          weight: FontWeight.w700,
                                        ),
                                      ),
                                      Text(
                                        career.rank.label,
                                        style: CMTheme.bodyStyle(
                                          size: 10,
                                          color: CMTheme.gold,
                                          weight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 8),
                                  TeamCrest(team: store.favoriteTeam, size: 34),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const Spacer(),

                    // Editorial bottom composition
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'PLAY\nYOUR WAY.',
                            style: CMTheme.displayStyle(
                              size: 46,
                              height: 0.90,
                              letterSpacing: 0.4,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(
                                flex: 3,
                                child: SportPlayButton(
                                  label: 'QUICK PLAY',
                                  icon: Icons.play_arrow_rounded,
                                  height: 52,
                                  onPressed: () => _quickPlay(context),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                flex: 2,
                                child: SizedBox(
                                  height: 52,
                                  child: OutlinedButton(
                                    onPressed: () => _open(
                                      context,
                                      MatchConfigScreen(
                                        store: store,
                                        mode: GameMode.quickMatch,
                                      ),
                                    ),
                                    child: const Text('Setup'),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 18),
                          const Divider(),
                          // Editorial Today's Challenge row (no heavy boxed card!)
                          InkWell(
                            onTap: () => _open(
                              context,
                              DailyChallengeScreen(store: store),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Row(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.asset(
                                      'assets/images/banner_daily.jpg',
                                      width: 68,
                                      height: 44,
                                      fit: BoxFit.cover,
                                      errorBuilder: (_, _, _) => Container(
                                        width: 68,
                                        height: 44,
                                        color: CMTheme.surface,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'TODAY\'S CHALLENGE',
                                          style: CMTheme.labelStyle(
                                            size: 9.5,
                                            color: CMTheme.gold,
                                            letterSpacing: 1.4,
                                          ),
                                        ),
                                        Text(
                                          'Chase ${daily.presetTarget} in ${daily.presetBalls} balls',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: CMTheme.displayStyle(size: 18),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const Icon(
                                    Icons.arrow_forward_rounded,
                                    color: CMTheme.lime,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const Divider(),
                          const SizedBox(height: 12),
                          // Asymmetric quick entries: Super Over (wide) + Chase + Cup
                          Row(
                            children: [
                              Expanded(
                                flex: 4,
                                child: _EditorialTile(
                                  label: 'Super Over',
                                  meta: '6 balls',
                                  imagePath:
                                      'assets/images/mode_super_over.jpg',
                                  onTap: () => _open(
                                    context,
                                    MatchConfigScreen(
                                      store: store,
                                      mode: GameMode.superOver,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: _EditorialTile(
                                  label: 'Chase',
                                  meta: '${store.snapshot.totalChaseStars}★',
                                  imagePath: 'assets/images/mode_chase.jpg',
                                  onTap: () => _open(
                                    context,
                                    ChaseMasterScreen(store: store),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                flex: 3,
                                child: _EditorialTile(
                                  label: 'Cup',
                                  meta: '8 teams',
                                  imagePath: 'assets/images/trophy_cup.jpg',
                                  onTap: () => _open(
                                    context,
                                    TournamentScreen(store: store),
                                  ),
                                ),
                              ),
                            ],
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

class _SheetRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SheetRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: CMTheme.chalk, size: 22),
      title: Text(
        label,
        style: CMTheme.bodyStyle(size: 14, weight: FontWeight.w600),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: CMTheme.sage,
        size: 20,
      ),
      onTap: onTap,
    );
  }
}

class _EditorialTile extends StatelessWidget {
  final String label;
  final String meta;
  final String imagePath;
  final VoidCallback onTap;

  const _EditorialTile({
    required this.label,
    required this.meta,
    required this.imagePath,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: SizedBox(
          height: 76,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(color: CMTheme.surface),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.10),
                      CMTheme.bg.withValues(alpha: 0.88),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 8,
                right: 6,
                bottom: 7,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CMTheme.displayStyle(size: 15),
                    ),
                    Text(
                      meta,
                      style: CMTheme.bodyStyle(size: 9.5, color: CMTheme.sage),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
