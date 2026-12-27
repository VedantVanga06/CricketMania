# Changelog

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
