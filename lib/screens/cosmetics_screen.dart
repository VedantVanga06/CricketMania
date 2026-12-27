import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/cosmetics_data.dart';
import '../core/enums.dart';
import '../services/game_store.dart';
import '../widgets/cm_widgets.dart';
import '../widgets/sport_art.dart';

/// Visual Locker screen showcasing illustrated cricket bats, jerseys, and stadium themes.
class CosmeticsScreen extends StatelessWidget {
  final GameStore store;
  final bool embedded;

  const CosmeticsScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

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
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            automaticallyImplyLeading: !embedded,
            title: Text('LOCKER', style: CMTheme.displayStyle(size: 22)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: CMTheme.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: CMTheme.gold.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Text(
                      '$xp XP',
                      style: const TextStyle(
                        color: CMTheme.gold,
                        fontWeight: FontWeight.w900,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 24),
              children: [
                const SectionHeader(title: 'BATS'),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.92,
                  ),
                  itemCount: bats.length,
                  itemBuilder: (_, idx) {
                    final b = bats[idx];
                    final unlocked = xp >= b.requiredXp;
                    final equipped = store.snapshot.equippedBatId == b.id;
                    return _GearTile(
                      title: b.name,
                      unlockLabel: unlocked
                          ? b.description
                          : '${b.requiredXp} XP',
                      unlocked: unlocked,
                      equipped: equipped,
                      preview: BatPreview(
                        bladeColor: Color(b.primaryColorHex),
                        gripColor: Color(b.secondaryColorHex),
                        height: 82,
                      ),
                      onEquip: () => store.equipBat(b.id),
                    );
                  },
                ),
                const SizedBox(height: 18),
                const SectionHeader(title: 'JERSEYS'),
                const SizedBox(height: 8),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 0.92,
                  ),
                  itemCount: jerseys.length,
                  itemBuilder: (_, idx) {
                    final j = jerseys[idx];
                    final unlocked = xp >= j.requiredXp;
                    final equipped = store.snapshot.equippedJerseyId == j.id;
                    return _GearTile(
                      title: j.name,
                      unlockLabel: unlocked
                          ? j.description
                          : '${j.requiredXp} XP',
                      unlocked: unlocked,
                      equipped: equipped,
                      preview: JerseyPreview(
                        primary: j.id == 'jersey_team'
                            ? Color(store.favoriteTeam.primaryColorHex)
                            : Color(j.primaryColorHex),
                        secondary: j.id == 'jersey_team'
                            ? Color(store.favoriteTeam.accentColorHex)
                            : Color(j.secondaryColorHex),
                        code: store.favoriteTeam.code,
                        size: 76,
                      ),
                      onEquip: () => store.equipJersey(j.id),
                    );
                  },
                ),
                const SizedBox(height: 18),
                const SectionHeader(title: 'STADIUMS'),
                const SizedBox(height: 8),
                Row(
                  children: StadiumTheme.values.map((s) {
                    final sel = store.snapshot.settings.preferredStadium == s;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: s == StadiumTheme.values.last ? 0 : 8,
                        ),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => store.updateSettings(
                            (st) => st.preferredStadium = s,
                          ),
                          child: Container(
                            height: 98,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: sel ? CMTheme.green : CMTheme.border,
                                width: sel ? 2.2 : 1,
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
                                      color: CMTheme.green,
                                      size: 18,
                                    ),
                                  ),
                                Positioned(
                                  left: 6,
                                  right: 6,
                                  bottom: 6,
                                  child: Text(
                                    s.label,
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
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
              ],
            ),
          ),
        );
      },
    );
  }
}

class _GearTile extends StatelessWidget {
  final String title;
  final String unlockLabel;
  final bool unlocked;
  final bool equipped;
  final Widget preview;
  final VoidCallback onEquip;

  const _GearTile({
    required this.title,
    required this.unlockLabel,
    required this.unlocked,
    required this.equipped,
    required this.preview,
    required this.onEquip,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: unlocked && !equipped ? onEquip : null,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: CMTheme.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: equipped
                ? CMTheme.green
                : (unlocked
                      ? CMTheme.border
                      : CMTheme.border.withValues(alpha: 0.5)),
            width: equipped ? 2.0 : 1.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Opacity(opacity: unlocked ? 1.0 : 0.4, child: preview),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13),
            ),
            const SizedBox(height: 4),
            if (equipped)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 3,
                ),
                decoration: BoxDecoration(
                  color: CMTheme.green,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'EQUIPPED',
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF042114),
                  ),
                ),
              )
            else if (unlocked)
              const Text(
                'TAP TO EQUIP',
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: CMTheme.orange,
                ),
              )
            else
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.lock_rounded,
                    size: 12,
                    color: CMTheme.textMuted,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      unlockLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: CMTheme.textMuted,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
