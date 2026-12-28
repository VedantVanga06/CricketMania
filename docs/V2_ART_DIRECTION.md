# CricketMania V2.0 — Art Direction & Asset Inventory

## Audit of v1.0.0 Visual & UX Weaknesses

1. **Dashboard-style Home Screen:** Resembles a productivity dashboard (stat pills, flat rounded boxes, plain Material icon tiles) rather than an exciting mobile cricket game.
2. **Vertical List Mode Selector:** All 9 modes look visually identical — repeated dark rectangles with small Material icons.
3. **Form-like Match Setup:** Plain `ChoiceChip` rows instead of a dramatic pre-match VS showcase with crests, jerseys, and stadium preview art.
4. **Primitive Gameplay Graphics:** Flat green oval, trapezoid pitch, single-circle heads + rounded-rect torsos, stick-arms, single rotating rectangle bat, flat dots for fielders and crowd.
5. **Cluttered Batting Controls:** 7 direction chips + 3 oversized solid rectangles at the bottom distracting players from watching the ball.
6. **Technical Consumer Copy:** Prominent strings like `"Offline 2D Arcade Cricket"`, `"Seeded Target"`, `"Deterministic daily target"` break game immersion.
7. **Android Edge-to-Edge & Overflow Bugs:**
   - `values/styles.xml` used `Theme.Light.NoTitleBar`, causing a bright light system navigation bar against the dark UI.
   - `MATCHES` stat pill could wrap/clip on narrow viewports.
   - `Chase Master` tile title risked truncation next to subtitle/icon on compact widths.
8. **Static Slide Tutorial:** Teaches via 4 passive slides instead of letting players actually time and strike live deliveries.
9. **Broad ProGuard Rule:** `proguard-rules.pro` used `-dontwarn com.google.android.play.core.**` instead of narrowing to the specific optional deferred-component classes.

## V2.0 Visual Identity

- **Genre Aesthetic:** Stylized 2.5D arcade sports cricket — bold, energetic, clean, readable on small phones.
- **Color System:**
  - Deep Stadium Navy: `#070D19` (primary base), `#0F1A30` (elevated surface), `#172746` (highlight panel)
  - Blaze Orange: `#FF6B1A` (primary CTA, kinetic accents)
  - Championship Gold: `#FFC83D` (trophies, sixes, perfect timing, ranks)
  - Pitch Emerald: `#1AD17F` (fours, victory, good timing, safe actions)
  - Electric Sky: `#2FC1FF` (bowling, defensive indicators, info)
  - Umpire Crimson: `#FF4757` (wickets, alert states)
- **Typography:** Bold athletic display styling (wide uppercase headers with tight vertical leading, tabular figures for scoreboards, high contrast, zero overflow via responsive `FittedBox` / `Flexible`).
- **Framing:** Dramatic diagonal accents, angled sports broadcast ribbons, subtle depth shadows, illustrated hero banners, custom vector team crests and jersey previews, custom illustrated achievement medals.

## Asset Inventory (`assets/images/` & `assets/audio/`)

### Generated Original Raster Art (compressed for mobile APK budget)
| File | Usage |
|---|---|
| `home_hero.jpg` | Full-bleed stylized lobby backdrop + athletic hero batter |
| `stadium_day.jpg` | Day Stadium horizon, stands, roof canopy, sunny sky |
| `stadium_night.jpg` | Night Arena horizon, floodlights, volumetric beams, crowd |
| `stadium_local.jpg` | Local Ground sunset horizon, pavilion, trees, dusk sky |
| `trophy_cup.jpg` | Tournament championship trophy & celebration showcase |
| `banner_daily.jpg` | Daily Challenge glowing cricket ball streak banner |
| `mode_super_over.jpg` | Super Over last-ball dramatic hit artwork |
| `mode_chase.jpg` | Chase Master floodlit pressure atmosphere artwork |
| `mode_quick.jpg` | Quick Match dynamic stadium duel artwork |
| `mode_endless.jpg` | Endless Batting blazing boundary power-shot artwork |

### Procedural Vector Game Art (`lib/game/art/` & `lib/widgets/sport_art.dart`)
- **8 Original Team Crests** (unique shields, monograms, lightning/crown/lion/anchor/wave/star motifs for all 8 city teams).
- **Stylized Jersey Previews** (collar, raglan sleeves, team stripes, crest emblem, back number).
- **Articulated 2.5D Cricket Characters** (`CharacterPainter`):
  - Layered helmet + grille visor, neck, torso, team jersey with stripes/collar, upper/lower arms, batting gloves, articulated legs, knee-roll pads, cleated shoes, sculpted willow bat with ridge & rubber grip.
  - Smooth pose interpolation across stance, defend, straight/cover/on drive, pull, hook, cut, sweep, loft, follow-through, bowler run-up/gather/release, keeper crouch, fielder sprint/dive/catch.
- **Cosmetic Bat Previews & Custom Achievement Medals.**

### Original Synthesized Audio (`assets/audio/` via `tool/generate_assets.dart`)
- Upgraded multi-harmonic SFX: `bat_hit.wav`, `bat_perfect.wav`, `bat_edge.wav`, `pitch_bounce.wav`, `stumps.wav`, `crowd_cheer.wav`, `crowd_ambience.wav` (subtle soft loopable stadium hum), `boundary.wav`, `six.wav`, `wicket.wav`, `ui_tap.wav`, `ui_swipe.wav`, `victory.wav`, `defeat.wav`, `dot.wav`.
