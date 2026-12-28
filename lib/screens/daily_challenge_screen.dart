import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../core/modes/daily_challenge.dart';
import '../services/game_store.dart';
import '../services/share_service.dart';
import '../widgets/cm_widgets.dart';
import '../widgets/sport_art.dart';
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
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            title: Text(
              'DAILY CHALLENGE',
              style: CMTheme.displayStyle(size: 20),
            ),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: CMTheme.gold.withValues(alpha: 0.55),
                        width: 1.5,
                      ),
                    ),
                    child: Stack(
                      children: [
                        Positioned.fill(
                          child: Image.asset(
                            'assets/images/banner_daily.jpg',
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
                                colors: [Color(0xB8101411), Color(0xEE101411)],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Text(
                                key,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: CMTheme.gold,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.4,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'CHASE ${config.presetTarget} IN ${config.presetBalls} BALLS',
                                textAlign: TextAlign.center,
                                style: CMTheme.displayStyle(size: 24),
                              ),
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  TeamCrest(team: config.playerTeam, size: 40),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                    ),
                                    child: Text(
                                      'VS',
                                      style: CMTheme.displayStyle(
                                        size: 16,
                                        color: CMTheme.orange,
                                      ),
                                    ),
                                  ),
                                  TeamCrest(
                                    team: config.opponentTeam,
                                    size: 40,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                '${config.difficulty.label} • ${config.pitch.label} • ${config.stadium.label}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: CMTheme.textMuted,
                                  fontWeight: FontWeight.w600,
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
                              SportPlayButton(
                                label: 'PLAY TODAY\'S MATCH',
                                icon: Icons.play_arrow_rounded,
                                onPressed: () {
                                  store.audio.tap();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => GameplayScreen(
                                        store: store,
                                        config: config.newAttempt(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: 10),
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.share_rounded),
                                  label: const Text('SHARE CHALLENGE'),
                                  onPressed: () =>
                                      ShareService.shareDailyChallenge(
                                        key,
                                        config.presetTarget ?? 0,
                                        record?.bestScore ?? 0,
                                      ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (store.snapshot.dailyHistory.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const SectionHeader(title: 'RECENT CHALLENGES'),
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
                                  ? Icons.check_circle_rounded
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
                                fontWeight: FontWeight.w800,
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
