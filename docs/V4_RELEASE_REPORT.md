# CricketMania 4.0.0 release report

[Independent audit and architecture map](V4_AUDIT.md)

## What changed

Stadium Edition V3 already had real scoring, AI opposition, local saves, nine mode entry points and a distinctive lobby. The source and the independently repeated 40-test baseline showed a functional project. The tests did not expose several gameplay defects. Batting could spend the swing during run-up, catch probability applied beyond plausible reach, the fielders moved in a different projection to the ball, and the bowling aim control inverted the pitch transform incorrectly. Daily challenge retries and several scoring edge cases also behaved differently from their documentation.

V4 gives the delivery, marker, bounce and painted contact one timing and pitch model. All batting starts have a readiness gate. Line and bounce depth affect the kind of ball that arrives. Bowling now requires a timed release after aiming. The screen reports pace and the executed line and length. The AI sees those delivery features when choosing its shot, and missed balls must cross the stumps to produce a bowled dismissal.

The fielder closest to a reachable interception follows the same path projection as the outgoing ball. Defending, driving and lofting trade power against risk, and timed catches use a reach limit. Runners cross the pitch, return throws can break the stumps on a tight second, and a keeper responds to balls that beat the bat. The pitch has a visible far boundary rope, perspective markings, a directional aim cue and impact aligned to the bat. Static stadium drawing is recorded once per scene, and rendering and celebrations stopped consuming the match RNG.

The charcoal-lime lobby, setup and mode selection remain familiar. Career uses an original illustrated portrait, Locker has a lit equipment stage, and the results screen uses a flatter score panel with personal best and promotion notices. Formats and save fields remain compatible with V3, including existing profiles, equipped items and tournament fixtures. Group matches now share points on ties, all-out NRR uses the innings quota, preset chases end on the requested ball, and daily attempts can improve the original day's result.

## Balance probe

Each cell below uses 1,200 seeded deliveries on a balanced pitch with the same batter and bowler and a rotating set of shot styles and directions. Steady taps used 0–120 ms offsets and late taps used 0–420 ms offsets. These are engine inputs, so they do not estimate real-player scores or touchscreen latency. Source and command are in [tool/balance_probe.dart](../tool/balance_probe.dart).

| Difficulty | Steady runs/ball V3 → V4 | Steady wicket rate V3 → V4 | Late runs/ball V3 → V4 | Late wicket rate V3 → V4 |
| --- | ---: | ---: | ---: | ---: |
| Rookie | 3.00 → 2.90 | 0.8% → 1.8% | 1.45 → 1.22 | 13.1% → 20.3% |
| Pro | 2.55 → 2.18 | 4.2% → 8.9% | 0.94 → 0.81 | 20.6% → 28.8% |
| Expert | 2.34 → 1.74 | 5.0% → 14.4% | 0.77 → 0.57 | 32.6% → 34.8% |
| Legend | 2.12 → 1.50 | 7.8% → 16.9% | 0.61 → 0.49 | 36.6% → 36.7% |

For the steady script, Rookie fours rose from 92 to 140 while sixes fell from 400 to 364. The same script on Legend produced 50 fours and 171 sixes, compared with 68 and 256 on V3. Shot selection matters more at the upper difficulties. Rookie still offers a generous window and strong scoring on clean contact.

## Verification scope

- Re-ran the V3 automated suite from the clean handoff state and observed 40 passing tests.
- V4 static analysis found zero issues. The main V4 suite passed 49 regression and widget tests. Coverage includes the exact preset ball limit, no-ball protection, a shared bounce and crease line, reachable catches, repeat release taps, daily retry identity, tied fixtures and all-out NRR, equipment eligibility, legacy migration, duplicate rewards, all nine match configurations on a 320 px viewport, and background pause/resume.
- The desktop visual test ran the actual Flutter game and widgets at 390 × 844. It captured menu screens, the ordered run-up, release, approach, contact and celebration frames, the result screen, the playable bowling release control, and active deliveries in all three stadiums. The local delivery contains 13 V3 frames and 17 V4 frames under `visual-evidence/`. Run `flutter test test/manual/visual_qa.dart` to reproduce the V4 frames. Full live playthroughs of each mode and sustained sessions on the Redmi remain to be tested.
- ADB returned an empty device list. Touch latency, audio mix and sustained frame pacing on the Redmi 13C 5G remain open. The save and scoring checks ran in tests. In-place installation over V3 still requires the phone.

