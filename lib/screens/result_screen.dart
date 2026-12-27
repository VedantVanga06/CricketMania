import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/achievements_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../core/rules/cricket_rules.dart';
import '../services/game_store.dart';
import '../services/share_service.dart';
import '../widgets/cm_widgets.dart';
import 'gameplay_screen.dart';
import 'scorecard_screen.dart';

class ResultScreen extends StatelessWidget {
  final GameStore store;
  final MatchConfig config;
  final MatchResultSummary result;
  final InningsState innings1;
  final InningsState? innings2;
  final List<String> newlyUnlockedAchievements;

  const ResultScreen({
    super.key,
    required this.store,
    required this.config,
    required this.result,
    required this.innings1,
    this.innings2,
    this.newlyUnlockedAchievements = const [],
  });

  @override
  Widget build(BuildContext context) {
    final accent = result.playerWon
        ? CMTheme.green
        : (result.isTie ? CMTheme.gold : CMTheme.red);

    return Scaffold(
      appBar: AppBar(title: const Text('Match Result')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: CMTheme.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: accent, width: 2),
              ),
              child: Column(
                children: [
                  Icon(
                    result.playerWon
                        ? Icons.emoji_events
                        : (result.isTie
                              ? Icons.handshake
                              : Icons.sports_cricket),
                    color: accent,
                    size: 56,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    result.headline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w900,
                      color: accent,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    result.subtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 14,
                      color: CMTheme.textMuted,
                    ),
                  ),
                  if (result.starsEarned > 0) ...[
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: List.generate(
                        3,
                        (i) => Icon(
                          i < result.starsEarned
                              ? Icons.star
                              : Icons.star_border,
                          color: CMTheme.gold,
                          size: 32,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          children: [
                            Text(
                              result.playerTeamName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: CMTheme.textMuted,
                              ),
                            ),
                            Text(
                              '${result.playerScore}/${result.playerWickets}',
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            Text(
                              '(${result.playerOvers} ov)',
                              style: const TextStyle(
                                fontSize: 12,
                                color: CMTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (config.mode != GameMode.endlessBatting) ...[
                        const Text(
                          'VS',
                          style: TextStyle(
                            color: CMTheme.orange,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Expanded(
                          child: Column(
                            children: [
                              Text(
                                result.opponentTeamName,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: CMTheme.textMuted,
                                ),
                              ),
                              Text(
                                '${result.opponentScore}/${result.opponentWickets}',
                                style: const TextStyle(
                                  fontSize: 26,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              Text(
                                '(${result.opponentOvers} ov)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  color: CMTheme.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: StatPill(
                          label: 'FOURS',
                          value: '${result.playerFours}',
                          color: CMTheme.green,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StatPill(
                          label: 'SIXES',
                          value: '${result.playerSixes}',
                          color: CMTheme.gold,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: StatPill(
                          label: 'XP',
                          value: '+${result.xpEarned}',
                          color: CMTheme.cyan,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            if (newlyUnlockedAchievements.isNotEmpty) ...[
              const SizedBox(height: 16),
              const SectionHeader(title: 'ACHIEVEMENTS UNLOCKED'),
              const SizedBox(height: 8),
              ...newlyUnlockedAchievements.map((id) {
                final def = AchievementsData.all.firstWhere((a) => a.id == id);
                return Card(
                  child: ListTile(
                    leading: const Icon(
                      Icons.military_tech,
                      color: CMTheme.gold,
                    ),
                    title: Text(
                      def.title,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(def.description),
                    trailing: Text(
                      '+${def.xpReward} XP',
                      style: const TextStyle(
                        color: CMTheme.green,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                );
              }),
            ],

            const SizedBox(height: 18),
            ElevatedButton.icon(
              icon: const Icon(Icons.replay),
              label: const Text('PLAY AGAIN'),
              onPressed: () {
                store.audio.tap();
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (_) => GameplayScreen(
                      store: store,
                      config: MatchConfig(
                        matchId: 'm_${DateTime.now().millisecondsSinceEpoch}',
                        mode: config.mode,
                        playerTeam: config.playerTeam,
                        opponentTeam: config.opponentTeam,
                        maxOvers: config.maxOvers,
                        maxWickets: config.maxWickets,
                        difficulty: config.difficulty,
                        format: config.format,
                        pitch: config.pitch,
                        stadium: config.stadium,
                        playerBatsFirst: config.playerBatsFirst,
                        presetTarget: config.presetTarget,
                        presetBalls: config.presetBalls,
                        seed: DateTime.now().millisecondsSinceEpoch,
                        scenarioId: config.scenarioId,
                        tournamentFixtureIndex: config.tournamentFixtureIndex,
                        isEndless: config.isEndless,
                        playerOneName: config.playerOneName,
                        playerTwoName: config.playerTwoName,
                      ),
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.receipt_long),
                    label: const Text('SCORECARD'),
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ScorecardScreen(
                            innings1: innings1,
                            innings2: innings2,
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.share),
                    label: const Text('SHARE'),
                    onPressed: () => ShareService.shareMatchResult(result),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () =>
                  Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('BACK TO MAIN MENU'),
            ),
          ],
        ),
      ),
    );
  }
}
