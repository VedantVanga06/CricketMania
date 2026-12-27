import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../core/modes/career_manager.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import 'gameplay_screen.dart';

class CareerScreen extends StatelessWidget {
  final GameStore store;

  const CareerScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final c = store.snapshot.career;
        final next = c.nextRank;
        final progress = CareerManager.progressToNextRank(c);
        final careerDiff = Difficulty.values[(c.rank.index ~/ 2).clamp(0, 3)];

        return Scaffold(
          appBar: AppBar(title: const Text('Career Mode')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.military_tech,
                              color: CMTheme.gold,
                              size: 36,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.rank.label,
                                    style: const TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                  Text(
                                    next == null
                                        ? 'Maximum rank achieved!'
                                        : '${c.xp} / ${next.xpThreshold} XP to ${next.label}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: CMTheme.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: progress,
                          minHeight: 10,
                          borderRadius: BorderRadius.circular(8),
                          color: CMTheme.gold,
                          backgroundColor: CMTheme.surfaceLight,
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: StatPill(
                                label: 'MATCHES',
                                value: '${c.careerMatches}',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: StatPill(
                                label: 'WINS',
                                value: '${c.careerWins}',
                                color: CMTheme.green,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: StatPill(
                                label: 'RUNS',
                                value: '${c.careerRuns}',
                                color: CMTheme.gold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: StatPill(
                                label: 'WKTS',
                                value: '${c.careerWickets}',
                                color: CMTheme.cyan,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.play_arrow),
                            label: Text(
                              'PLAY CAREER MATCH (${careerDiff.label})',
                            ),
                            onPressed: () {
                              store.audio.tap();
                              final team = store.favoriteTeam;
                              final opp = TeamsData
                                  .all[Random().nextInt(TeamsData.all.length)];
                              final cfg = MatchConfig(
                                matchId:
                                    'car_${DateTime.now().millisecondsSinceEpoch}',
                                mode: GameMode.career,
                                playerTeam: team,
                                opponentTeam: opp.id == team.id
                                    ? TeamsData.all.last
                                    : opp,
                                maxOvers: 2 + (c.rank.index >= 3 ? 3 : 0),
                                difficulty: careerDiff,
                                format: c.rank.index >= 2
                                    ? MatchFormat.fullMatch
                                    : MatchFormat.battingOnly,
                                stadium:
                                    store.snapshot.settings.preferredStadium,
                                seed: DateTime.now().millisecondsSinceEpoch,
                              );
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      GameplayScreen(store: store, config: cfg),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                SectionHeader(
                  title: 'SKILL UPGRADES',
                  trailing: Text(
                    '${c.skillPoints} pts left',
                    style: const TextStyle(
                      color: CMTheme.green,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _SkillRow(
                  label: 'Timing & Technique',
                  level: c.battingBonus,
                  color: CMTheme.green,
                  canUpgrade: c.skillPoints > 0 && c.battingBonus < 10,
                  onUpgrade: () => store.upgradeCareerSkill('batting'),
                ),
                const SizedBox(height: 8),
                _SkillRow(
                  label: 'Shot Power',
                  level: c.powerBonus,
                  color: CMTheme.orange,
                  canUpgrade: c.skillPoints > 0 && c.powerBonus < 10,
                  onUpgrade: () => store.upgradeCareerSkill('power'),
                ),
                const SizedBox(height: 8),
                _SkillRow(
                  label: 'Bowling Control',
                  level: c.bowlingBonus,
                  color: CMTheme.cyan,
                  canUpgrade: c.skillPoints > 0 && c.bowlingBonus < 10,
                  onUpgrade: () => store.upgradeCareerSkill('bowling'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SkillRow extends StatelessWidget {
  final String label;
  final int level;
  final Color color;
  final bool canUpgrade;
  final VoidCallback onUpgrade;

  const _SkillRow({
    required this.label,
    required this.level,
    required this.color,
    required this.canUpgrade,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        title: Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6),
          child: LinearProgressIndicator(
            value: level / 10,
            color: color,
            backgroundColor: CMTheme.surfaceLight,
          ),
        ),
        trailing: IconButton.filled(
          onPressed: canUpgrade ? onUpgrade : null,
          icon: const Icon(Icons.add),
        ),
      ),
    );
  }
}
