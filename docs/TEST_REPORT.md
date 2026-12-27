# Test Report — CricketMania v1.0.0

Date: 2026-12-27

## Static Analysis

- Command: `flutter analyze`
- Result: **No issues found!** (0 errors, 0 warnings, 0 infos)

## Automated Tests

- Command: `flutter test --reporter expanded`
- Result: **18 / 18 passed (100%)**

### Unit Tests (`test/core_rules_and_gameplay_test.dart` — 14 tests)
1. Counts 6 legal deliveries per over and rotates strike & bowler.
2. Rotates strike on odd runs.
3. Handles wides, no-balls, and free-hit wicket protection (bowled ignored on free hit; run-out still out).
4. Stops accepting deliveries once target is reached or innings ends.
5. Super Over ends correctly at 2 wickets.
6. Timing classification respects difficulty tolerance windows (Rookie vs Legend).
7. Balance simulation (300 trials): perfect timing scores more than 2× poor/missed timing; poor timing produces more wickets; defensive shots remain safe (<5 wickets / 300); lofted perfect shots yield >20 sixes.
8. Deterministic AI match simulations (20 matches across all difficulties & pitches) produce zero negative or impossible score states.
9. Content check: 8 teams, 32 Chase Master scenarios, 28 achievements.
10. Daily Challenge generator is deterministic for a given calendar date.
11. Tournament manager creates 2 groups of 4, simulates AI fixtures, computes standings/NRR, and advances to champion.
12. Career manager grants skill points on rank-up and applies upgrades.
13. Persistence recovers safely from corrupted JSON and prevents duplicate reward processing for the same `matchId`.
14. `BowlingEngine` generates valid delivery plans with expected length and speed.

### Widget Tests (`test/widget_test.dart` — 4 tests)
1. `MainMenuScreen` renders key stats and navigates cleanly through all 9 game modes.
2. `ModeSelectScreen` renders cleanly with zero overflow on a narrow 360×740 phone viewport.
3. `SettingsScreen` toggles persist cleanly into `GameStore`.
4. `TutorialScreen` advances smoothly across slides.

## Limitations

- No physical Android device was connected during this session, so live touch latency, audio playback on speaker hardware, and real-device FPS were not directly measured.
