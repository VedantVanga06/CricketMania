import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/achievements_data.dart';
import '../services/game_store.dart';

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
          appBar: AppBar(
            title: Text(
              'Achievements (${unlocked.length}/${AchievementsData.all.length})',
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
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: CMTheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: done ? CMTheme.gold : CMTheme.border,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        done ? Icons.military_tech : Icons.lock_outline,
                        color: done ? CMTheme.gold : CMTheme.textMuted,
                        size: 30,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              a.title,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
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
                      Text(
                        '+${a.xpReward} XP',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: done ? CMTheme.green : CMTheme.textMuted,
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
