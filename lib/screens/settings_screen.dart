import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/enums.dart';
import '../services/game_store.dart';
import 'credits_privacy_screen.dart';
import 'tutorial_screen.dart';

/// Compact V3 Stadium Edition Settings with grouped rows and subtle separators (zero nested cards!).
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
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            title: Text('SETTINGS', style: CMTheme.displayStyle(size: 24)),
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                Text('AUDIO & FEEL', style: CMTheme.labelStyle(size: 10.5)),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sound effects'),
                  subtitle: const Text(
                    'Bat contact, stumps, boundaries & crowd',
                  ),
                  value: s.sfxEnabled,
                  onChanged: (v) =>
                      store.updateSettings((st) => st.sfxEnabled = v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Stadium ambience'),
                  subtitle: const Text('Subtle crowd atmosphere during play'),
                  value: s.ambienceEnabled,
                  onChanged: (v) =>
                      store.updateSettings((st) => st.ambienceEnabled = v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Haptic feedback'),
                  subtitle: const Text('Vibration on contact, sixes & wickets'),
                  value: s.hapticsEnabled,
                  onChanged: (v) =>
                      store.updateSettings((st) => st.hapticsEnabled = v),
                ),
                const Divider(),
                const SizedBox(height: 18),

                Text(
                  'GAMEPLAY & ACCESSIBILITY',
                  style: CMTheme.labelStyle(size: 10.5),
                ),
                const SizedBox(height: 4),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Timing assist'),
                  subtitle: const Text(
                    'Shows subtle lime timing meter above crease',
                  ),
                  value: s.timingAssist,
                  onChanged: (v) =>
                      store.updateSettings((st) => st.timingAssist = v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Reduced motion'),
                  subtitle: const Text(
                    'Minimizes camera zoom, shake & particles',
                  ),
                  value: s.reducedMotion,
                  onChanged: (v) =>
                      store.updateSettings((st) => st.reducedMotion = v),
                ),
                const Divider(),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Left-handed controls'),
                  subtitle: const Text('Flips batting shot button order'),
                  value: s.leftHandedControls,
                  onChanged: (v) =>
                      store.updateSettings((st) => st.leftHandedControls = v),
                ),
                const Divider(),
                const SizedBox(height: 16),

                Text(
                  'DEFAULT DIFFICULTY',
                  style: CMTheme.labelStyle(size: 10.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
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
                const SizedBox(height: 16),

                Text(
                  'PREFERRED STADIUM',
                  style: CMTheme.labelStyle(size: 10.5),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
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
                const SizedBox(height: 20),

                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.school_outlined,
                    color: CMTheme.chalk,
                  ),
                  title: const Text('Interactive batting drill'),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: CMTheme.sage,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TutorialScreen(store: store),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.privacy_tip_outlined,
                    color: CMTheme.chalk,
                  ),
                  title: const Text('Credits & privacy'),
                  trailing: const Icon(
                    Icons.chevron_right_rounded,
                    color: CMTheme.sage,
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const CreditsPrivacyScreen(),
                    ),
                  ),
                ),
                const Divider(),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: CMTheme.wicket,
                  ),
                  title: Text(
                    'Reset all progress',
                    style: CMTheme.bodyStyle(
                      color: CMTheme.wicket,
                      weight: FontWeight.w600,
                    ),
                  ),
                  onTap: () => _confirmReset(context),
                ),
                const Divider(),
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
        title: Text('Reset progress?', style: CMTheme.displayStyle(size: 22)),
        content: const Text(
          'This permanently clears career XP, stats, medals, tournament progress, and profiles on this device.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: CMTheme.wicket,
              foregroundColor: CMTheme.chalk,
            ),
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
