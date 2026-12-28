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

/// Asymmetric V3 Stadium Edition Game Mode Hub preserving all 9 modes.
class ModeSelectScreen extends StatelessWidget {
  final GameStore store;
  final bool embedded;

  const ModeSelectScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  void _open(BuildContext context, GameMode mode) {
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
      appBar: AppBar(
        automaticallyImplyLeading: !embedded,
        title: Text('PLAY', style: CMTheme.displayStyle(size: 26)),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => TutorialScreen(store: store)),
            ),
            icon: const Icon(
              Icons.school_outlined,
              color: CMTheme.lime,
              size: 17,
            ),
            label: Text(
              'Practice Drill',
              style: CMTheme.bodyStyle(
                size: 12,
                color: CMTheme.lime,
                weight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            // Featured Hero Mode: Quick Match
            _FeaturedBanner(
              title: GameMode.quickMatch.label,
              caption: 'Custom overs, teams, conditions & full match option',
              imagePath: 'assets/images/mode_quick.jpg',
              tag: 'FEATURED',
              height: 152,
              onTap: () => _open(context, GameMode.quickMatch),
            ),
            const SizedBox(height: 12),

            // Twin Showcase Row: Super Over & Chase Master
            Row(
              children: [
                Expanded(
                  child: _FeaturedBanner(
                    title: GameMode.superOver.label,
                    caption: '6 balls, 2 wickets',
                    imagePath: 'assets/images/mode_super_over.jpg',
                    tag: 'FAST',
                    height: 132,
                    onTap: () => _open(context, GameMode.superOver),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FeaturedBanner(
                    title: GameMode.chaseMaster.label,
                    caption: '32 target scenarios',
                    imagePath: 'assets/images/mode_chase.jpg',
                    tag: '32 STAGES',
                    height: 132,
                    onTap: () => _open(context, GameMode.chaseMaster),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Trophy Cup Wide Feature
            _FeaturedBanner(
              title: GameMode.tournament.label,
              caption: '8-team championship with league table & knockouts',
              imagePath: 'assets/images/trophy_cup.jpg',
              tag: 'CHAMPIONSHIP',
              height: 112,
              onTap: () => _open(context, GameMode.tournament),
            ),
            const SizedBox(height: 20),

            Text(
              'MORE MODES',
              style: CMTheme.labelStyle(size: 10.5, letterSpacing: 1.5),
            ),
            const SizedBox(height: 8),
            const Divider(),
            _CompactModeRow(
              title: GameMode.endlessBatting.label,
              desc: 'Play until dismissed and beat your high score',
              icon: Icons.all_inclusive_rounded,
              onTap: () => _open(context, GameMode.endlessBatting),
            ),
            const Divider(),
            _CompactModeRow(
              title: GameMode.dailyChallenge.label,
              desc: 'A fresh match challenge every day',
              icon: Icons.calendar_today_outlined,
              onTap: () => _open(context, GameMode.dailyChallenge),
            ),
            const Divider(),
            _CompactModeRow(
              title: GameMode.career.label,
              desc: 'Climb from Rookie to Cricket Legend',
              icon: Icons.trending_up_rounded,
              onTap: () => _open(context, GameMode.career),
            ),
            const Divider(),
            _CompactModeRow(
              title: GameMode.passAndPlay.label,
              desc: 'Head-to-head with a friend on one phone',
              icon: Icons.group_outlined,
              onTap: () => _open(context, GameMode.passAndPlay),
            ),
            const Divider(),
            _CompactModeRow(
              title: GameMode.practice.label,
              desc: 'Pick any delivery type and dial in your timing',
              icon: Icons.sports_cricket_outlined,
              accent: CMTheme.lime,
              onTap: () => _open(context, GameMode.practice),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeaturedBanner extends StatelessWidget {
  final String title;
  final String caption;
  final String imagePath;
  final String tag;
  final double height;
  final VoidCallback onTap;

  const _FeaturedBanner({
    required this.title,
    required this.caption,
    required this.imagePath,
    required this.tag,
    required this.height,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          height: height,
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
                      CMTheme.bg.withValues(alpha: 0.16),
                      CMTheme.bg.withValues(alpha: 0.90),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 14,
                right: 12,
                bottom: 12,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tag,
                      style: CMTheme.labelStyle(
                        size: 9.5,
                        color: CMTheme.lime,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CMTheme.displayStyle(size: height > 140 ? 28 : 22),
                    ),
                    Text(
                      caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CMTheme.bodyStyle(size: 11.5, color: CMTheme.sage),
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

class _CompactModeRow extends StatelessWidget {
  final String title;
  final String desc;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _CompactModeRow({
    required this.title,
    required this.desc,
    required this.icon,
    this.accent = CMTheme.chalk,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 13),
        child: Row(
          children: [
            Icon(icon, color: accent, size: 22),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CMTheme.displayStyle(size: 20),
                  ),
                  Text(
                    desc,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: CMTheme.bodyStyle(size: 12, color: CMTheme.sage),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              color: CMTheme.sage,
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
