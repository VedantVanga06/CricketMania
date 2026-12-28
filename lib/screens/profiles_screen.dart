import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/achievements_data.dart';
import '../core/data/teams_data.dart';
import '../core/enums.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import '../widgets/sport_art.dart';
import 'achievements_screen.dart';
import 'settings_screen.dart';
import 'stats_records_screen.dart';

class ProfilesScreen extends StatefulWidget {
  final GameStore store;
  final bool embedded;

  const ProfilesScreen({super.key, required this.store, this.embedded = false});

  @override
  State<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends State<ProfilesScreen> {
  void _showAddDialog() {
    final nameCtrl = TextEditingController();
    var teamId = TeamsData.all.first.id;
    showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: Text('NEW PROFILE', style: CMTheme.displayStyle(size: 20)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Player Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: teamId,
                dropdownColor: CMTheme.surface,
                decoration: const InputDecoration(
                  labelText: 'Favorite Team',
                  border: OutlineInputBorder(),
                ),
                items: TeamsData.all
                    .map(
                      (t) => DropdownMenuItem(value: t.id, child: Text(t.name)),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDlg(() => teamId = v);
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('CANCEL'),
            ),
            ElevatedButton(
              onPressed: () async {
                await widget.store.addProfile(nameCtrl.text, teamId);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('CREATE'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final active = store.activeProfile;
        final stats = store.snapshot.stats;
        final profiles = store.snapshot.profiles;

        return Scaffold(
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            automaticallyImplyLeading: !widget.embedded,
            title: Text('PROFILE', style: CMTheme.displayStyle(size: 22)),
            actions: [
              IconButton(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SettingsScreen(store: store),
                  ),
                ),
                icon: const Icon(Icons.settings_rounded),
                tooltip: 'Settings',
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              children: [
                // Active Player Showcase
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF172746), Color(0xFF0E182D)],
                    ),
                    border: Border.all(
                      color: CMTheme.cyan.withValues(alpha: 0.45),
                    ),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          TeamCrest(team: store.favoriteTeam, size: 54),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  active.name,
                                  style: CMTheme.displayStyle(size: 22),
                                ),
                                Text(
                                  '${store.favoriteTeam.name} • ${store.snapshot.career.rank.label}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: CMTheme.gold,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: StatPill(
                              label: 'MATCHES',
                              value: '${stats.totalMatches}',
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: StatPill(
                              label: 'RUNS',
                              value: '${stats.totalRuns}',
                              color: CMTheme.green,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: StatPill(
                              label: 'SIXES',
                              value: '${stats.totalSixes}',
                              color: CMTheme.gold,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: StatPill(
                              label: 'STREAK',
                              value: '${stats.currentWinStreak}',
                              color: CMTheme.orange,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // Quick Trophy & Records Buttons
                Row(
                  children: [
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AchievementsScreen(store: store),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: CMTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: CMTheme.gold.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Row(
                            children: [
                              const AchievementMedal(
                                unlocked: true,
                                icon: Icons.star_rounded,
                                size: 32,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'MEDALS',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      '${store.snapshot.unlockedAchievements.length}/${AchievementsData.all.length}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: CMTheme.gold,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => StatsRecordsScreen(store: store),
                          ),
                        ),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: CMTheme.surface,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: CMTheme.cyan.withValues(alpha: 0.4),
                            ),
                          ),
                          child: const Row(
                            children: [
                              Icon(
                                Icons.leaderboard_rounded,
                                color: CMTheme.cyan,
                                size: 30,
                              ),
                              SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'RECORDS',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      'All-time bests',
                                      style: TextStyle(
                                        fontSize: 11,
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
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                SectionHeader(
                  title: 'PLAYER PROFILES',
                  trailing: TextButton.icon(
                    onPressed: _showAddDialog,
                    icon: const Icon(Icons.person_add_rounded, size: 18),
                    label: const Text('NEW'),
                  ),
                ),
                const SizedBox(height: 6),
                ...profiles.map((p) {
                  final isCurrent = p.id == store.snapshot.activeProfileId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      decoration: BoxDecoration(
                        color: CMTheme.surface,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isCurrent ? CMTheme.green : CMTheme.border,
                        ),
                      ),
                      child: ListTile(
                        leading: TeamCrest(
                          team: TeamsData.byId(p.favoriteTeamId),
                          size: 38,
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          '${p.matchesPlayed} played • ${p.wins} wins',
                          style: const TextStyle(
                            fontSize: 12,
                            color: CMTheme.textMuted,
                          ),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (isCurrent)
                              const Icon(
                                Icons.check_circle_rounded,
                                color: CMTheme.green,
                              )
                            else
                              TextButton(
                                onPressed: () => store.switchProfile(p.id),
                                child: const Text('USE'),
                              ),
                            if (profiles.length > 1)
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: CMTheme.red,
                                ),
                                onPressed: () => store.deleteProfile(p.id),
                              ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }
}
