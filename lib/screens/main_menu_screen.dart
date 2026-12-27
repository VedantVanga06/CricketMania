import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import 'achievements_screen.dart';
import 'career_screen.dart';
import 'chase_master_screen.dart';
import 'cosmetics_screen.dart';
import 'daily_challenge_screen.dart';
import 'match_config_screen.dart';
import 'mode_select_screen.dart';
import 'profiles_screen.dart';
import 'settings_screen.dart';
import 'stats_records_screen.dart';
import 'tournament_screen.dart';

class MainMenuScreen extends StatelessWidget {
  final GameStore store;

  const MainMenuScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final profile = store.activeProfile;
        final stats = store.snapshot.stats;
        final career = store.snapshot.career;
        return Scaffold(
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 24),
              children: [
                // Top brand bar
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [CMTheme.orange, CMTheme.gold],
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(
                        Icons.sports_cricket,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CricketMania',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w900,
                              color: CMTheme.textPrimary,
                              letterSpacing: 0.4,
                            ),
                          ),
                          Text(
                            'Offline 2D Arcade Cricket',
                            style: TextStyle(
                              fontSize: 12,
                              color: CMTheme.textMuted,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () {
                        store.audio.tap();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ProfilesScreen(store: store),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.person_outline,
                        color: CMTheme.textPrimary,
                      ),
                      tooltip: 'Player Profiles',
                    ),
                    IconButton(
                      onPressed: () {
                        store.audio.tap();
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => SettingsScreen(store: store),
                          ),
                        );
                      },
                      icon: const Icon(
                        Icons.settings_outlined,
                        color: CMTheme.textPrimary,
                      ),
                      tooltip: 'Settings',
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Player hero card
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF182A52), Color(0xFF101B36)],
                    ),
                    border: Border.all(color: CMTheme.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          TeamBadge(team: store.favoriteTeam, size: 46),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.name,
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    color: CMTheme.textPrimary,
                                  ),
                                ),
                                Text(
                                  '${career.rank.label} • ${career.xp} XP',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: CMTheme.gold,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          FilledButton(
                            style: FilledButton.styleFrom(
                              backgroundColor: CMTheme.orange,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            onPressed: () {
                              store.audio.tap();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => MatchConfigScreen(
                                    store: store,
                                    mode: GameMode.quickMatch,
                                  ),
                                ),
                              );
                            },
                            child: const Text('PLAY NOW'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: StatPill(
                              label: 'MATCHES',
                              value: '${stats.totalMatches}',
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatPill(
                              label: 'RUNS',
                              value: '${stats.totalRuns}',
                              color: CMTheme.green,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatPill(
                              label: 'SIXES',
                              value: '${stats.totalSixes}',
                              color: CMTheme.gold,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: StatPill(
                              label: 'STREAK',
                              value: '${stats.currentWinStreak}',
                              color: CMTheme.orange,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Primary Mode CTA Grid
                const SectionHeader(title: 'QUICK START'),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _MenuHeroTile(
                        title: 'All Modes',
                        subtitle: '9 Ways to Play',
                        icon: Icons.sports_cricket,
                        accent: CMTheme.orange,
                        onTap: () =>
                            _open(context, ModeSelectScreen(store: store)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MenuHeroTile(
                        title: 'Daily',
                        subtitle: 'Seeded Target',
                        icon: Icons.calendar_today,
                        accent: CMTheme.green,
                        onTap: () =>
                            _open(context, DailyChallengeScreen(store: store)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: _MenuHeroTile(
                        title: 'Chase Master',
                        subtitle: '${store.snapshot.totalChaseStars}/96 Stars',
                        icon: Icons.gps_fixed,
                        accent: CMTheme.gold,
                        onTap: () =>
                            _open(context, ChaseMasterScreen(store: store)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MenuHeroTile(
                        title: 'Tournament',
                        subtitle: '8-Team Cup',
                        icon: Icons.emoji_events,
                        accent: CMTheme.cyan,
                        onTap: () =>
                            _open(context, TournamentScreen(store: store)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Hub links
                const SectionHeader(title: 'CLUBHOUSE'),
                const SizedBox(height: 10),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.25,
                  children: [
                    _HubTile(
                      label: 'Career',
                      icon: Icons.trending_up,
                      color: CMTheme.green,
                      onTap: () => _open(context, CareerScreen(store: store)),
                    ),
                    _HubTile(
                      label: 'Achievements',
                      icon: Icons.military_tech,
                      color: CMTheme.gold,
                      onTap: () =>
                          _open(context, AchievementsScreen(store: store)),
                    ),
                    _HubTile(
                      label: 'Cosmetics',
                      icon: Icons.palette_outlined,
                      color: CMTheme.orange,
                      onTap: () =>
                          _open(context, CosmeticsScreen(store: store)),
                    ),
                    _HubTile(
                      label: 'Records',
                      icon: Icons.bar_chart,
                      color: CMTheme.cyan,
                      onTap: () =>
                          _open(context, StatsRecordsScreen(store: store)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _open(BuildContext context, Widget screen) {
    store.audio.tap();
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }
}

class _MenuHeroTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _MenuHeroTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: CMTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: accent.withValues(alpha: 0.45)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: CMTheme.textPrimary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: CMTheme.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HubTile extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _HubTile({
    required this.label,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: CMTheme.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: CMTheme.border),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: CMTheme.textPrimary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
