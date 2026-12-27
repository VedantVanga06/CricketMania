# Architecture Guide

CricketMania is organized into clean, beginner-friendly layers so core cricket rules and physics can be tested without Flutter widgets or rendering.

## Layer Overview

1. **Core Layer (`lib/core/`) — Pure Dart**
   - `enums.dart`: Strongly typed enums for game modes, difficulties, shot types/directions, timing ratings, delivery types/lengths/lines, pitch/stadium themes, dismissals, career ranks.
   - `models.dart`: Plain data classes and JSON serialization (`toJson`/`fromJson`) for teams, players, stats, match config/results, career, tournament, profiles, and settings.
   - `data/`: Static original content (`TeamsData` 8 teams, `ChallengesData` 32 Chase Master scenarios, `AchievementsData` 28 achievements, `CosmeticsData`).
   - `rules/cricket_rules.dart`: `InningsState` enforces legal/illegal deliveries, wides, no-balls, free hits, strike rotation, end-of-over bowler changes, chase completion, all-out, partnerships, fall of wickets, and guards against post-match scoring.
   - `gameplay/`:
     - `BattingEngine`: Computes timing window from ball flight delta and resolves shot outcomes from timing, shot suitability, batter/bowler ratings, pitch, difficulty, fielding, and seeded randomness.
     - `BowlingEngine`: Builds delivery plans (speed, swing/spin, bounce point, line/length, extras) adjusted for bowler skill, pitch, and difficulty.
     - `FieldingSim`: Places 9 fielders and evaluates catch probability, boundary piercing, and ground-fielding running outcomes.
     - `AiOpponent`: Chooses context-aware AI deliveries and AI batter decisions; includes `simulateInnings` for fast AI-vs-AI simulation.
   - `modes/`: `TournamentManager`, `CareerManager`, `DailyChallengeGenerator`.

2. **Flame Engine Layer (`lib/game/cricket_game.dart`)**
   - Single lightweight `FlameGame` using procedural vector `Canvas` rendering (zero large bitmap textures).
   - Fixed-capped `dt` updates, bounded trail (10 points) and particle pool (max 70 particles) for smooth performance on budget Android devices.
   - Emits clean callbacks (`onSwingFeedback`, `onDeliveryResolved`, `onReadyForNextBall`) back to `GameplayScreen`.

3. **Services Layer (`lib/services/`)**
   - `PersistenceService`: Versioned JSON save (`cricketmania_save_v1`) over `SharedPreferences` with safe fallback on corrupted data.
   - `AudioService`: Lazily initialized `AudioPlayer` for 12 tiny WAV SFX + `HapticFeedback`.
   - `ShareService`: Uses `share_plus` to share formatted match summaries and daily challenges.
   - `GameStore`: `ChangeNotifier` managing state updates, idempotent reward processing (`processedMatchIds`), achievements, profiles, career upgrades, and tournaments.

4. **UI Layer (`lib/screens/`, `lib/widgets/`, `lib/app/`)**
   - Dark navy (`#0A1120`) Material 3 theme with orange (`#FF6B2B`), emerald green (`#19C37D`), and gold (`#F5C542`) accents.
   - Portrait orientation locked for comfortable one-handed phone play.
   - App lifecycle observer pauses active gameplay when backgrounded.
