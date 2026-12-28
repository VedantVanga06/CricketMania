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

/// Compact one-screen V3 pre-match presentation with large VS crests & jerseys,
/// swipeable stadium preview PageView, compact selectors, collapsible advanced
/// conditions, and pinned solid-lime START MATCH CTA.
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
  late PageController _stadiumPageCtrl;
  int _stadiumIdx = 1;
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
    _stadiumIdx = widget.store.snapshot.settings.preferredStadium.index;
    _stadiumPageCtrl = PageController(
      initialPage: _stadiumIdx,
      viewportFraction: 0.90,
    );
    if (widget.mode == GameMode.superOver) {
      overs = 1;
    } else if (widget.mode == GameMode.endlessBatting ||
        widget.mode == GameMode.practice) {
      overs = 99;
    }
  }

  @override
  void dispose() {
    _stadiumPageCtrl.dispose();
    super.dispose();
  }

  void _launchMatch() {
    widget.store.audio.tap();
    final isQuick = widget.mode == GameMode.quickMatch;
    final isSuper = widget.mode == GameMode.superOver;
    final isEndless = widget.mode == GameMode.endlessBatting;
    final isPractice = widget.mode == GameMode.practice;
    final stadium = StadiumTheme.values[_stadiumIdx];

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
        title: Text(widget.mode.label, style: CMTheme.displayStyle(size: 24)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                children: [
                  // Large clean VS Matchup (crests + jerseys, zero noisy glow)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 14,
                      horizontal: 10,
                    ),
                    decoration: BoxDecoration(
                      color: CMTheme.surface,
                      borderRadius: BorderRadius.circular(CMTheme.radiusMd),
                      border: Border.all(color: CMTheme.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _TeamSlot(
                            team: playerTeam,
                            roleLabel: 'Your team',
                            onTap: () async {
                              final picked = await Navigator.push<TeamData>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TeamSelectScreen(
                                    title: 'Choose Your Team',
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
                                size: 24,
                                color: CMTheme.lime,
                              ),
                            ),
                            Text(
                              isSuper
                                  ? '1 ov'
                                  : (isQuick ? '$overs ov' : 'Match'),
                              style: CMTheme.bodyStyle(
                                size: 10,
                                color: CMTheme.sage,
                              ),
                            ),
                          ],
                        ),
                        Expanded(
                          child: _TeamSlot(
                            team: opponentTeam,
                            roleLabel: 'Opponent',
                            onTap: () async {
                              final picked = await Navigator.push<TeamData>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => TeamSelectScreen(
                                    title: 'Choose Opponent',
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
                  const SizedBox(height: 14),

                  // Swipeable Stadium Preview PageView
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('STADIUM', style: CMTheme.labelStyle(size: 10.5)),
                      Text(
                        'Swipe to switch',
                        style: CMTheme.bodyStyle(size: 11, color: CMTheme.sage),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  SizedBox(
                    height: 116,
                    child: PageView.builder(
                      controller: _stadiumPageCtrl,
                      itemCount: StadiumTheme.values.length,
                      onPageChanged: (i) => setState(() => _stadiumIdx = i),
                      itemBuilder: (_, i) {
                        final st = StadiumTheme.values[i];
                        final active = i == _stadiumIdx;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                Image.asset(
                                  stadiumAssetPath(st),
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) =>
                                      Container(color: CMTheme.surface),
                                ),
                                DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.transparent,
                                        CMTheme.bg.withValues(alpha: 0.84),
                                      ],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  left: 12,
                                  bottom: 10,
                                  child: Row(
                                    children: [
                                      if (active) ...[
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: const BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: CMTheme.lime,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Text(
                                        st.label,
                                        style: CMTheme.displayStyle(size: 19),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                  const SizedBox(height: 14),

                  // Compact Overs & Difficulty row
                  if (isQuick) ...[
                    Text('OVERS', style: CMTheme.labelStyle(size: 10.5)),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [1, 2, 5, 10, 20].map((o) {
                        return ChoiceChip(
                          label: Text('$o'),
                          selected: overs == o,
                          onSelected: (_) => setState(() => overs = o),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                  ],

                  Text('DIFFICULTY', style: CMTheme.labelStyle(size: 10.5)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: Difficulty.values.map((d) {
                      return ChoiceChip(
                        label: Text(d.label),
                        selected: difficulty == d,
                        onSelected: (_) => setState(() => difficulty = d),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),

                  // Collapsible Advanced Conditions
                  Material(
                    color: CMTheme.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(CMTheme.radiusMd),
                      side: const BorderSide(color: CMTheme.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Theme(
                      data: Theme.of(context)
                          .copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        dense: true,
                        title: Text(
                          'Advanced conditions',
                          style: CMTheme.bodyStyle(
                            size: 13,
                            weight: FontWeight.w600,
                            color: CMTheme.sage,
                          ),
                        ),
                        childrenPadding: const EdgeInsets.fromLTRB(
                          12,
                          0,
                          12,
                          12,
                        ),
                        children: [
                          if (isQuick) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Wrap(
                                spacing: 6,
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
                            const SizedBox(height: 8),
                          ],
                          if (isQuick || isSuper) ...[
                            Align(
                              alignment: Alignment.centerLeft,
                              child: Wrap(
                                spacing: 6,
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
                            const SizedBox(height: 8),
                          ],
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Wrap(
                              spacing: 6,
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
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            // Pinned bottom Start CTA
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
              decoration: const BoxDecoration(
                color: CMTheme.bg,
                border: Border(top: BorderSide(color: CMTheme.divider)),
              ),
              child: SportPlayButton(
                label: isPractice ? 'START PRACTICE' : 'START MATCH',
                icon: Icons.play_arrow_rounded,
                height: 52,
                onPressed: _launchMatch,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TeamSlot extends StatelessWidget {
  final TeamData team;
  final String roleLabel;
  final VoidCallback onTap;

  const _TeamSlot({
    required this.team,
    required this.roleLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TeamCrest(team: team, size: 44),
                const SizedBox(width: 4),
                JerseyPreview(
                  primary: Color(team.primaryColorHex),
                  secondary: Color(team.accentColorHex),
                  code: team.code,
                  size: 42,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              team.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: CMTheme.displayStyle(size: 16),
            ),
            Text(
              '$roleLabel • Tap to change',
              style: CMTheme.bodyStyle(size: 10, color: CMTheme.sage),
            ),
          ],
        ),
      ),
    );
  }
}
