import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../services/game_store.dart';
import 'career_screen.dart';
import 'cosmetics_screen.dart';
import 'main_menu_screen.dart';
import 'mode_select_screen.dart';
import 'profiles_screen.dart';

/// Custom 5-tab floating arcade bottom navigation shell:
/// Home · Play · Career · Locker · Profile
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
    _index = widget.initialIndex;
  }

  void _selectTab(int i) {
    if (_index == i) return;
    widget.store.audio.tap();
    setState(() => _index = i);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      MainMenuScreen(store: widget.store, onSwitchTab: _selectTab),
      ModeSelectScreen(store: widget.store, embedded: true),
      CareerScreen(store: widget.store, embedded: true),
      CosmeticsScreen(store: widget.store, embedded: true),
      ProfilesScreen(store: widget.store, embedded: true),
    ];

    return Scaffold(
      backgroundColor: CMTheme.bg,
      body: IndexedStack(index: _index, children: pages),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: const Color(0xF0081020),
          border: Border(
            top: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
          ),
        ),
        child: SafeArea(
          top: false,
          child: SizedBox(
            height: 64,
            child: Row(
              children: [
                _NavItem(
                  icon: Icons.home_rounded,
                  label: 'HOME',
                  active: _index == 0,
                  onTap: () => _selectTab(0),
                ),
                _NavItem(
                  icon: Icons.sports_cricket_rounded,
                  label: 'PLAY',
                  active: _index == 1,
                  accent: CMTheme.orange,
                  onTap: () => _selectTab(1),
                ),
                _NavItem(
                  icon: Icons.military_tech_rounded,
                  label: 'CAREER',
                  active: _index == 2,
                  accent: CMTheme.gold,
                  onTap: () => _selectTab(2),
                ),
                _NavItem(
                  icon: Icons.checkroom_rounded,
                  label: 'LOCKER',
                  active: _index == 3,
                  accent: CMTheme.green,
                  onTap: () => _selectTab(3),
                ),
                _NavItem(
                  icon: Icons.person_rounded,
                  label: 'PROFILE',
                  active: _index == 4,
                  accent: CMTheme.cyan,
                  onTap: () => _selectTab(4),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final Color accent;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.active,
    this.accent = CMTheme.orange,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = active ? accent : CMTheme.textMuted;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: active
                    ? accent.withValues(alpha: 0.18)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.clip,
              style: TextStyle(
                color: color,
                fontSize: 9.5,
                fontWeight: active ? FontWeight.w900 : FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
