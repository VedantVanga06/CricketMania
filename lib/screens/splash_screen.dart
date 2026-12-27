import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../services/game_store.dart';
import 'main_menu_screen.dart';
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
    await Future<void>.delayed(const Duration(milliseconds: 550));
    if (!mounted) return;
    final target = widget.store.snapshot.tutorialCompleted
        ? MainMenuScreen(store: widget.store)
        : TutorialScreen(store: widget.store, isFirstLaunch: true);
    Navigator.of(context)
        .pushReplacement(MaterialPageRoute(builder: (_) => target));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0A1428), Color(0xFF070C17)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [CMTheme.orange, CMTheme.gold],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: CMTheme.orange.withValues(alpha: 0.45),
                      blurRadius: 28,
                      spreadRadius: 4,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.sports_cricket,
                  size: 52,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'CRICKETMANIA',
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.2,
                  color: CMTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'ARCADE CRICKET • v1.0',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.8,
                  color: CMTheme.green,
                ),
              ),
              const SizedBox(height: 36),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(
                  strokeWidth: 3,
                  color: CMTheme.orange,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
