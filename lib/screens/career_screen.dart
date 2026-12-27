import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../core/modes/career_manager.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import '../widgets/sport_art.dart';
import 'gameplay_screen.dart';

class CareerScreen extends StatelessWidget {
  final GameStore store;
  final bool embedded;

  const CareerScreen({super.key, required this.store, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final c = store.snapshot.career;
        final next = c.nextRank;
        final progress = CareerManager.progressToNextRank(c);
        final careerDiff = Difficulty.values[(c.rank.index ~/ 2).clamp(0, 3)];
        final team = store.favoriteTeam;

        return Scaffold(
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            automaticallyImplyLeading: !embedded,
            title: Text('CAREER', style: CMTheme.displayStyle(size: 22)),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              children: [
                // Illustrated Rank Hero Card
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: CMTheme.gold.withValues(alpha: 0.45),
                        width: 1.4,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            'assets/images/stadium_night.jpg',
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) =>
                                Container(color: CMTheme.surface),
                          ),
                        ),
                        Positioned.fill(
                          child: Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0xD8070D19), Color(0xEA0B1426)],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  JerseyPreview(
                                    primary: Color(team.primaryColorHex),
                                    secondary: Color(team.accentColorHex),
                                    code: team.code,
                                    size: 72,
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: CMTheme.gold,
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                          ),
                                          child: Text(
                                            c.rank.label.toUpperCase(),
                                            style: const TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.w900,
                                              color: Color(0xFF1E1500),
                                              letterSpacing: 0.8,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        Text(
                                          store.activeProfile.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: CMTheme.displayStyle(size: 22),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          next == null
                                              ? '${c.xp} XP • MAX RANK'
                                              : '${c.xp} / ${next.xpThreshold} XP to ${next.label}',
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: CMTheme.textMuted,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: LinearProgressIndicator(
                                  value: progress,
                                  minHeight: 9,
                                  color: CMTheme.gold,
                                  backgroundColor: Colors.white.withValues(
                                    alpha: 0.14,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Row(
                                children: [
                                  Expanded(
                                    child: StatPill(
                                      label: 'PLAYED',
                                      value: '${c.careerMatches}',
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: StatPill(
                                      label: 'WINS',
                                      value: '${c.careerWins}',
                                      color: CMTheme.green,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Expanded(
                                    child: StatPill(
                                      label: 'RUNS',
                                      value: '${c.careerRuns}',
                                      color: CMTheme.gold,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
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
                              SportPlayButton(
                                label:
                                    'PLAY ${careerDiff.label.toUpperCase()} MATCH',
                                icon: Icons.play_arrow_rounded,
                                height: 50,
                                onPressed: () {
                                  store.audio.tap();
                                  final opp =
                                      TeamsData.all[Random().nextInt(
                                        TeamsData.all.length,
                                      )];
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
                                    stadium: store
                                        .snapshot
                                        .settings
                                        .preferredStadium,
                                    seed: DateTime.now().millisecondsSinceEpoch,
                                  );
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => GameplayScreen(
                                        store: store,
                                        config: cfg,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                SectionHeader(
                  title: 'PLAYER UPGRADES',
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: CMTheme.green.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${c.skillPoints} PTS',
                      style: const TextStyle(
                        color: CMTheme.green,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _SkillRow(
                  label: 'Timing & Technique',
                  level: c.battingBonus,
                  color: CMTheme.green,
                  icon: Icons.adjust_rounded,
                  canUpgrade: c.skillPoints > 0 && c.battingBonus < 10,
                  onUpgrade: () => store.upgradeCareerSkill('batting'),
                ),
                const SizedBox(height: 8),
                _SkillRow(
                  label: 'Shot Power',
                  level: c.powerBonus,
                  color: CMTheme.orange,
                  icon: Icons.bolt_rounded,
                  canUpgrade: c.skillPoints > 0 && c.powerBonus < 10,
                  onUpgrade: () => store.upgradeCareerSkill('power'),
                ),
                const SizedBox(height: 8),
                _SkillRow(
                  label: 'Bowling Control',
                  level: c.bowlingBonus,
                  color: CMTheme.cyan,
                  icon: Icons.sports_baseball_rounded,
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
  final IconData icon;
  final bool canUpgrade;
  final VoidCallback onUpgrade;

  const _SkillRow({
    required this.label,
    required this.level,
    required this.color,
    required this.icon,
    required this.canUpgrade,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: CMTheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CMTheme.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    Text(
                      'LV $level/10',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: color,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: level / 10,
                    minHeight: 7,
                    color: color,
                    backgroundColor: CMTheme.surfaceLight,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          IconButton.filled(
            onPressed: canUpgrade ? onUpgrade : null,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
    );
  }
}
