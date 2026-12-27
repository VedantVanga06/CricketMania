import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../services/game_store.dart';
import 'credits_privacy_screen.dart';
import 'tutorial_screen.dart';

class SettingsScreen extends StatelessWidget {
  final GameStore store;

  const SettingsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final s = store.snapshot.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Sound Effects'),
                        subtitle: const Text(
                          'Bat cracks, stumps, boundaries & crowd',
                        ),
                        value: s.sfxEnabled,
                        onChanged: (v) =>
                            store.updateSettings((st) => st.sfxEnabled = v),
                      ),
                      SwitchListTile(
                        title: const Text('Stadium Ambience'),
                        subtitle: const Text(
                          'Soft crowd hum during live matches',
                        ),
                        value: s.ambienceEnabled,
                        onChanged: (v) => store.updateSettings(
                          (st) => st.ambienceEnabled = v,
                        ),
                      ),
                      SwitchListTile(
                        title: const Text('Haptic Feedback'),
                        subtitle: const Text(
                          'Vibration on hits, sixes & wickets',
                        ),
                        value: s.hapticsEnabled,
                        onChanged: (v) =>
                            store.updateSettings((st) => st.hapticsEnabled = v),
                      ),
                      SwitchListTile(
                        title: const Text('Reduced Motion'),
                        subtitle: const Text(
                          'Disables screen shake & reduces particles',
                        ),
                        value: s.reducedMotion,
                        onChanged: (v) =>
                            store.updateSettings((st) => st.reducedMotion = v),
                      ),
                      SwitchListTile(
                        title: const Text('Left-Handed Controls'),
                        subtitle: const Text('Flips batting shot button order'),
                        value: s.leftHandedControls,
                        onChanged: (v) => store.updateSettings(
                          (st) => st.leftHandedControls = v,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Default Difficulty',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: Difficulty.values
                              .map(
                                (d) => ChoiceChip(
                                  label: Text(d.label),
                                  selected: s.defaultDifficulty == d,
                                  onSelected: (_) => store.updateSettings(
                                    (st) => st.defaultDifficulty = d,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Preferred Stadium',
                          style: TextStyle(fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          children: StadiumTheme.values
                              .map(
                                (st) => ChoiceChip(
                                  label: Text(st.label),
                                  selected: s.preferredStadium == st,
                                  onSelected: (_) => store.updateSettings(
                                    (cfg) => cfg.preferredStadium = st,
                                  ),
                                ),
                              )
                              .toList(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.school, color: CMTheme.cyan),
                        title: const Text('Interactive Tutorial'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => TutorialScreen(store: store),
                          ),
                        ),
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.privacy_tip_outlined,
                          color: CMTheme.green,
                        ),
                        title: const Text('Credits & Privacy'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const CreditsPrivacyScreen(),
                          ),
                        ),
                      ),
                      ListTile(
                        leading: const Icon(
                          Icons.delete_forever,
                          color: CMTheme.red,
                        ),
                        title: const Text(
                          'Reset All Progress',
                          style: TextStyle(color: CMTheme.red),
                        ),
                        onTap: () => _confirmReset(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _confirmReset(BuildContext context) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: CMTheme.surface,
        title: const Text('Reset All Progress?'),
        content: const Text(
          'This will permanently erase your career XP, stats, achievements, tournament progress, and profiles on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('CANCEL'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: CMTheme.red),
            onPressed: () async {
              await store.resetAllProgress();
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: const Text('RESET'),
          ),
        ],
      ),
    );
  }
}
