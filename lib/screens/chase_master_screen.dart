import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/challenges_data.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../services/game_store.dart';
import 'gameplay_screen.dart';

class ChaseMasterScreen extends StatelessWidget {
  final GameStore store;

  const ChaseMasterScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final totalStars = store.snapshot.totalChaseStars;
        return Scaffold(
          appBar: AppBar(
            title: Text('CHASE MASTER', style: CMTheme.displayStyle(size: 20)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: CMTheme.gold, size: 20),
                    const SizedBox(width: 4),
                    Text(
                      '$totalStars/${ChallengesData.all.length * 3}',
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: ChallengesData.all.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final sc = ChallengesData.all[idx];
                final earned = store.snapshot.chaseStars[sc.id] ?? 0;
                final locked = totalStars < sc.unlockStarsRequired;
                return InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: locked
                      ? null
                      : () {
                          store.audio.tap();
                          final playerTeam = store.favoriteTeam;
                          final oppTeam =
                              TeamsData.all[(idx + 1) % TeamsData.all.length];
                          final config = MatchConfig(
                            matchId:
                                'chase_${sc.id}_${DateTime.now().millisecondsSinceEpoch}',
                            mode: GameMode.chaseMaster,
                            playerTeam: playerTeam,
                            opponentTeam: oppTeam.id == playerTeam.id
                                ? TeamsData.all.last
                                : oppTeam,
                            maxOvers: sc.oversEquivalent,
                            maxWickets: sc.wicketsInHand,
                            difficulty: sc.difficulty,
                            pitch: sc.pitch,
                            stadium: sc.stadium,
                            playerBatsFirst: false,
                            presetTarget: sc.targetRuns,
                            presetBalls: sc.ballsAvailable,
                            seed: sc.number * 997 + Random().nextInt(99),
                            scenarioId: sc.id,
                            titleOverride: sc.title,
                          );
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  GameplayScreen(store: store, config: config),
                            ),
                          );
                        },
                  child: Opacity(
                    opacity: locked ? 0.52 : 1.0,
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: CMTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: earned > 0 ? CMTheme.green : CMTheme.border,
                        ),
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: locked
                                ? CMTheme.surfaceLight
                                : CMTheme.orange.withValues(alpha: 0.2),
                            child: locked
                                ? const Icon(
                                    Icons.lock,
                                    size: 18,
                                    color: CMTheme.textMuted,
                                  )
                                : Text(
                                    '${sc.number}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      color: CMTheme.orange,
                                    ),
                                  ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  sc.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                                Text(
                                  'Need ${sc.targetRuns} off ${sc.ballsAvailable} • ${sc.wicketsInHand} wkts • ${sc.difficulty.label}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: CMTheme.gold,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  locked
                                      ? 'Unlock at ${sc.unlockStarsRequired} stars'
                                      : sc.description,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: CMTheme.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: List.generate(
                              3,
                              (i) => Icon(
                                i < earned ? Icons.star : Icons.star_border,
                                size: 18,
                                color: CMTheme.gold,
                              ),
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
      },
    );
  }
}
