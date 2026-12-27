import 'package:flutter/material.dart';

import '../app/theme.dart';
import '../services/game_store.dart';
import 'main_menu_screen.dart';

class TutorialScreen extends StatefulWidget {
  final GameStore store;
  final bool isFirstLaunch;

  const TutorialScreen({
    super.key,
    required this.store,
    this.isFirstLaunch = false,
  });

  @override
  State<TutorialScreen> createState() => _TutorialScreenState();
}

class _TutorialScreenState extends State<TutorialScreen> {
  final _pageCtrl = PageController();
  int _page = 0;

  static const _slides = <(IconData, Color, String, String)>[
    (
      Icons.sports_cricket,
      CMTheme.orange,
      'Watch the Timing Ring',
      'As the bowler runs in and delivers, a white ring shrinks toward the green target at the crease. Swing when it glows gold!',
    ),
    (
      Icons.touch_app,
      CMTheme.green,
      'Pick Your Shot & Direction',
      'Use DEFEND for yorkers & safety, DRIVE for gaps & fours, and LOFT for big sixes. Swipe left/right or tap direction pills.',
    ),
    (
      Icons.sports_baseball,
      CMTheme.cyan,
      'Playable Bowling',
      'In Full Matches, tap directly on the pitch to aim line & length, pick your delivery (Yorker, Bouncer, Swing, Spin), and tap BOWL!',
    ),
    (
      Icons.emoji_events,
      CMTheme.gold,
      '9 Modes • 100% Offline',
      'Conquer 32 Chase Master challenges, climb to Cricket Legend in Career, win the 8-team Tournament, or duel a friend in Pass & Play!',
    ),
  ];

  Future<void> _finish() async {
    await widget.store.completeTutorial();
    if (!mounted) return;
    if (widget.isFirstLaunch) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => MainMenuScreen(store: widget.store)),
      );
    } else {
      Navigator.pop(context);
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _slides.length - 1;
    return Scaffold(
      appBar: AppBar(
        title: const Text('How to Play'),
        actions: [
          TextButton(
            onPressed: _finish,
            child: const Text(
              'SKIP',
              style: TextStyle(color: CMTheme.textMuted),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView.builder(
                controller: _pageCtrl,
                itemCount: _slides.length,
                onPageChanged: (i) => setState(() => _page = i),
                itemBuilder: (_, i) {
                  final (icon, color, title, body) = _slides[i];
                  return Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 108,
                          height: 108,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: color.withValues(alpha: 0.16),
                            border: Border.all(color: color, width: 2.5),
                          ),
                          child: Icon(icon, size: 54, color: color),
                        ),
                        const SizedBox(height: 28),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          body,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            color: CMTheme.textMuted,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                (i) => Container(
                  width: _page == i ? 24 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    color: _page == i ? CMTheme.orange : CMTheme.border,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () {
                    if (isLast) {
                      _finish();
                    } else {
                      _pageCtrl.nextPage(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOut,
                      );
                    }
                  },
                  child: Text(isLast ? 'LET\'S PLAY!' : 'NEXT'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
