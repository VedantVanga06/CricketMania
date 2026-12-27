import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import 'gameplay_screen.dart';
import 'team_select_screen.dart';

class MatchConfigScreen extends StatefulWidget {
  final GameStore store;
  final GameMode mode;

  const MatchConfigScreen({super.key, required this.store, required this.mode});

  @override
  State<MatchConfigScreen> createState() => _MatchConfigScreenState();
}

class _MatchConfigScreenState extends State<MatchConfigScreen> {
  late TeamData playerTeam;
  late TeamData opponentTeam;
  late Difficulty difficulty;
  late StadiumTheme stadium;
  PitchType pitch = PitchType.balanced;
  int overs = 2;
  MatchFormat format = MatchFormat.battingOnly;
  bool playerBatsFirst = true;

  @override
  void initState() {
    super.initState();
    playerTeam = widget.store.favoriteTeam;
    opponentTeam = TeamsData.all.firstWhere(
      (t) => t.id != playerTeam.id,
      orElse: () => TeamsData.all.last,
    );
    difficulty = widget.store.snapshot.settings.defaultDifficulty;
    stadium = widget.store.snapshot.settings.preferredStadium;
    if (widget.mode == GameMode.superOver) {
      overs = 1;
    } else if (widget.mode == GameMode.endlessBatting ||
        widget.mode == GameMode.practice) {
      overs = 99;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isQuick = widget.mode == GameMode.quickMatch;
    final isSuper = widget.mode == GameMode.superOver;
    final isEndless = widget.mode == GameMode.endlessBatting;
    final isPractice = widget.mode == GameMode.practice;

    return Scaffold(
      appBar: AppBar(title: Text(widget.mode.label)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Teams Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await Navigator.push<TeamData>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TeamSelectScreen(
                                title: 'Select Your Team',
                                selectedTeamId: playerTeam.id,
                              ),
                            ),
                          );
                          if (picked != null && mounted) {
                            setState(() {
                              playerTeam = picked;
                              if (opponentTeam.id == playerTeam.id) {
                                opponentTeam = TeamsData.all.firstWhere(
                                  (t) => t.id != playerTeam.id,
                                );
                              }
                            });
                          }
                        },
                        child: Column(
                          children: [
                            TeamBadge(team: playerTeam, size: 52),
                            const SizedBox(height: 8),
                            Text(
                              playerTeam.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const Text(
                              'YOUR TEAM',
                              style: TextStyle(
                                fontSize: 10,
                                color: CMTheme.green,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        'VS',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: CMTheme.orange,
                        ),
                      ),
                    ),
                    Expanded(
                      child: InkWell(
                        onTap: () async {
                          final picked = await Navigator.push<TeamData>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => TeamSelectScreen(
                                title: 'Select Opponent',
                                selectedTeamId: opponentTeam.id,
                                excludeTeamId: playerTeam.id,
                              ),
                            ),
                          );
                          if (picked != null && mounted) {
                            setState(() => opponentTeam = picked);
                          }
                        },
                        child: Column(
                          children: [
                            TeamBadge(team: opponentTeam, size: 52),
                            const SizedBox(height: 8),
                            Text(
                              opponentTeam.name,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                            const Text(
                              'OPPONENT',
                              style: TextStyle(
                                fontSize: 10,
                                color: CMTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            if (isQuick) ...[
              const SectionHeader(title: 'OVERS'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [1, 2, 5, 10, 20].map((o) {
                  return ChoiceChip(
                    label: Text('$o ${o == 1 ? "Over" : "Overs"}'),
                    selected: overs == o,
                    onSelected: (_) => setState(() => overs = o),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'MATCH FORMAT'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Batting Only'),
                    selected: format == MatchFormat.battingOnly,
                    onSelected: (_) =>
                        setState(() => format = MatchFormat.battingOnly),
                  ),
                  ChoiceChip(
                    label: const Text('Full Match (Bat & Bowl)'),
                    selected: format == MatchFormat.fullMatch,
                    onSelected: (_) =>
                        setState(() => format = MatchFormat.fullMatch),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const SectionHeader(title: 'INNINGS CHOICE'),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Bat First'),
                    selected: playerBatsFirst,
                    onSelected: (_) => setState(() => playerBatsFirst = true),
                  ),
                  ChoiceChip(
                    label: const Text('Chase Target'),
                    selected: !playerBatsFirst,
                    onSelected: (_) => setState(() => playerBatsFirst = false),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            if (isSuper) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: CMTheme.orange.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: CMTheme.orange.withValues(alpha: 0.45),
                  ),
                ),
                child: const Text(
                  'Super Over: 6 legal deliveries • 2 wickets max. Chase or defend for glory!',
                  style: TextStyle(fontSize: 12, color: CMTheme.textPrimary),
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: const Text('Bat First'),
                    selected: playerBatsFirst,
                    onSelected: (_) => setState(() => playerBatsFirst = true),
                  ),
                  ChoiceChip(
                    label: const Text('Chase'),
                    selected: !playerBatsFirst,
                    onSelected: (_) => setState(() => playerBatsFirst = false),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],

            const SectionHeader(title: 'DIFFICULTY'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: Difficulty.values.map((d) {
                return ChoiceChip(
                  label: Text(d.label),
                  selected: difficulty == d,
                  onSelected: (_) => setState(() => difficulty = d),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),

            const SectionHeader(title: 'PITCH TYPE'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: PitchType.values.map((p) {
                return ChoiceChip(
                  label: Text(p.label),
                  selected: pitch == p,
                  onSelected: (_) => setState(() => pitch = p),
                );
              }).toList(),
            ),
            const SizedBox(height: 4),
            Text(
              pitch.hint,
              style: const TextStyle(fontSize: 12, color: CMTheme.textMuted),
            ),
            const SizedBox(height: 16),

            const SectionHeader(title: 'STADIUM'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: StadiumTheme.values.map((s) {
                return ChoiceChip(
                  label: Text(s.label),
                  selected: stadium == s,
                  onSelected: (_) => setState(() => stadium = s),
                );
              }).toList(),
            ),
            const SizedBox(height: 24),

            ElevatedButton.icon(
              icon: const Icon(Icons.play_arrow_rounded),
              label: Text(isPractice ? 'START PRACTICE' : 'START MATCH'),
              onPressed: () {
                widget.store.audio.tap();
                final config = MatchConfig(
                  matchId:
                      'm_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}',
                  mode: widget.mode,
                  playerTeam: playerTeam,
                  opponentTeam: opponentTeam,
                  maxOvers: isSuper
                      ? 1
                      : (isEndless || isPractice ? 99 : overs),
                  maxWickets: isSuper ? 2 : (isEndless ? 1 : 10),
                  difficulty: difficulty,
                  format: isQuick ? format : MatchFormat.battingOnly,
                  pitch: pitch,
                  stadium: stadium,
                  playerBatsFirst: playerBatsFirst,
                  seed: DateTime.now().millisecondsSinceEpoch,
                  isEndless: isEndless || isPractice,
                );
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        GameplayScreen(store: widget.store, config: config),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
