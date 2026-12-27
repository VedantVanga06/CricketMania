import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/teams_data.dart';
import '../core/models.dart';
import '../widgets/cm_widgets.dart';

class TeamSelectScreen extends StatelessWidget {
  final String title;
  final String selectedTeamId;
  final String? excludeTeamId;

  const TeamSelectScreen({
    super.key,
    required this.title,
    required this.selectedTeamId,
    this.excludeTeamId,
  });

  @override
  Widget build(BuildContext context) {
    final teams = TeamsData.all
        .where((t) => excludeTeamId == null || t.id != excludeTeamId)
        .toList();

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: SafeArea(
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: teams.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, idx) {
            final TeamData t = teams[idx];
            final selected = t.id == selectedTeamId;
            return InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: () => Navigator.pop(context, t),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: selected ? CMTheme.surfaceLight : CMTheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: selected ? CMTheme.orange : CMTheme.border,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Row(
                  children: [
                    TeamBadge(team: t, size: 48),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                              color: CMTheme.textPrimary,
                            ),
                          ),
                          Text(
                            '${t.city} • Avg ${t.averageRating.toStringAsFixed(0)} • "${t.motto}"',
                            style: const TextStyle(
                              fontSize: 12,
                              color: CMTheme.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (selected)
                      const Icon(Icons.check_circle, color: CMTheme.orange),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
