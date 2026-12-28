import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../services/game_store.dart';
import '../widgets/sport_art.dart';
import 'app_shell.dart';
import 'tutorial_screen.dart';

class SplashScreen extends StatefulWidget {
  final GameStore store;

  const SplashScreen({super.key, required this.store});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    await widget.store.init();
    await Future<void>.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    final target = widget.store.snapshot.tutorialCompleted
        ? AppShell(store: widget.store)
        : TutorialScreen(store: widget.store, isFirstLaunch: true);
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => target));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: CMTheme.bg,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            'assets/images/home_hero.jpg',
            fit: BoxFit.cover,
            alignment: Alignment.topRight,
            errorBuilder: (_, _, _) => Container(color: CMTheme.bg),
          ),
          Container(color: CMTheme.bg.withValues(alpha: 0.72)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const CricketManiaWordmark(scale: 1.0),
                const SizedBox(height: 28),
                SizedBox(
                  width: 120,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: const LinearProgressIndicator(
                      minHeight: 3,
                      color: CMTheme.lime,
                      backgroundColor: CMTheme.surfaceElevated,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
