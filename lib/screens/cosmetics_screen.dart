import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/cosmetics_data.dart';
import '../core/enums.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';

class CosmeticsScreen extends StatelessWidget {
  final GameStore store;

  const CosmeticsScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final xp = store.snapshot.career.xp;
        final bats = CosmeticsData.all
            .where((c) => c.type == CosmeticType.bat)
            .toList();
        final jerseys = CosmeticsData.all
            .where((c) => c.type == CosmeticType.jersey)
            .toList();

        return Scaffold(
          appBar: AppBar(title: const Text('Unlockable Cosmetics')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                Text(
                  'Your XP: $xp',
                  style: const TextStyle(
                    color: CMTheme.gold,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                const SectionHeader(title: 'CRICKET BATS'),
                const SizedBox(height: 8),
                ...bats.map((b) {
                  final unlocked = xp >= b.requiredXp;
                  final equipped = store.snapshot.equippedBatId == b.id;
                  return Card(
                    child: ListTile(
                      leading: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: Color(b.primaryColorHex),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: Color(b.secondaryColorHex),
                            width: 2,
                          ),
                        ),
                      ),
                      title: Text(
                        b.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        unlocked
                            ? b.description
                            : 'Unlocks at ${b.requiredXp} XP',
                      ),
                      trailing: equipped
                          ? const Chip(
                              label: Text(
                                'EQUIPPED',
                                style: TextStyle(fontSize: 10),
                              ),
                            )
                          : (unlocked
                                ? TextButton(
                                    onPressed: () => store.equipBat(b.id),
                                    child: const Text('EQUIP'),
                                  )
                                : const Icon(
                                    Icons.lock,
                                    color: CMTheme.textMuted,
                                  )),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                const SectionHeader(title: 'JERSEYS'),
                const SizedBox(height: 8),
                ...jerseys.map((j) {
                  final unlocked = xp >= j.requiredXp;
                  final equipped = store.snapshot.equippedJerseyId == j.id;
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: Color(j.primaryColorHex),
                        child: Icon(
                          Icons.checkroom,
                          color: Color(j.secondaryColorHex),
                          size: 20,
                        ),
                      ),
                      title: Text(
                        j.name,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        unlocked
                            ? j.description
                            : 'Unlocks at ${j.requiredXp} XP',
                      ),
                      trailing: equipped
                          ? const Chip(
                              label: Text(
                                'EQUIPPED',
                                style: TextStyle(fontSize: 10),
                              ),
                            )
                          : (unlocked
                                ? TextButton(
                                    onPressed: () => store.equipJersey(j.id),
                                    child: const Text('EQUIP'),
                                  )
                                : const Icon(
                                    Icons.lock,
                                    color: CMTheme.textMuted,
                                  )),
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
