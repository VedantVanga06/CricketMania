import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../core/modes/daily_challenge.dart';
import '../services/game_store.dart';
import '../services/share_service.dart';
import '../widgets/cm_widgets.dart';
import 'gameplay_screen.dart';

class DailyChallengeScreen extends StatelessWidget {
  final GameStore store;

  const DailyChallengeScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final key = DailyChallengeGenerator.todayKey();
        final config = DailyChallengeGenerator.forDate(DateTime.now());
        final record = store.snapshot.dailyHistory[key];

        return Scaffold(
          appBar: AppBar(title: const Text('Daily Challenge')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.calendar_today,
                          color: CMTheme.green,
                          size: 46,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          key,
                          style: const TextStyle(
                            fontSize: 13,
                            color: CMTheme.green,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.1,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Chase ${config.presetTarget} off ${config.presetBalls} Balls',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '${config.playerTeam.name} vs ${config.opponentTeam.name} • ${config.difficulty.label} • ${config.pitch.label}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12,
                            color: CMTheme.textMuted,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: StatPill(
                                label: 'WKTS',
                                value: '${config.maxWickets}',
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: StatPill(
                                label: 'BEST',
                                value: '${record?.bestScore ?? 0}',
                                color: CMTheme.gold,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: StatPill(
                                label: 'STATUS',
                                value: (record?.completed ?? false)
                                    ? 'DONE'
                                    : 'OPEN',
                                color: (record?.completed ?? false)
                                    ? CMTheme.green
                                    : CMTheme.orange,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.play_arrow),
                            label: const Text('PLAY TODAY\'S CHALLENGE'),
                            onPressed: () {
                              store.audio.tap();
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => GameplayScreen(
                                    store: store,
                                    config: config,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            icon: const Icon(Icons.share),
                            label: const Text('SHARE CHALLENGE'),
                            onPressed: () => ShareService.shareDailyChallenge(
                              key,
                              config.presetTarget ?? 0,
                              record?.bestScore ?? 0,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (store.snapshot.dailyHistory.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const SectionHeader(title: 'LOCAL HISTORY'),
                  const SizedBox(height: 8),
                  ...store.snapshot.dailyHistory.values
                      .toList()
                      .reversed
                      .take(10)
                      .map(
                        (r) => Card(
                          child: ListTile(
                            leading: Icon(
                              r.completed
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
                              color: r.completed
                                  ? CMTheme.green
                                  : CMTheme.orange,
                            ),
                            title: Text(
                              r.dateKey,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            trailing: Text(
                              'Best: ${r.bestScore} runs',
                              style: const TextStyle(
                                color: CMTheme.gold,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
