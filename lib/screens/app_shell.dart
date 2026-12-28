import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../services/game_store.dart';
import 'career_screen.dart';
import 'cosmetics_screen.dart';
import 'main_menu_screen.dart';
import 'mode_select_screen.dart';

/// V3 Stadium Edition — minimal 4-destination navigation shell:
/// Lobby · Play · Career · Locker.
/// (Profile, Records, Medals & Settings live cleanly in the Player Identity sheet.)
class AppShell extends StatefulWidget {
  final GameStore store;
  final int initialIndex;

  const AppShell({super.key, required this.store, this.initialIndex = 0});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  late int _index;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, 3);
  }

  void _selectTab(int i) {
    final safe = i.clamp(0, 3);
    if (_index == safe) return;
    widget.store.audio.tap();
    setState(() => _index = safe);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      MainMenuScreen(store: widget.store, onSwitchTab: _selectTab),
      ModeSelectScreen(store: widget.store, embedded: true),
      CareerScreen(store: widget.store, embedded: true),
      CosmeticsScreen(store: widget.store, embedded: true),
    ];

    return Scaffold(
      backgroundColor: CMTheme.bg,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: CMTheme.bg,
          border: Border(top: BorderSide(color: CMTheme.divider, width: 1)),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 60,
            child: Row(
              children: [
                _NavTab(
                  icon: Icons.stadium_outlined,
                  activeIcon: Icons.stadium_rounded,
                  label: 'Lobby',
                  active: _index == 0,
                  onTap: () => _selectTab(0),
                ),
                _NavTab(
                  icon: Icons.sports_cricket_outlined,
                  activeIcon: Icons.sports_cricket_rounded,
                  label: 'Play',
                  active: _index == 1,
                  onTap: () => _selectTab(1),
                ),
                _NavTab(
                  icon: Icons.trending_up_rounded,
                  activeIcon: Icons.trending_up_rounded,
                  label: 'Career',
                  active: _index == 2,
                  onTap: () => _selectTab(2),
                ),
                _NavTab(
                  icon: Icons.checkroom_outlined,
                  activeIcon: Icons.checkroom_rounded,
                  label: 'Locker',
                  active: _index == 3,
                  onTap: () => _selectTab(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavTab extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavTab({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? CMTheme.lime : CMTheme.sage;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              height: 2.5,
              width: active ? 24 : 0,
              margin: const EdgeInsets.only(bottom: 7),
              color: CMTheme.lime,
            ),
            Icon(active ? activeIcon : icon, color: color, size: 21),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontFamily: CMTheme.bodyFont,
                color: color,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