## Rendering cost

The desktop Flutter engine recorded 720 frames per build after a 180-frame warmup at 390 × 844. The probe timed CPU update and draw-command recording. V3 measured 1.092 ms median and 2.508 ms p95. V4 measured 1.357 ms median and 2.785 ms p95. Static ground caching reduced repeated geometry work while the extra players and field detail increased the total CPU cost in this probe. The measurement covers neither rasterization on a phone nor Android display timing. Run `flutter test test/manual/render_cost.dart` to repeat it.

## Verification scope

- Re-ran the V3 automated suite from the clean handoff state and observed 40 passing tests.
- V4 static analysis found zero issues. The main V4 suite passed 49 regression and widget tests. Coverage includes the exact preset ball limit, no-ball protection, a shared bounce and crease line, reachable catches, repeat release taps, daily retry identity, tied fixtures and all-out NRR, equipment eligibility, legacy migration, duplicate rewards, all nine match configurations on a 320 px viewport, and background pause/resume.
- The desktop visual test ran the actual Flutter game and widgets at 390 × 844. It captured menu screens, the ordered run-up, release, approach, contact and celebration frames, the result screen, and the playable bowling release control. Captures are from the test engine with the bundled fonts. The 320 px checks mount all nine match configurations. Full live playthroughs of each mode and sustained sessions on the Redmi remain to be tested.
- ADB returned an empty device list. Touch latency, audio mix and sustained frame pacing on the Redmi 13C 5G remain open. The save and scoring checks ran in tests. In-place installation over V3 still requires the phone.

## Artwork provenance

The new [career portrait](../assets/images/career_portrait.jpg) was generated with the built-in ImageGen tool and encoded as a 384 × 384 JPEG. Existing stadium art and effects are described in the project's V2 and V3 reports, and the bundled Barlow fonts ship with their OFL license.

> Use case: illustration-story. Asset: square career player portrait for an original offline arcade cricket game and cropped to a small portrait panel. Original fictional adult South Asian cricketer with confident focused expression, medium brown skin, dark short hair, subtle beard, charcoal pine cricket helmet with correctly structured steel face grille and fitted deep forest jersey with muted lime seam accents. Close three-quarter bust view, eyes and helmet dominant and all facial features clearly legible at thumbnail size. Premium hand-painted sports game illustration, athletic, mature, deep forest-black background, soft key light and subtle lime rim light. Keep important features inside the central 72 percent. No lettering, symbols, logos, sponsor marks, watermarks or graphic frame.

## Android delivery

Both APKs are in `D:\CricketMania\release-delivery-v4\`. Android package inspection verified `com.vedant.cricketmania`, version name `4.0.0`, and the single advertised native architecture of each APK. The version codes advance from V3's 2003 and 1003.

| APK | ABI | Version code | Bytes | MiB | SHA-256 |
| --- | --- | ---: | ---: | ---: | --- |
| `CricketMania-v4.0.0-arm64.apk` | arm64-v8a | 2004 | 20,622,891 | 19.67 | `dadf6e6f80ff6a0808a66c1540589ff59334db6b00ffda9eb32df739aa48be1e` |
| `CricketMania-v4.0.0-armv7.apk` | armeabi-v7a | 1004 | 18,064,375 | 17.23 | `349b3e994d5078f132d247ee8395c133547609e61ae8bfa8f158cd9c2263fb67` |

Each APK grew by 92,621 bytes over V3. Bundled images, audio and fonts total 1,648,116 bytes, including the 26,836-byte career portrait. The only release permission declared by `aapt2` is the app-scoped `com.vedant.cricketmania.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION`. Release builds use the existing local signing configuration and fail if it is absent. `apksigner` verified both APKs and matched the independently checked V1, V2 and V3 certificate digest `a82fcae36044c2a70f3dd364192b1e308ca47803d88db6e5da78cff6a99a7f08`. The delivery directory also includes `SHA256SUMS.txt` and the desktop visual evidence.

The repo handoff point was `e971918` and the V4 source is on `codex/v4-on-the-pitch`. Existing release packages and signing configuration are stored outside tracked source. Review of tracked paths in the local history found no APKs, keystores or signing properties.
