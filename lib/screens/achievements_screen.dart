import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/achievements_data.dart';
import '../services/game_store.dart';
import '../widgets/sport_art.dart';

class AchievementsScreen extends StatelessWidget {
  final GameStore store;

  const AchievementsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final unlocked = store.snapshot.unlockedAchievements;
        return Scaffold(
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            title: Text(
              'MEDALS (${unlocked.length}/${AchievementsData.all.length})',
              style: CMTheme.displayStyle(size: 20),
            ),
          ),
          body: SafeArea(
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: AchievementsData.all.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, idx) {
                final a = AchievementsData.all[idx];
                final done = unlocked.contains(a.id);
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: CMTheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: done ? CMTheme.gold : CMTheme.border,
                      width: done ? 1.5 : 1.0,
                    ),
                  ),
                  child: Row(
                    children: [
                      AchievementMedal(
                        unlocked: done,
                        icon: Icons.star_rounded,
                        size: 42,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                fontSize: 14,
                                color: done
                                    ? CMTheme.textPrimary
                                    : CMTheme.textMuted,
                              ),
                            ),
                            Text(
                              a.description,
                              style: const TextStyle(
                                fontSize: 12,
                                color: CMTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: (done ? CMTheme.green : CMTheme.surfaceLight)
                              .withValues(alpha: done ? 0.2 : 1.0),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+${a.xpReward} XP',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            color: done ? CMTheme.green : CMTheme.textMuted,
                          ),
                        ),
                      ),
                    ],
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
