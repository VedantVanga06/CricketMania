# CricketMania V4 audit

## Baseline

The clean checkout and origin's V3 branch are the Stadium Edition line. The local checkpoint is `e971918` (`3.0.0+3`). GitHub listed Main, V2 and V3. The only local release tag was `v1.0.0`. Three generations of split Android APKs were already on disk. The README described V1 while the code and changelog described V3. The active Antigravity session was editing its storage-audit project and the CricketMania working tree was stable at handoff.

## Architecture

- `CricketManiaApp → SplashScreen → AppShell` starts the save store and opens Lobby, Play, Career and Locker. Secondary screens open via Flutter routes from those destinations.
- The Play hub opens Quick Match, Super Over, Endless and Practice through Match Setup. Chase, Career, Tournament, Daily and Pass & Play build their own match configurations. All nine pass through `GameplayScreen`, which owns innings transitions, local handoff, pause, the HUD and results.
- `CricketGame` renders the stadium, procedural characters and delivery phases. `BowlingEngine` builds a plan. `BattingEngine` resolves contact and delegates fielding. `AiOpponent` shares the same engines for live opposition and simulated fixtures. `InningsState` records the delivery and computes scores and scorecards.
- `GameStore` applies match rewards, achievements, unlocks, daily records and tournament fixtures. `PersistenceService` keeps a JSON snapshot in SharedPreferences under the original key. V3 migration preserves saved preferences. Profiles share most progression data and have their own name, team, match count and win count.
- The app bundles fictional teams, JPEG stadium art, procedural WAV effects and Barlow fonts. The available art attribution is the project's own V2 and V3 documentation. Android builds use Flutter ABI splitting, R8 and local signing configuration.

## Priorities from source inspection

| Priority | Finding | Impact |
| --- | --- | --- |
| High | Batting can resolve during run-up or far before the ball reaches the painted contact point. The meter's static green region differs from the actual timing window. | Controls teach the wrong cue and can consume an early tap before release. |
| High | The pitch tap inverse uses a fixed width, while the marker uses a depth-dependent width. The generated length can contradict the actual bounce and there is no timed release input. | Bowling feels like selecting a label and waiting on a random roll. |
| High | Some catches are eligible even with no nearby fielder. Fielder paths, ball path and outcome use different projections. Misses can become bowled wickets off the stumps. | The player cannot tell why a delivery produced its result. |
| High | Scoring protects free hits but permits impossible no-ball dismissals and misses preset overs limits between over boundaries. | Scoreboards and chase progress can be wrong. |
| High | A daily result ID belongs to the date, so subsequent attempts cannot improve the record and finishing after midnight can credit the wrong day. Tournament ties always favor team A and all-out innings inflate NRR. | Repeat play and tournament standings fail in ordinary edge cases. |
| Medium | A new stadium backdrop loads without disposal. Rendering mutates the ball trail and advances the gameplay RNG for camera shake. Grass and pitch geometry are rebuilt each frame. | Rendering cadence and reduced motion can affect later results, and scene rendering has avoidable work. |
| Medium | The lobby already has good editorial hierarchy and distinct team crests. The pitch lacks matching depth and an animated keeper or non-striker. The career portrait is a helmet icon. | The match view undersells the lobby. |
| Medium | Existing tests cover selection and individual engine results, with few full route or innings checks. The balance test mainly asks whether strong timing beats poor timing. | A green suite gives limited evidence about real play or lifecycle behavior. |
| Medium | Signing silently falls back to debug keys and the audio service can restart ambience after a pause if an async start is still pending. | Release identity and lifecycle merit explicit tests. |

The source establishes that all nine modes are wired to a match flow, including simulated opposition innings for batting-only formats. Completion, enjoyment, touch ergonomics and performance require separate verification.
