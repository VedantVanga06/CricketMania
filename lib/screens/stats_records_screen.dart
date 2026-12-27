import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../services/game_store.dart';

class StatsRecordsScreen extends StatelessWidget {
  final GameStore store;

  const StatsRecordsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final s = store.snapshot.stats;
        final items = <(String, String)>[
          ('Total Matches', '${s.totalMatches}'),
          ('Matches Won', '${s.totalWins}'),
          ('Total Runs', '${s.totalRuns}'),
          ('Total Fours', '${s.totalFours}'),
          ('Total Sixes', '${s.totalSixes}'),
          ('Highest Individual Score', '${s.highestInnings}'),
          (
            'Fastest Fifty',
            s.fastestFiftyBalls == 0 ? '-' : '${s.fastestFiftyBalls} balls',
          ),
          (
            'Fastest Century',
            s.fastestCenturyBalls == 0 ? '-' : '${s.fastestCenturyBalls} balls',
          ),
          ('Best Bowling Figures', s.bestBowlingText),
          (
            'Endless Best Score',
            '${s.endlessBestScore} (${s.endlessBestBalls} balls)',
          ),
          ('Super Over Best', '${s.superOverBest}'),
          ('Highest Successful Chase', '${s.highestChase}'),
          ('Longest Win Streak', '${s.longestWinStreak}'),
          ('Max Consecutive Sixes', '${s.maxConsecutiveSixes}'),
          ('Tournament Trophies', '${s.tournamentTrophies}'),
          ('Chase Master Stars', '${store.snapshot.totalChaseStars}'),
        ];

        return Scaffold(
          appBar: AppBar(title: const Text('Statistics & Records')),
          body: SafeArea(
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (_, i) => Card(
                child: ListTile(
                  dense: true,
                  title: Text(
                    items[i].$1,
                    style: const TextStyle(color: CMTheme.textMuted),
                  ),
                  trailing: Text(
                    items[i].$2,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: CMTheme.gold,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
