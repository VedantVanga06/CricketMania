# CricketMania

**CricketMania** is a lightweight, offline-first, skill-based 2D arcade cricket game built with **Flutter** and the **Flame** 2D game engine.

- **Version:** `4.0.0+4` (Stadium Edition)
- **Application ID:** `com.vedant.cricketmania`
- **Primary Platform:** Android (with Web support)
- **Privacy:** 100% offline, zero ads, zero tracking, zero in-app purchases, zero accounts.

## Features

- **Real-time 2D Arcade Gameplay (Flame):** Watch each delivery bounce and time your shot at the crease. Aim into gaps, or line up a delivery and time the release. Reach determines fielding interceptions and the same pitch projection drives the ball, markings and players.
- **9 Playable Game Modes:**
  1. **Quick Match** (1, 2, 5, 10, or 20 overs; Batting-only or Full Match with playable bowling)
  2. **Super Over** (6 legal balls, 2 wickets max)
  3. **Endless Batting** (keep batting until dismissed)
  4. **Chase Master** (32 distinct scenarios with progressive star unlocks)
  5. **Career Mode** (Rookie → Club → Domestic → Professional → International Star → Cricket Legend)
  6. **Tournament** (8-team group stage with Points & NRR + Semifinals & Final)
  7. **Daily Challenge** (deterministic daily target seeded by local calendar date)
  8. **Local Pass & Play** (2 friends competing on one device)
  9. **Practice Mode** (unlimited deliveries with selectable ball type)
- **8 Original Fictional Teams:** Hyderabad (Deccan Blaze), Mumbai (Harbor Titans), Chennai (Marina Lions), Bengaluru (Apex Strikers), Kolkata (Hooghly Knights), Delhi (Capital Pulse), Punjab (Five Rivers XI), Rajasthan (Desert Royals).
- **3 Stadium Themes & 4 Pitch Types:** Day Stadium, Night Arena, Local Ground; Balanced, Green/Bouncy, Dusty/Spin, Flat/Batting.
- **Progression & Replayability:** 28 achievements, unlockable bats & jerseys, personal best records, local player profiles, and career skill upgrades.
- **Accessibility:** Interactive tutorial, left-handed control flip, reduced motion setting, independent sound/haptics toggles, color+shape timing indicators.
- **Social Sharing:** Native Android share sheet for match results and daily challenges.

## Technology Stack

- **Flutter 3.47.7 / Dart 3.13.5**
- **Flame 1.38.2** (2D game loop & procedural rendering)
- **SharedPreferences 2.5.6** (versioned local persistence)
- **audioplayers 6.8.1** (bundled synthesized effects and stadium ambience)
- **share_plus 13.3.1** (native Android sharing)

## Project Structure

```
lib/
  app/         # MaterialApp root & charcoal-lime Stadium Edition theme
  core/        # Pure-Dart, UI-independent game logic
    data/      # Teams, 32 Chase scenarios, 28 achievements, cosmetics
    gameplay/  # BattingEngine, BowlingEngine, FieldingSim, AiOpponent
    modes/     # TournamentManager, CareerManager, DailyChallengeGenerator
    rules/     # InningsState cricket rules state machine
  game/        # Flame 2D CricketGame renderer & animation loop
  screens/     # All 20 Flutter UI screens
  services/    # GameStore, PersistenceService, AudioService, ShareService
  widgets/     # Reusable scoreboard, badge & chip widgets
assets/audio/  # Original synthesized effects and ambience
tool/          # Pure-Dart procedural audio & launcher icon generator
test/          # Unit tests, balance simulation tests & widget tests
docs/          # Architecture, gameplay, progress, test & release reports
```

## Setup & Commands

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```

To build signed Android release APKs:

```bash
flutter build apk --release --split-per-abi --target-platform android-arm,android-arm64
```

## Release Signing (Without Secrets)

Release builds read signing credentials from `android/key.properties` (strictly gitignored). Never commit `.jks`/`.keystore` files or `android/key.properties` to Git. Keep a secure backup of your release keystore to ship future updates with the same signature.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Gameplay & Rules Guide](docs/GAMEPLAY.md)
- [Development Progress](docs/DEVELOPMENT_PROGRESS.md)
- [Test Report](docs/TEST_REPORT.md)
- [Release Report](docs/RELEASE_REPORT.md)
- [V4 Independent Audit](docs/V4_AUDIT.md)
- [V4 Release Report](docs/V4_RELEASE_REPORT.md)
- [Changelog](CHANGELOG.md)

## Privacy

All gameplay data (profiles, career XP, records, tournament state, settings) is stored locally on the device. CricketMania collects no personal data, displays no ads, and makes no network requests.

## Known Limitations

- Phone touch ergonomics, speaker mix and sustained frame pacing require Android hardware testing. The headless visual captures use a desktop engine at phone dimensions.
- Online multiplayer and global leaderboards are intentionally outside Version 1.0 scope.
