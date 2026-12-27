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

class ModeSelectScreen extends StatelessWidget {
  final GameStore store;

  const ModeSelectScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final icons = <GameMode, IconData>{
      GameMode.quickMatch: Icons.flash_on,
      GameMode.superOver: Icons.timer,
      GameMode.endlessBatting: Icons.all_inclusive,
      GameMode.chaseMaster: Icons.gps_fixed,
      GameMode.career: Icons.trending_up,
      GameMode.tournament: Icons.emoji_events,
      GameMode.dailyChallenge: Icons.calendar_today,
      GameMode.passAndPlay: Icons.group,
      GameMode.practice: Icons.school,
    };
    final colors = <GameMode, Color>{
      GameMode.quickMatch: CMTheme.orange,
      GameMode.superOver: CMTheme.red,
      GameMode.endlessBatting: CMTheme.green,
      GameMode.chaseMaster: CMTheme.gold,
      GameMode.career: CMTheme.cyan,
      GameMode.tournament: CMTheme.gold,
      GameMode.dailyChallenge: CMTheme.green,
      GameMode.passAndPlay: CMTheme.orange,
      GameMode.practice: CMTheme.cyan,
    };

    return Scaffold(
      appBar: AppBar(title: const Text('Game Modes')),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: GameMode.values.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final mode = GameMode.values[index];
            final color = colors[mode] ?? CMTheme.orange;
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () {
                store.audio.tap();
                final Widget screen = switch (mode) {
                  GameMode.chaseMaster => ChaseMasterScreen(store: store),
                  GameMode.career => CareerScreen(store: store),
                  GameMode.tournament => TournamentScreen(store: store),
                  GameMode.dailyChallenge => DailyChallengeScreen(store: store),
                  GameMode.passAndPlay => PassAndPlayScreen(store: store),
                  _ => MatchConfigScreen(store: store, mode: mode),
                };
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => screen),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: CMTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: CMTheme.border),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(icons[mode], color: color, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mode.label,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: CMTheme.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            mode.subtitle,
                            style: const TextStyle(
                              fontSize: 12,
                              color: CMTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(Icons.chevron_right, color: CMTheme.textMuted),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
