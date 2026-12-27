import 'package:flutter/material.dart';

import '../screens/splash_screen.dart';
import '../services/game_store.dart';
import 'theme.dart';

class CricketManiaApp extends StatelessWidget {
  final GameStore store;

  const CricketManiaApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CricketMania',
      debugShowCheckedModeBanner: false,
      theme: CMTheme.build(),
      home: SplashScreen(store: store),
    );
  }
}
