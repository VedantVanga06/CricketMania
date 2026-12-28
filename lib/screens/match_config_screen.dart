import 'dart:math';

import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../services/game_store.dart';
import '../widgets/sport_art.dart';
import 'gameplay_screen.dart';
import 'team_select_screen.dart';

/// Pre-match sports broadcast VS showcase with team crests, jersey previews,
/// illustrated stadium preview cards, expandable advanced settings, and quick play.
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
  bool _showAdvanced = false;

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

  void _launchMatch() {
    widget.store.audio.tap();
    final isQuick = widget.mode == GameMode.quickMatch;
    final isSuper = widget.mode == GameMode.superOver;
    final isEndless = widget.mode == GameMode.endlessBatting;
    final isPractice = widget.mode == GameMode.practice;
    final config = MatchConfig(
      matchId:
          'm_${DateTime.now().millisecondsSinceEpoch}_${Random().nextInt(999)}',
      mode: widget.mode,
      playerTeam: playerTeam,
      opponentTeam: opponentTeam,
      maxOvers: isSuper ? 1 : (isEndless || isPractice ? 99 : overs),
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
        builder: (_) => GameplayScreen(store: widget.store, config: config),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isQuick = widget.mode == GameMode.quickMatch;
    final isSuper = widget.mode == GameMode.superOver;
    final isPractice = widget.mode == GameMode.practice;

    return Scaffold(
      backgroundColor: CMTheme.bg,
      appBar: AppBar(
        title: Text(
          widget.mode.label.toUpperCase(),
          style: CMTheme.displayStyle(size: 20),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            // Dramatic VS Broadcast Banner with crests & jerseys
            Container(
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                gradient: LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [
                    Color(playerTeam.primaryColorHex).withValues(alpha: 0.35),
                    CMTheme.surface,
                    Color(opponentTeam.primaryColorHex).withValues(alpha: 0.35),
                  ],
                ),
                border: Border.all(color: CMTheme.border, width: 1.4),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TeamPickerColumn(
                      team: playerTeam,
                      label: 'YOU',
                      onTap: () async {
                        final picked = await Navigator.push<TeamData>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TeamSelectScreen(
                              title: 'Pick Your Team',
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
                    ),
                  ),
                  Column(
                    children: [
                      Text(
                        'VS',
                        style: CMTheme.displayStyle(
                          size: 26,
                          color: CMTheme.gold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        isSuper ? '1 OV' : (isQuick ? '$overs OV' : 'TAP TEAM'),
                        style: const TextStyle(
                          fontSize: 10,
                          color: CMTheme.textMuted,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: _TeamPickerColumn(
                      team: opponentTeam,
                      label: 'RIVAL',
                      onTap: () async {
                        final picked = await Navigator.push<TeamData>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TeamSelectScreen(
                              title: 'Pick Rival',
                              selectedTeamId: opponentTeam.id,
                              excludeTeamId: playerTeam.id,
                            ),
                          ),
                        );
                        if (picked != null && mounted) {
                          setState(() => opponentTeam = picked);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            // Illustrated Stadium Selector
            const Text(
              'STADIUM',
              style: TextStyle(
                fontSize: 12,
                color: CMTheme.gold,
                fontWeight: FontWeight.w900,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 106,
              child: Row(
                children: StadiumTheme.values.map((s) {
                  final sel = stadium == s;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(
                        right: s == StadiumTheme.values.last ? 0 : 8,
                      ),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          widget.store.audio.tap();
                          setState(() => stadium = s);
                        },
                        child: Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: sel ? CMTheme.orange : CMTheme.border,
                              width: sel ? 2.4 : 1.0,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              Image.asset(
                                stadiumAssetPath(s),
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    Container(color: CMTheme.surface),
                              ),
                              Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x11070D19),
                                      Color(0xE0070D19),
                                    ],
                                  ),
                                ),
                              ),
                              if (sel)
                                const Positioned(
                                  top: 6,
                                  right: 6,
                                  child: Icon(
                                    Icons.check_circle_rounded,
                                    color: CMTheme.orange,
                                    size: 18,
                                  ),
                                ),
                              Positioned(
                                left: 6,
                                right: 6,
                                bottom: 7,
                                child: Text(
                                  s.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 16),

            // Core quick selectors
            if (isQuick) ...[
              _LabeledChips(
                label: 'OVERS',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [1, 2, 5, 10, 20].map((o) {
                    return ChoiceChip(
                      label: Text('$o OV'),
                      selected: overs == o,
                      onSelected: (_) => setState(() => overs = o),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
            ],

            _LabeledChips(
              label: 'DIFFICULTY',
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: Difficulty.values.map((d) {
                  return ChoiceChip(
                    label: Text(d.label),
                    selected: difficulty == d,
                    onSelected: (_) => setState(() => difficulty = d),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),

            // Expandable Advanced Match Settings
            Theme(
              data: Theme.of(context)
                  .copyWith(dividerColor: Colors.transparent),
              child: Material(
                color: CMTheme.surface,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: const BorderSide(color: CMTheme.border),
                ),
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  initiallyExpanded: _showAdvanced,
                  onExpansionChanged: (v) => setState(() => _showAdvanced = v),
                  title: const Text(
                    'ADVANCED CONDITIONS',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                      color: CMTheme.textMuted,
                      letterSpacing: 1.0,
                    ),
                  ),
                  childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                  children: [
                    if (isQuick) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Batting Only'),
                              selected: format == MatchFormat.battingOnly,
                              onSelected: (_) => setState(
                                () => format = MatchFormat.battingOnly,
                              ),
                            ),
                            ChoiceChip(
                              label: const Text('Full Match'),
                              selected: format == MatchFormat.fullMatch,
                              onSelected: (_) => setState(
                                () => format = MatchFormat.fullMatch,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    if (isQuick || isSuper) ...[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Wrap(
                          spacing: 8,
                          children: [
                            ChoiceChip(
                              label: const Text('Bat First'),
                              selected: playerBatsFirst,
                              onSelected: (_) =>
                                  setState(() => playerBatsFirst = true),
                            ),
                            ChoiceChip(
                              label: const Text('Chase Target'),
                              selected: !playerBatsFirst,
                              onSelected: (_) =>
                                  setState(() => playerBatsFirst = false),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: PitchType.values.map((p) {
                          return ChoiceChip(
                            label: Text(p.label),
                            selected: pitch == p,
                            onSelected: (_) => setState(() => pitch = p),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        pitch.hint,
                        style: const TextStyle(
                          fontSize: 12,
                          color: CMTheme.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 22),
            SportPlayButton(
              label: isPractice ? 'START PRACTICE' : 'START MATCH',
              icon: Icons.play_arrow_rounded,
              height: 58,
              onPressed: _launchMatch,
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamPickerColumn extends StatelessWidget {
  final TeamData team;
  final String label;
  final VoidCallback onTap;

  const _TeamPickerColumn({
    required this.team,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TeamCrest(team: team, size: 46),
                const SizedBox(width: 4),
                JerseyPreview(
                  primary: Color(team.primaryColorHex),
                  secondary: Color(team.accentColorHex),
                  code: team.code,
                  size: 46,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              team.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
                color: Colors.white,
              ),
            ),
            Text(
              '$label • TAP TO SWAP',
              style: const TextStyle(
                fontSize: 9,
                color: CMTheme.gold,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LabeledChips extends StatelessWidget {
  final String label;
  final Widget child;

  const _LabeledChips({required this.label, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: CMTheme.gold,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 7),
        child,
      ],
    );
  }
}
