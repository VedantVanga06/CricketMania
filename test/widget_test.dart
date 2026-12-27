import 'package:cricketmania/app/theme.dart';
import 'package:cricketmania/core/enums.dart';
import 'package:cricketmania/screens/main_menu_screen.dart';
import 'package:cricketmania/screens/mode_select_screen.dart';
import 'package:cricketmania/screens/settings_screen.dart';
import 'package:cricketmania/screens/tutorial_screen.dart';
import 'package:cricketmania/services/game_store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) => MaterialApp(theme: CMTheme.build(), home: child);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('MainMenuScreen renders key stats and navigates to modes', (
    tester,
  ) async {
    final store = GameStore();
    await store.init();

    await tester.pumpWidget(_wrap(MainMenuScreen(store: store)));
    await tester.pumpAndSettle();

    expect(find.text('CricketMania'), findsOneWidget);
    expect(find.text('PLAY NOW'), findsOneWidget);
    expect(find.text('All Modes'), findsOneWidget);

    await tester.tap(find.text('All Modes'));
    await tester.pumpAndSettle();
    for (final mode in GameMode.values) {
      await tester.scrollUntilVisible(
        find.text(mode.label),
        120,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text(mode.label), findsOneWidget);
    }
  });

  testWidgets('ModeSelectScreen renders cleanly on narrow phone width', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(ModeSelectScreen(store: store)));
    await tester.pumpAndSettle();

    expect(find.text('Game Modes'), findsOneWidget);
    expect(find.text('Quick Match'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsScreen toggles persist cleanly', (tester) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(_wrap(SettingsScreen(store: store)));
    await tester.pumpAndSettle();

    expect(find.text('Sound Effects'), findsOneWidget);
    expect(store.snapshot.settings.reducedMotion, isFalse);

    await tester.tap(find.text('Reduced Motion'));
    await tester.pumpAndSettle();
    expect(store.snapshot.settings.reducedMotion, isTrue);
  });

  testWidgets('TutorialScreen advances through slides', (tester) async {
    final store = GameStore();
    await store.init();
    await tester.pumpWidget(
      _wrap(TutorialScreen(store: store, isFirstLaunch: true)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Watch the Timing Ring'), findsOneWidget);
    await tester.tap(find.text('NEXT'));
    await tester.pumpAndSettle();
    expect(find.text('Pick Your Shot & Direction'), findsOneWidget);
  });
}
