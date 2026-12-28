import 'package:flutter/material.dart';

import '../app/theme.dart';

class CreditsPrivacyScreen extends StatelessWidget {
  const CreditsPrivacyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Credits & Privacy')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: const [
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CricketMania v2.0.0',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: CMTheme.gold,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Built by VedantVanga06 using Flutter and the Flame 2D game engine.',
                      style: TextStyle(color: CMTheme.textMuted),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'All team names, crests, characters, stadium illustrations, sound effects, and graphics are original and created specifically for CricketMania.',
                      style: TextStyle(fontSize: 12, color: CMTheme.textMuted),
                    ),
                  ],
                ),
              ),
            ),
            SizedBox(height: 12),
            Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Privacy Guarantee',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: CMTheme.green,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '• 100% offline-first: no account, login, or server required.\n'
                      '• Zero advertisements, zero in-app purchases, zero trackers.\n'
                      '• Zero analytics, telemetry, location, camera, or microphone access.\n'
                      '• All match stats, profiles, career XP, and settings are stored strictly locally on your device using SharedPreferences.\n'
                      '• Sharing results uses Android\'s native share sheet only when you explicitly tap Share.',
                      style: TextStyle(
                        fontSize: 13,
                        color: CMTheme.textPrimary,
                        height: 1.5,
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
