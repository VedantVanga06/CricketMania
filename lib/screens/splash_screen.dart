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
    await Future<void>.delayed(const Duration(milliseconds: 650));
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
            errorBuilder: (_, _, _) => const SizedBox.shrink(),
          ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xD8070D19),
                  Color(0xAA070D19),
                  Color(0xEE070D19),
                ],
              ),
            ),
          ),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CricketManiaWordmark(scale: 1.08),
                const SizedBox(height: 36),
                SizedBox(
                  width: 140,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: const LinearProgressIndicator(
                      minHeight: 5,
                      color: CMTheme.orange,
                      backgroundColor: CMTheme.surfaceLight,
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
