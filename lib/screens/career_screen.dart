import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/cosmetics_data.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../core/modes/career_manager.dart';
import '../services/game_store.dart';
import '../widgets/sport_art.dart';
import 'gameplay_screen.dart';

/// V3 Stadium Edition Career Journey — player avatar wearing equipped jersey,
/// Rookie→Legend progression path, next milestone, compact upgrades, and quick play.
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
        final team = store.favoriteTeam;
        final next = c.nextRank;
        final progress = CareerManager.progressToNextRank(c);
        final careerDiff = Difficulty.values[(c.rank.index ~/ 2).clamp(0, 3)];
        final jerseyCosmetic = CosmeticsData.byId(
          store.snapshot.equippedJerseyId,
        );
        final jAccent = jerseyCosmetic.id == 'jersey_team'
            ? Color(team.accentColorHex)
            : Color(jerseyCosmetic.secondaryColorHex);

        return Scaffold(
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            automaticallyImplyLeading: !embedded,
            title: Text('CAREER', style: CMTheme.displayStyle(size: 26)),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              children: [
                // Player Journey Header (Avatar + Rank + XP)
                Row(
                  children: [
                    DecoratedBox(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: jAccent, width: 2),
                        ),
                      ),
                      child: Image.asset(
                        'assets/images/career_portrait.jpg',
                        width: 88,
                        height: 96,
                        fit: BoxFit.cover,
                        cacheWidth: 264,
                        semanticLabel: 'Cricket player wearing a helmet',
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.rank.label.toUpperCase(),
                            style: CMTheme.labelStyle(
                              size: 10.5,
                              color: CMTheme.gold,
                              letterSpacing: 1.4,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            store.activeProfile.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: CMTheme.displayStyle(size: 26),
                          ),
                          const SizedBox(height: 6),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(3),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                              color: CMTheme.lime,
                              backgroundColor: CMTheme.surfaceElevated,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            next == null
                                ? '${c.xp} XP • Legend reached'
                                : '${c.xp} / ${next.xpThreshold} XP to ${next.label}',
                            style: CMTheme.bodyStyle(
                              size: 11.5,
                              color: CMTheme.sage,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                SportPlayButton(
                  label: 'PLAY CAREER MATCH',
                  icon: Icons.play_arrow_rounded,
                  height: 50,
                  onPressed: () {
                    store.audio.tap();
                    final opp =
                        TeamsData.all[Random().nextInt(TeamsData.all.length)];
                    final cfg = MatchConfig(
                      matchId: 'car_${DateTime.now().millisecondsSinceEpoch}',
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
                      stadium: store.snapshot.settings.preferredStadium,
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
                const SizedBox(height: 20),

                // Visual Progression Path: Rookie -> Legend
                Text('JOURNEY', style: CMTheme.labelStyle(size: 10.5)),
                const SizedBox(height: 10),
                Row(
                  children: CareerRank.values.map((r) {
                    final reached = c.rank.index >= r.index;
                    final current = c.rank == r;
                    return Expanded(
                      child: Column(
                        children: [
                          Container(
                            height: 4,
                            margin: const EdgeInsets.symmetric(horizontal: 2),
                            color: reached
                                ? CMTheme.lime
                                : CMTheme.surfaceElevated,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            switch (r) {
                              CareerRank.rookie => 'Rookie',
                              CareerRank.clubPlayer => 'Club',
                              CareerRank.domesticPlayer => 'Domestic',
                              CareerRank.professional => 'Pro',
                              CareerRank.internationalStar => 'Star',
                              CareerRank.cricketLegend => 'Legend',
                            },
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontFamily: CMTheme.bodyFont,
                              fontSize: 9.5,
                              fontWeight: current
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: current
                                  ? CMTheme.lime
                                  : (reached ? CMTheme.chalk : CMTheme.sage),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 20),

                // Clean hairline stat strip (no boxed nested cards!)
                const Divider(),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Row(
                    children: [
                      _InlineStat(
                        label: 'Matches',
                        value: '${c.careerMatches}',
                      ),
                      _InlineStat(label: 'Wins', value: '${c.careerWins}'),
                      _InlineStat(label: 'Runs', value: '${c.careerRuns}'),
                      _InlineStat(
                        label: 'Wickets',
                        value: '${c.careerWickets}',
                      ),
                    ],
                  ),
                ),
                const Divider(),
                const SizedBox(height: 18),

                Row(
                  children: [
                    Text('SKILLS', style: CMTheme.labelStyle(size: 10.5)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${c.skillPoints} pts left',
                        textAlign: TextAlign.right,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CMTheme.bodyStyle(
                          size: 12,
                          color: c.skillPoints > 0
                              ? CMTheme.lime
                              : CMTheme.sage,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                _SkillBarRow(
                  label: 'Timing & Technique',
                  level: c.battingBonus,
                  canUpgrade: c.skillPoints > 0 && c.battingBonus < 10,
                  onUpgrade: () => store.upgradeCareerSkill('batting'),
                ),
                const Divider(),
                _SkillBarRow(
                  label: 'Shot Power',
                  level: c.powerBonus,
                  canUpgrade: c.skillPoints > 0 && c.powerBonus < 10,
                  onUpgrade: () => store.upgradeCareerSkill('power'),
                ),
                const Divider(),
                _SkillBarRow(
                  label: 'Bowling Control',
                  level: c.bowlingBonus,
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

class _InlineStat extends StatelessWidget {
  final String label;
  final String value;

  const _InlineStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(value, style: CMTheme.displayStyle(size: 24)),
          Text(label, style: CMTheme.bodyStyle(size: 11, color: CMTheme.sage)),
        ],
      ),
    );
  }
}

class _SkillBarRow extends StatelessWidget {
  final String label;
  final int level;
  final bool canUpgrade;
  final VoidCallback onUpgrade;

  const _SkillBarRow({
    required this.label,
    required this.level,
    required this.canUpgrade,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: CMTheme.bodyStyle(
                          size: 14,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$level / 10',
                      style: CMTheme.bodyStyle(size: 12, color: CMTheme.sage),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(2),
                  child: LinearProgressIndicator(
                    value: level / 10,
                    minHeight: 5,
                    color: CMTheme.lime,
                    backgroundColor: CMTheme.surfaceElevated,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconButton(
            onPressed: canUpgrade ? onUpgrade : null,
            style: IconButton.styleFrom(
              backgroundColor: canUpgrade
                  ? CMTheme.lime
                  : CMTheme.surfaceElevated,
              foregroundColor: canUpgrade ? CMTheme.onLime : CMTheme.sage,
            ),
            icon: const Icon(Icons.add_rounded, size: 20),
          ),
        ],
      ),
    );
  }
}
