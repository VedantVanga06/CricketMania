import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../core/modes/tournament_manager.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import 'gameplay_screen.dart';
import 'team_select_screen.dart';

class TournamentScreen extends StatefulWidget {
  final GameStore store;

  const TournamentScreen({super.key, required this.store});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen> {
  String _selectedTeamId = 'hyd';
  Difficulty _difficulty = Difficulty.pro;
  int _overs = 2;

  @override
  void initState() {
    super.initState();
    _selectedTeamId = widget.store.favoriteTeam.id;
    _difficulty = widget.store.snapshot.settings.defaultDifficulty;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final t = widget.store.snapshot.activeTournament;
        return Scaffold(
          appBar: AppBar(
            title: const Text('Tournament Cup'),
            actions: [
              if (t != null)
                TextButton(
                  onPressed: () => widget.store.abandonTournament(),
                  child: const Text(
                    'NEW',
                    style: TextStyle(
                      color: CMTheme.orange,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          body: SafeArea(child: t == null ? _buildSetup() : _buildDashboard(t)),
        );
      },
    );
  }

  Widget _buildSetup() {
    final team = TeamsData.byId(_selectedTeamId);
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const Icon(Icons.emoji_events, color: CMTheme.gold, size: 52),
                const SizedBox(height: 10),
                const Text(
                  '8-Team Championship',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                const Text(
                  '2 groups of 4 • Points & Net Run Rate • Semifinals & Final',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12, color: CMTheme.textMuted),
                ),
                const SizedBox(height: 16),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: CMTheme.border),
                  ),
                  leading: TeamBadge(team: team, size: 42),
                  title: Text(
                    team.name,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(team.city),
                  trailing: const Icon(Icons.edit),
                  onTap: () async {
                    final picked = await Navigator.push<TeamData>(
                      context,
                      MaterialPageRoute(
                        builder: (_) => TeamSelectScreen(
                          title: 'Choose Tournament Team',
                          selectedTeamId: _selectedTeamId,
                        ),
                      ),
                    );
                    if (picked != null && mounted) {
                      setState(() => _selectedTeamId = picked.id);
                    }
                  },
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  children: [1, 2, 5]
                      .map(
                        (o) => ChoiceChip(
                          label: Text('$o Overs'),
                          selected: _overs == o,
                          onSelected: (_) => setState(() => _overs = o),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  children: Difficulty.values
                      .map(
                        (d) => ChoiceChip(
                          label: Text(d.label),
                          selected: _difficulty == d,
                          onSelected: (_) => setState(() => _difficulty = d),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      widget.store.audio.tap();
                      widget.store.startNewTournament(
                        _selectedTeamId,
                        _difficulty,
                        _overs,
                      );
                    },
                    child: const Text('START TOURNAMENT'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDashboard(TournamentState t) {
    final nextIdx = TournamentManager.nextPlayerFixtureIndex(t);
    final groupA = TournamentManager.calculateStandings(
      t,
      groupFilter: 'Group A',
    );
    final groupB = TournamentManager.calculateStandings(
      t,
      groupFilter: 'Group B',
    );

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (t.completed)
          Card(
            color: CMTheme.gold.withValues(alpha: 0.14),
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                children: [
                  const Icon(Icons.emoji_events, color: CMTheme.gold, size: 52),
                  const SizedBox(height: 8),
                  Text(
                    t.championTeamId == t.playerTeamId
                        ? 'CHAMPIONS!'
                        : '${TeamsData.byId(t.championTeamId ?? "hyd").name} Won the Cup',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: CMTheme.gold,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () => widget.store.abandonTournament(),
                    child: const Text('START NEW CUP'),
                  ),
                ],
              ),
            ),
          )
        else if (nextIdx != null) ...[
          Builder(
            builder: (_) {
              final f = t.fixtures[nextIdx];
              final oppId = f.teamAId == t.playerTeamId ? f.teamBId : f.teamAId;
              final opp = TeamsData.byId(oppId);
              final playerTeam = TeamsData.byId(t.playerTeamId);
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      Text(
                        'NEXT MATCH • ${f.stage.toUpperCase()}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: CMTheme.gold,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Column(
                            children: [
                              TeamBadge(team: playerTeam),
                              const SizedBox(height: 4),
                              Text(playerTeam.code),
                            ],
                          ),
                          const Text(
                            'VS',
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              color: CMTheme.orange,
                            ),
                          ),
                          Column(
                            children: [
                              TeamBadge(team: opp),
                              const SizedBox(height: 4),
                              Text(opp.code),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('PLAY FIXTURE'),
                          onPressed: () {
                            widget.store.audio.tap();
                            final cfg = MatchConfig(
                              matchId:
                                  't_${DateTime.now().millisecondsSinceEpoch}_$nextIdx',
                              mode: GameMode.tournament,
                              playerTeam: playerTeam,
                              opponentTeam: opp,
                              maxOvers: t.overs,
                              difficulty: t.difficulty,
                              format: MatchFormat.battingOnly,
                              stadium: widget
                                  .store
                                  .snapshot
                                  .settings
                                  .preferredStadium,
                              seed:
                                  DateTime.now().millisecondsSinceEpoch +
                                  Random().nextInt(99),
                              tournamentFixtureIndex: nextIdx,
                            );
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => GameplayScreen(
                                  store: widget.store,
                                  config: cfg,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ] else ...[
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'You did not advance to the next stage. Start a new tournament to try again!',
                textAlign: TextAlign.center,
                style: TextStyle(color: CMTheme.textMuted),
              ),
            ),
          ),
        ],
        const SizedBox(height: 16),
        _StandingsCard(
          title: 'GROUP A',
          rows: groupA,
          playerTeamId: t.playerTeamId,
        ),
        const SizedBox(height: 12),
        _StandingsCard(
          title: 'GROUP B',
          rows: groupB,
          playerTeamId: t.playerTeamId,
        ),
        const SizedBox(height: 16),
        const SectionHeader(title: 'FIXTURES'),
        const SizedBox(height: 8),
        ...t.fixtures.map((f) {
          final a = TeamsData.byId(f.teamAId);
          final b = TeamsData.byId(f.teamBId);
          return Card(
            child: ListTile(
              dense: true,
              title: Text(
                '${a.code} vs ${b.code} • ${f.stage}',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                f.played
                    ? '${a.code} ${f.scoreA}/${f.wicketsA} vs ${b.code} ${f.scoreB}/${f.wicketsB}'
                    : 'Upcoming',
                style: const TextStyle(fontSize: 12, color: CMTheme.textMuted),
              ),
              trailing: f.played
                  ? Text(
                      TeamsData.byId(f.winnerId ?? a.id).code,
                      style: const TextStyle(
                        color: CMTheme.green,
                        fontWeight: FontWeight.w900,
                      ),
                    )
                  : const Icon(
                      Icons.schedule,
                      size: 16,
                      color: CMTheme.textMuted,
                    ),
            ),
          );
        }),
      ],
    );
  }
}

class _StandingsCard extends StatelessWidget {
  final String title;
  final List<StandingRow> rows;
  final String playerTeamId;

  const _StandingsCard({
    required this.title,
    required this.rows,
    required this.playerTeamId,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: CMTheme.gold,
              ),
            ),
            DataTable(
              columnSpacing: 16,
              headingRowHeight: 32,
              dataRowMinHeight: 32,
              dataRowMaxHeight: 38,
              columns: const [
                DataColumn(label: Text('Team')),
                DataColumn(label: Text('P'), numeric: true),
                DataColumn(label: Text('W'), numeric: true),
                DataColumn(label: Text('Pts'), numeric: true),
                DataColumn(label: Text('NRR'), numeric: true),
              ],
              rows: rows.map((r) {
                final team = TeamsData.byId(r.teamId);
                final isMe = r.teamId == playerTeamId;
                return DataRow(
                  cells: [
                    DataCell(
                      Text(
                        team.code,
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: isMe ? CMTheme.orange : CMTheme.textPrimary,
                        ),
                      ),
                    ),
                    DataCell(Text('${r.played}')),
                    DataCell(Text('${r.won}')),
                    DataCell(
                      Text(
                        '${r.points}',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    DataCell(Text(r.netRunRate.toStringAsFixed(2))),
                  ],
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }
}
