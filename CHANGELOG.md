# Changelog

## [4.0.0] — On the Pitch

- Shared delivery trajectory for bounce, swing, timing feedback and contact. Bowled dismissals depend on the ball reaching the stumps, and the first ball waits for the player in every difficulty.
- Timed bowling release and depth-correct pitch aiming. AI bats to line and length, and delivery feedback shows pace, actual length and line.
- Fielder reach determines interception and catches. Running, return throws, keeper movement, bails and field markings use the pitch view. Stadium geometry is cached and visual effects no longer advance match randomness.
- Fixed partial-over chase limits, protected deliveries, daily replays, tournament ties and all-out NRR. Added equipment eligibility checks, personal best and career promotion notices, new portrait art and a Locker lighting pass.

## [3.0.0] - 2026-12-28 (Feature Branch Preview — Stadium Edition)

### Visual Identity & Art Overhaul
- **Stadium Edition Palette (`lib/app/theme.dart`):** Replaced global navy-blue and glossy orange theme with matte charcoal-pine (`#101411`, `#202923`, `#29352C`), flat solid lime (`#C6F64E`), chalk white (`#F3F1E7`), sage muted (`#A0ADA2`), achievement gold (`#D7AB58`), wicket red (`#F05D5E`), and `#354239` separators. Zero leftover navy/orange theme literals in `lib/`.
- **Bundled Typography (`assets/fonts/`, 633.6 KB):** Added SIL OFL `Barlow Condensed` (700/800) for upright editorial headlines, scores, and wordmark, and `Barlow` (400/500/600/700) for body copy and controls.
- **Cohesive Artwork & Equipment (`assets/images/`, `lib/widgets/sport_art.dart`):** Updated 7 key illustrations to Stadium Edition charcoal-pine/lime/gold art (hero, night stadium, daily banner, quick match, super over, chase master, trophy; retained V2 `stadium_day.jpg`, `stadium_local.jpg`, `mode_endless.jpg`). Rebuilt `BatPreview` with realistic English willow proportions (31% handle, 69% long blade, tapered shoulders, wood grain, decal, toe guard), matte raglan `JerseyPreview`, `PlayerAvatar` with helmet/grille, and 8 distinct original team emblem motifs (`hyd` Flame, `mum` Waves, `che` Lion Crown, `blr` Falcon, `kol` Fortress, `del` Bolt, `pun` Twin Rivers, `raj` Desert Sun).
- **4-Tab Navigation & Redesigned Screens:** Replaced 5-tab bar with `Lobby · Play · Career · Locker` (thin top lime indicator, no oval pills), moving Profiles/Records/Medals/Drill/Settings into the Player Identity sheet. Redesigned editorial Home Lobby (`PLAY YOUR WAY.`), asymmetric 9-mode Play Hub, compact one-screen VS Match Setup with swipeable stadium preview & collapsible advanced options, Career journey with avatar & rank bar, Equipment Showroom Locker, flat Pause overlay, compact grouped Settings rows, Tournament trophy view, and Credits (`v3.0.0`).

### Gameplay Feel, Renderer & Bug Fixes
- **First-Delivery Readiness & Timing Overhaul:** Diagnosed immediate-wicket frustration; added `BallPhase.ready` (`READY TO BAT` gate on Rookie/Practice), changed brand-new profile default to `Difficulty.rookie` with `timingAssist = true` (existing saved preferences preserved via schema v3 migration), widened timing scales (`rookie: 1.55x`, `pro: 1.12x`, `expert: 0.90x`, `legend: 0.76x`), extended readable flight durations (`1.20–1.44s` on Rookie), and lowered Rookie missed-ball wicket risk.
- **Cleaner 2.5D Gameplay Scene & HUD:** Removed oversized white boundary oval and giant batsman rings, added sleek crease timing assist meter cleanly above the batsman's helmet (`h * 0.665`), removed misplaced miniature wicketkeeper silhouette, upgraded articulated kit shading & willow bat proportions, and compact broadcast score strip with `AIM:` control + `DEFEND · DRIVE [lime] · LOFT` dock.
- **Fixes:** Fixed 2nd-innings chase `reducedMotion` accidentally reading `timingAssist` (`lib/screens/gameplay_screen.dart:558`), Career rank short label (`Legend`), Tournament `"1 Over"` singular text, narrow 320px/360px overflows, and expanded automated tests to **40 / 40 passing**.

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
