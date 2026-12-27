import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/rules/cricket_rules.dart';
import '../widgets/cm_widgets.dart';

class ScorecardScreen extends StatelessWidget {
  final InningsState innings1;
  final InningsState? innings2;

  const ScorecardScreen({super.key, required this.innings1, this.innings2});

  @override
  Widget build(BuildContext context) {
    final tabs = <Widget>[const Tab(text: '1st Innings')];
    final views = <Widget>[_InningsTab(innings: innings1)];
    if (innings2 != null) {
      tabs.add(const Tab(text: '2nd Innings'));
      views.add(_InningsTab(innings: innings2!));
    }

    return DefaultTabController(
      length: tabs.length,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Scorecard'),
          bottom: tabs.length > 1 ? TabBar(tabs: tabs) : null,
        ),
        body: TabBarView(children: views),
      ),
    );
  }
}

class _InningsTab extends StatelessWidget {
  final InningsState innings;

  const _InningsTab({required this.innings});

  @override
  Widget build(BuildContext context) {
    final batters = innings.batterStats
        .where((b) => b.balls > 0 || b.isOut)
        .toList();
    final bowlers = innings.bowlerStats.values.toList();

    return ListView(
      padding: const EdgeInsets.all(14),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        innings.battingTeam.name,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Text(
                        'Extras: ${innings.wides + innings.noBalls} (Wd ${innings.wides}, Nb ${innings.noBalls})',
                        style: const TextStyle(
                          fontSize: 12,
                          color: CMTheme.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  '${innings.scoreString} (${innings.oversFormatted})',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: CMTheme.gold,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        const SectionHeader(title: 'BATTING'),
        const SizedBox(height: 6),
        Card(
          child: DataTable(
            columnSpacing: 14,
            headingRowHeight: 36,
            dataRowMinHeight: 38,
            dataRowMaxHeight: 48,
            columns: const [
              DataColumn(label: Text('Batter')),
              DataColumn(label: Text('R'), numeric: true),
              DataColumn(label: Text('B'), numeric: true),
              DataColumn(label: Text('4/6'), numeric: true),
              DataColumn(label: Text('SR'), numeric: true),
            ],
            rows: batters
                .map(
                  (b) => DataRow(
                    cells: [
                      DataCell(
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              b.playerName,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              b.isOut ? (b.dismissalText ?? 'out') : 'not out',
                              style: const TextStyle(
                                fontSize: 10,
                                color: CMTheme.textMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      DataCell(
                        Text(
                          '${b.runs}',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      DataCell(Text('${b.balls}')),
                      DataCell(Text('${b.fours}/${b.sixes}')),
                      DataCell(Text(b.strikeRate.toStringAsFixed(0))),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 14),
        const SectionHeader(title: 'BOWLING'),
        const SizedBox(height: 6),
        Card(
          child: DataTable(
            columnSpacing: 16,
            headingRowHeight: 36,
            columns: const [
              DataColumn(label: Text('Bowler')),
              DataColumn(label: Text('O'), numeric: true),
              DataColumn(label: Text('R'), numeric: true),
              DataColumn(label: Text('W'), numeric: true),
              DataColumn(label: Text('ECON'), numeric: true),
            ],
            rows: bowlers
                .map(
                  (bw) => DataRow(
                    cells: [
                      DataCell(
                        Text(
                          bw.playerName,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      DataCell(Text(bw.oversFormatted)),
                      DataCell(Text('${bw.runsConceded}')),
                      DataCell(
                        Text(
                          '${bw.wickets}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: CMTheme.green,
                          ),
                        ),
                      ),
                      DataCell(Text(bw.economy.toStringAsFixed(1))),
                    ],
                  ),
                )
                .toList(),
          ),
        ),
        if (innings.fallOfWickets.isNotEmpty) ...[
          const SizedBox(height: 14),
          const SectionHeader(title: 'FALL OF WICKETS'),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: innings.fallOfWickets
                .map(
                  (f) => Chip(
                    label: Text(
                      '${f.wicketNumber}-${f.scoreAtFall} (${f.batterName}, ${f.oversText})',
                      style: const TextStyle(fontSize: 11),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ],
    );
  }
}
