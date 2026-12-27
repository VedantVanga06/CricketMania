import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../services/game_store.dart';
import 'gameplay_screen.dart';

class PassAndPlayScreen extends StatefulWidget {
  final GameStore store;

  const PassAndPlayScreen({super.key, required this.store});

  @override
  State<PassAndPlayScreen> createState() => _PassAndPlayScreenState();
}

class _PassAndPlayScreenState extends State<PassAndPlayScreen> {
  final _p1Ctrl = TextEditingController(text: 'Player 1');
  final _p2Ctrl = TextEditingController(text: 'Player 2');
  int _overs = 1;
  bool _isSuperOver = false;
  Difficulty _difficulty = Difficulty.pro;

  @override
  void dispose() {
    _p1Ctrl.dispose();
    _p2Ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Local Pass & Play')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '2 Friends • Same Phone',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Player 1 bats first, then pass the phone to Player 2 to chase the target under identical conditions.',
                      style: TextStyle(fontSize: 12, color: CMTheme.textMuted),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _p1Ctrl,
                      decoration: const InputDecoration(
                        labelText: 'Player 1 Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _p2Ctrl,
                      decoration: const InputDecoration(
                        labelText: 'Player 2 Name',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Super Over Mode (6 balls, 2 wkts)'),
                      value: _isSuperOver,
                      onChanged: (v) => setState(() => _isSuperOver = v),
                    ),
                    if (!_isSuperOver) ...[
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
                    ],
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: Difficulty.values
                          .map(
                            (d) => ChoiceChip(
                              label: Text(d.label),
                              selected: _difficulty == d,
                              onSelected: (_) =>
                                  setState(() => _difficulty = d),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.group),
                        label: const Text('START DUEL'),
                        onPressed: () {
                          widget.store.audio.tap();
                          final p1 = _p1Ctrl.text.trim().isEmpty
                              ? 'Player 1'
                              : _p1Ctrl.text.trim();
                          final p2 = _p2Ctrl.text.trim().isEmpty
                              ? 'Player 2'
                              : _p2Ctrl.text.trim();
                          final cfg = MatchConfig(
                            matchId:
                                'pp_${DateTime.now().millisecondsSinceEpoch}',
                            mode: GameMode.passAndPlay,
                            playerTeam: TeamsData.all[0],
                            opponentTeam: TeamsData.all[1],
                            maxOvers: _isSuperOver ? 1 : _overs,
                            maxWickets: _isSuperOver ? 2 : 10,
                            difficulty: _difficulty,
                            format: MatchFormat.battingOnly,
                            stadium:
                                widget.store.snapshot.settings.preferredStadium,
                            seed: DateTime.now().millisecondsSinceEpoch,
                            playerOneName: p1,
                            playerTwoName: p2,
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
            ),
          ],
        ),
      ),
    );
  }
}
