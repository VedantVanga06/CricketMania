import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';

class ProfilesScreen extends StatefulWidget {
  final GameStore store;

  const ProfilesScreen({super.key, required this.store});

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
          backgroundColor: CMTheme.surface,
          title: const Text('New Local Profile'),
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
        final profiles = widget.store.snapshot.profiles;
        final activeId = widget.store.snapshot.activeProfileId;

        return Scaffold(
          appBar: AppBar(title: const Text('Local Profiles')),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: CMTheme.orange,
            foregroundColor: Colors.white,
            onPressed: _showAddDialog,
            icon: const Icon(Icons.person_add),
            label: const Text('Add Profile'),
          ),
          body: SafeArea(
            child: ListView.separated(
              padding: const EdgeInsets.all(14),
              itemCount: profiles.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, i) {
                final p = profiles[i];
                final active = p.id == activeId;
                return Card(
                  child: ListTile(
                    leading: TeamBadge(
                      team: TeamsData.byId(p.favoriteTeamId),
                      size: 42,
                    ),
                    title: Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                    subtitle: Text(
                      '${p.matchesPlayed} matches • ${p.wins} wins',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (active)
                          const Icon(Icons.check_circle, color: CMTheme.green)
                        else
                          TextButton(
                            onPressed: () => widget.store.switchProfile(p.id),
                            child: const Text('SELECT'),
                          ),
                        if (profiles.length > 1)
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: CMTheme.red,
                            ),
                            onPressed: () => widget.store.deleteProfile(p.id),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }
}
