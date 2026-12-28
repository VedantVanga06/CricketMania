# Changelog

## [2.0.0] - 2026-12-27 (Feature Branch Preview)

### Added & Overhauled
- **Original Art Pipeline (`assets/images/`, 0.53 MB compressed):** 10 original stylized 2.5D arcade cricket illustrations (9:16 night stadium lobby hero batter, Day Stadium / Night Arena / Local Ground panoramas, championship trophy, Daily Challenge banner, Quick Match / Super Over / Chase Master / Endless Batting mode artwork).
- **Upgraded 22.05 kHz Audio (`assets/audio/`):** 15 synthesized sound effects including willow sweet-spot crack, pitch bounce, swipe whoosh, crowd gasp wicket, and soft looping stadium ambience bed.
- **2.5D Gameplay Renderer Overhaul:** Seamless panoramic stadium horizons, perspective mowing bands, boundary rope positioned inside turf, textured clay pitch & creases, animated tumbling stumps/bails physics, dynamic camera tracking on 4s/6s, and refined articulated cricket characters (`CharacterPainter`) with rounded shoulders, helmet crest, molded pads, and sleek willow bat.
- **Cinematic Mobile Game UI:** Custom `CricketManiaWordmark`, floating 5-tab bottom navigation (`Home · Play · Career · Locker · Profile`), illustrated 9-mode Play Hub, VS Match Setup with custom `TeamCrest` shields, `JerseyPreview`, illustrated stadium selectors & expandable advanced settings, visual Locker with `BatPreview` & jerseys, `AchievementMedal` ribbon badges, trophy-header Championship Cup with knockout bracket, broadcast-style compact scoreboard HUD, and live playable on-pitch batting tutorial.
- **Fixes & Hardening:** Dark edge-to-edge Android system bars (`values/styles.xml` fixed from `Theme.Light`), `FittedBox` overflow protection on narrow 320px/360px screens, narrowed ProGuard rules (11 exact optional Play Core classes), automatic Save Schema v1→v2 migration preserving all player progress, and expanded 38-test suite.

## [1.0.0] - 2026-12-27

### Added
- Complete Flutter + Flame 2D arcade cricket game (`com.vedant.cricketmania`).
- Pure-Dart cricket rules engine supporting 6 legal balls/over, strike rotation, end-of-over bowler rotation, wides, no-balls, free hits, chase completion, all-out, ties, partnerships, fall of wickets, batter/bowler statistics, and run rates.
- Real-time batting gameplay with timing classification (Perfect, Good, Early, Late, Missed), 3 shot types (Defend, Drive, Loft), 7 shot directions, swipe selection, and shrinking visual timing ring.
- Playable bowling mode with pitch tap-to-aim target marker and 10 delivery types.
- Lightweight 9-fielder simulation, boundary detection, and AI opponent + fast AI-vs-AI match simulator.
- All 9 game modes: Quick Match, Super Over, Endless Batting, Chase Master (32 scenarios), Career Mode, 8-team Tournament with NRR & knockouts, deterministic Daily Challenge, Local Pass & Play, and Practice Mode.
- 8 original fictional city teams, 3 stadium themes, 4 pitch types, 28 achievements, unlockable bats & jerseys, local profiles, and versioned save persistence with corrupted-data recovery and duplicate-reward prevention.
- 12 original synthesized WAV sound effects and procedural launcher icons (`tool/generate_assets.dart`).
- Accessibility options: interactive tutorial, left-handed controls, reduced motion, independent audio/haptics toggles.
- Native Android sharing for match results and daily challenges.
- Unit, balance simulation, and widget test suite (18 passing tests).
