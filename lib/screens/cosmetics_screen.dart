import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../core/data/cosmetics_data.dart';
import '../core/enums.dart';
import '../core/models.dart';
import '../services/game_store.dart';
import '../widgets/sport_art.dart';

/// V3 Stadium Edition Equipment Showroom Locker.
/// Features a single large stage preview at top + compact category selector strip below
/// instead of huge repetitive cosmetic cards.
class CosmeticsScreen extends StatefulWidget {
  final GameStore store;
  final bool embedded;

  const CosmeticsScreen({
    super.key,
    required this.store,
    this.embedded = false,
  });

  @override
  State<CosmeticsScreen> createState() => _CosmeticsScreenState();
}

class _CosmeticsScreenState extends State<CosmeticsScreen> {
  CosmeticType _category = CosmeticType.bat;
  String? _selectedId;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.store,
      builder: (context, _) {
        final store = widget.store;
        final xp = store.snapshot.career.xp;
        final items = CosmeticsData.all
            .where((c) => c.type == _category)
            .toList();
        final activeId = switch (_category) {
          CosmeticType.bat => store.snapshot.equippedBatId,
          CosmeticType.jersey => store.snapshot.equippedJerseyId,
          CosmeticType.stadium =>
            StadiumTheme
                .values[store.snapshot.settings.preferredStadium.index]
                .name,
        };

        final focused = items.firstWhere(
          (i) => i.id == _selectedId,
          orElse: () => items.firstWhere(
            (i) => i.id == activeId,
            orElse: () => items.first,
          ),
        );

        final unlocked = xp >= focused.requiredXp;
        final equipped = switch (_category) {
          CosmeticType.bat => store.snapshot.equippedBatId == focused.id,
          CosmeticType.jersey => store.snapshot.equippedJerseyId == focused.id,
          CosmeticType.stadium =>
            stadiumThemeFromId(focused.id) ==
                store.snapshot.settings.preferredStadium,
        };

        return Scaffold(
          backgroundColor: CMTheme.bg,
          appBar: AppBar(
            automaticallyImplyLeading: !widget.embedded,
            title: Text('LOCKER', style: CMTheme.displayStyle(size: 26)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: Text(
                    '$xp XP',
                    style: CMTheme.displayStyle(size: 16, color: CMTheme.gold),
                  ),
                ),
              ),
            ],
          ),
          body: SafeArea(
            child: Column(
              children: [
                // Compact underline-style category switcher
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _CategoryTab(
                          label: 'Bats',
                          active: _category == CosmeticType.bat,
                          onTap: () => setState(() {
                            _category = CosmeticType.bat;
                            _selectedId = null;
                          }),
                        ),
                        const SizedBox(width: 20),
                        _CategoryTab(
                          label: 'Jerseys',
                          active: _category == CosmeticType.jersey,
                          onTap: () => setState(() {
                            _category = CosmeticType.jersey;
                            _selectedId = null;
                          }),
                        ),
                        const SizedBox(width: 20),
                        _CategoryTab(
                          label: 'Stadiums',
                          active: _category == CosmeticType.stadium,
                          onTap: () => setState(() {
                            _category = CosmeticType.stadium;
                            _selectedId = null;
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
                const Divider(),

                // Large Selected-Item Showroom Stage
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                    child: Column(
                      children: [
                        Expanded(
                          child: DecoratedBox(
                            decoration: const BoxDecoration(
                              gradient: RadialGradient(
                                radius: 0.62,
                                colors: [Color(0xFF273A29), Color(0xFF101411)],
                              ),
                            ),
                            child: SizedBox.expand(
                              child: Center(
                                child: _buildHeroPreview(focused, store),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          focused.name,
                          style: CMTheme.displayStyle(size: 30),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          unlocked
                              ? focused.description
                              : 'Unlocks at ${focused.requiredXp} XP',
                          textAlign: TextAlign.center,
                          style: CMTheme.bodyStyle(
                            size: 13,
                            color: CMTheme.sage,
                          ),
                        ),
                        const SizedBox(height: 16),
                        SportPlayButton(
                          label: equipped
                              ? 'EQUIPPED'
                              : (unlocked
                                    ? 'EQUIP'
                                    : 'LOCKED • ${focused.requiredXp} XP'),
                          icon: equipped
                              ? Icons.check_rounded
                              : (unlocked
                                    ? Icons.checkroom_rounded
                                    : Icons.lock_outline_rounded),
                          colorStart: equipped
                              ? CMTheme.surfaceElevated
                              : (unlocked
                                    ? CMTheme.lime
                                    : CMTheme.surfaceElevated),
                          height: 48,
                          onPressed: () {
                            if (!unlocked || equipped) return;
                            store.audio.tap();
                            switch (_category) {
                              case CosmeticType.bat:
                                store.equipBat(focused.id);
                              case CosmeticType.jersey:
                                store.equipJersey(focused.id);
                              case CosmeticType.stadium:
                                final st = stadiumThemeFromId(focused.id);
                                if (st != null) {
                                  store.updateSettings(
                                    (s) => s.preferredStadium = st,
                                  );
                                }
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Compact Bottom Selection Strip
                const Divider(),
                Container(
                  height: 92,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    scrollDirection: Axis.horizontal,
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (_, idx) {
                      final item = items[idx];
                      final isSel = item.id == focused.id;
                      final itemUnlocked = xp >= item.requiredXp;
                      return InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () => setState(() => _selectedId = item.id),
                        child: Container(
                          width: 90,
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: isSel
                                ? CMTheme.surfaceElevated
                                : CMTheme.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSel ? CMTheme.lime : CMTheme.border,
                              width: isSel ? 1.6 : 1,
                            ),
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Opacity(
                                  opacity: itemUnlocked ? 1.0 : 0.38,
                                  child: _buildMiniThumb(item, store),
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                item.name.split(' ').first,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: CMTheme.bodyStyle(
                                  size: 10,
                                  color: isSel ? CMTheme.lime : CMTheme.chalk,
                                  weight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeroPreview(CosmeticItem item, GameStore store) {
    switch (item.type) {
      case CosmeticType.bat:
        return BatPreview(
          bladeColor: Color(item.primaryColorHex),
          gripColor: Color(item.secondaryColorHex),
          height: 220,
          tiltRadians: 0.24,
        );
      case CosmeticType.jersey:
        return JerseyPreview(
          primary: item.id == 'jersey_team'
              ? Color(store.favoriteTeam.primaryColorHex)
              : Color(item.primaryColorHex),
          secondary: item.id == 'jersey_team'
              ? Color(store.favoriteTeam.accentColorHex)
              : Color(item.secondaryColorHex),
          code: store.favoriteTeam.code,
          size: 180,
        );
      case CosmeticType.stadium:
        final st = stadiumThemeFromId(item.id) ?? StadiumTheme.nightStadium;
        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: 16 / 9,
            child: Image.asset(
              stadiumAssetPath(st),
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => Container(color: CMTheme.surface),
            ),
          ),
        );
    }
  }

  Widget _buildMiniThumb(CosmeticItem item, GameStore store) {
    switch (item.type) {
      case CosmeticType.bat:
        return BatPreview(
          bladeColor: Color(item.primaryColorHex),
          gripColor: Color(item.secondaryColorHex),
          height: 44,
        );
      case CosmeticType.jersey:
        return JerseyPreview(
          primary: item.id == 'jersey_team'
              ? Color(store.favoriteTeam.primaryColorHex)
              : Color(item.primaryColorHex),
          secondary: item.id == 'jersey_team'
              ? Color(store.favoriteTeam.accentColorHex)
              : Color(item.secondaryColorHex),
          code: '',
          size: 40,
        );
      case CosmeticType.stadium:
        final st = stadiumThemeFromId(item.id) ?? StadiumTheme.nightStadium;
        return ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: Image.asset(
            stadiumAssetPath(st),
            width: 64,
            height: 36,
            fit: BoxFit.cover,
          ),
        );
    }
  }

  StadiumTheme? stadiumThemeFromId(String id) => switch (id) {
    'stadium_day' => StadiumTheme.dayStadium,
    'stadium_night' => StadiumTheme.nightStadium,
    'stadium_local' => StadiumTheme.localGround,
    _ => null,
  };
}

class _CategoryTab extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _CategoryTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: CMTheme.displayStyle(
                size: 18,
                color: active ? CMTheme.lime : CMTheme.sage,
              ),
            ),
            const SizedBox(height: 5),
            Container(height: 2.5, width: active ? 28 : 0, color: CMTheme.lime),
          ],
        ),
      ),
    );
  }
}
