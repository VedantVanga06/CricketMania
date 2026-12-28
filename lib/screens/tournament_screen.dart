import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../core/modes/tournament_manager.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import '../widgets/sport_art.dart';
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
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            title: Text(
              'CHAMPIONSHIP CUP',
              style: CMTheme.displayStyle(size: 20),
            ),
            actions: [
              if (t != null)
                TextButton(
                  onPressed: () => widget.store.abandonTournament(),
                  child: const Text(
                    'RESET',
                    style: TextStyle(
                      color: CMTheme.orange,
                      fontWeight: FontWeight.w900,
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
      padding: const EdgeInsets.all(16),
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: SizedBox(
            height: 220,
            child: Stack(
              fit: StackFit.expand,
              children: [
                Image.asset(
                  'assets/images/trophy_cup.jpg',
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Container(color: CMTheme.surface),
                ),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0x22101411), Color(0xEE101411)],
                    ),
                  ),
                ),
                Positioned(
                  left: 16,
                  right: 16,
                  bottom: 16,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '8-TEAM KNOCKOUT CUP',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                          color: CMTheme.gold,
                          letterSpacing: 1.4,
                        ),
                      ),
                      Text(
                        'LIFT THE TROPHY',
                        style: CMTheme.displayStyle(size: 26),
                      ),
                      const Text(
                        '2 groups of 4 • Net Run Rate • Semifinals & Final',
                        style: TextStyle(
                          fontSize: 12,
                          color: CMTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () async {
            final picked = await Navigator.push<TeamData>(
              context,
              MaterialPageRoute(
                builder: (_) => TeamSelectScreen(
                  title: 'Choose Your Squad',
                  selectedTeamId: _selectedTeamId,
                ),
              ),
            );
            if (picked != null && mounted) {
              setState(() => _selectedTeamId = picked.id);
            }
          },
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: CMTheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: CMTheme.border),
            ),
            child: Row(
              children: [
                TeamCrest(team: team, size: 46),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        team.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        team.city,
                        style: const TextStyle(
                          color: CMTheme.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Text(
                  'SWAP',
                  style: TextStyle(
                    color: CMTheme.orange,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        Wrap(
          spacing: 8,
          children: [1, 2, 5]
              .map(
                (o) => ChoiceChip(
                  label: Text(o == 1 ? '1 Over' : '$o Overs'),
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
        const SizedBox(height: 20),
        SportPlayButton(
          label: 'ENTER TOURNAMENT',
          icon: Icons.emoji_events_rounded,
          onPressed: () {
            widget.store.audio.tap();
            widget.store.startNewTournament(
              _selectedTeamId,
              _difficulty,
              _overs,
            );
          },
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
    final knockouts = t.fixtures
        .where((f) => f.stage.startsWith('Semi') || f.stage == 'Final')
        .toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        if (t.completed)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: CMTheme.gold, width: 2),
              color: CMTheme.gold.withValues(alpha: 0.12),
            ),
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: Image.asset(
                    'assets/images/trophy_cup.jpg',
                    height: 140,
                    width: 140,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Icon(
                      Icons.emoji_events,
                      size: 72,
                      color: CMTheme.gold,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  t.championTeamId == t.playerTeamId
                      ? 'CHAMPIONS!'
                      : '${TeamsData.byId(t.championTeamId ?? "hyd").name} Won',
                  style: CMTheme.displayStyle(size: 26, color: CMTheme.gold),
                ),
                const SizedBox(height: 12),
                SportPlayButton(
                  label: 'PLAY NEW CUP',
                  icon: Icons.replay_rounded,
                  height: 48,
                  onPressed: () => widget.store.abandonTournament(),
                ),
              ],
            ),
          )
        else if (nextIdx != null)
          Builder(
            builder: (_) {
              final f = t.fixtures[nextIdx];
              final oppId = f.teamAId == t.playerTeamId ? f.teamBId : f.teamAId;
              final opp = TeamsData.byId(oppId);
              final playerTeam = TeamsData.byId(t.playerTeamId);
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF202923), Color(0xFF151C17)],
                  ),
                  border: Border.all(
                    color: CMTheme.gold.withValues(alpha: 0.5),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      'NEXT MATCH  •  ${f.stage.toUpperCase()}',
                      style: const TextStyle(
                        fontSize: 11,
                        color: CMTheme.gold,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        Column(
                          children: [
                            TeamCrest(team: playerTeam, size: 48),
                            const SizedBox(height: 4),
                            Text(
                              playerTeam.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'VS',
                          style: CMTheme.displayStyle(
                            size: 22,
                            color: CMTheme.orange,
                          ),
                        ),
                        Column(
                          children: [
                            TeamCrest(team: opp, size: 48),
                            const SizedBox(height: 4),
                            Text(
                              opp.code,
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SportPlayButton(
                      label: 'PLAY FIXTURE',
                      icon: Icons.play_arrow_rounded,
                      height: 48,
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
                          stadium:
                              widget.store.snapshot.settings.preferredStadium,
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
                  ],
                ),
              );
            },
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: CMTheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CMTheme.border),
            ),
            child: const Text(
              'You did not advance to the knockouts. Tap RESET to chase the Cup again!',
              textAlign: TextAlign.center,
              style: TextStyle(color: CMTheme.textMuted),
            ),
          ),

        if (knockouts.isNotEmpty) ...[
          const SizedBox(height: 16),
          const SectionHeader(title: 'KNOCKOUT BRACKET'),
          const SizedBox(height: 8),
          ...knockouts.map((f) => _FixtureTile(fixture: f)),
        ],
        const SizedBox(height: 16),
        _StandingsCard(
          title: 'GROUP A',
          rows: groupA,
          playerTeamId: t.playerTeamId,
        ),
        const SizedBox(height: 10),
        _StandingsCard(
          title: 'GROUP B',
          rows: groupB,
          playerTeamId: t.playerTeamId,
        ),
        const SizedBox(height: 16),
        const SectionHeader(title: 'ALL FIXTURES'),
        const SizedBox(height: 8),
        ...t.fixtures.map((f) => _FixtureTile(fixture: f)),
      ],
    );
  }
}

class _FixtureTile extends StatelessWidget {
  final TournamentFixture fixture;

  const _FixtureTile({required this.fixture});

  @override
  Widget build(BuildContext context) {
    final a = TeamsData.byId(fixture.teamAId);
    final b = TeamsData.byId(fixture.teamBId);
    return Card(
      margin: const EdgeInsets.only(bottom: 6),
      child: ListTile(
        dense: true,
        leading: TeamCrest(team: a, size: 30),
        title: Text(
          '${a.code} vs ${b.code} • ${fixture.stage}',
          style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
        ),
        subtitle: Text(
          fixture.played
              ? '${a.code} ${fixture.scoreA}/${fixture.wicketsA} vs ${b.code} ${fixture.scoreB}/${fixture.wicketsB}'
              : 'Upcoming',
          style: const TextStyle(fontSize: 11, color: CMTheme.textMuted),
        ),
        trailing: fixture.played
            ? Text(
                TeamsData.byId(fixture.winnerId ?? a.id).code,
                style: const TextStyle(
                  color: CMTheme.green,
                  fontWeight: FontWeight.w900,
                ),
              )
            : const Icon(
                Icons.schedule_rounded,
                size: 16,
                color: CMTheme.textMuted,
              ),
      ),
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
                letterSpacing: 1.0,
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                columnSpacing: 18,
                headingRowHeight: 32,
                dataRowMinHeight: 34,
                dataRowMaxHeight: 40,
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
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            TeamCrest(team: team, size: 22),
                            const SizedBox(width: 6),
                            Text(
                              team.code,
                              style: TextStyle(
                                fontWeight: FontWeight.w900,
                                color: isMe
                                    ? CMTheme.orange
                                    : CMTheme.textPrimary,
                              ),
                            ),
                          ],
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
            ),
          ],
        ),
      ),
    );
  }
}
