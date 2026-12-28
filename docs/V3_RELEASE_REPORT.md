# Release Report — CricketMania v3.0.0 (Stadium Edition)

Date: 2026-12-28
Branch: `feature/v3-premium-game` (branched from `feature/v2-game-overhaul` @ `672f61904eeb2dd2c47551b0501eced508fb58a6` — awaiting owner review before merging to `main` & tagging `v3.0.0`)

## Build & Upgrade Verification

- **Application ID:** `com.vedant.cricketmania` (preserved from v1.0.0 & v2.0.0)
- **Version:** `3.0.0+3`
  - `arm64-v8a`: `versionCode='2003'` (> v2.0.0 `2002` > v1.0.0 `2001`)
  - `armeabi-v7a`: `versionCode='1003'` (> v2.0.0 `1002` > v1.0.0 `1001`)
- **Signing Certificate DN:** `CN=CricketMania, OU=Mobile, O=VedantVanga06, L=Hyderabad, ST=TS, C=IN`
- **Signing Certificate SHA-256:** `a82fcae36044c2a70f3dd364192b1e308ca47803d88db6e5da78cff6a99a7f08` (exact match with v1.0.0 & v2.0.0 — supports seamless in-place upgrade without uninstalling or losing saved progress)
- **Save Schema Migration:** `SaveSnapshot.currentVersion = 3` (migrates v1/v2 saves cleanly, preserves existing saved `defaultDifficulty` while defaulting brand-new profiles to `Difficulty.rookie` with `timingAssist = true`).
- **SDK Compatibility:** `minSdkVersion='24'`, `targetSdkVersion='36'`, `compileSdkVersion='36'`. No `application-debuggable` flag.
- **Minification & Resource Shrinking:** Enabled (R8 + `shrinkResources`) with narrowed Play Core `-dontwarn` rules (11 exact optional classes).
- **Icon Tree-Shaking:** `MaterialIcons-Regular.otf` reduced from 1,645,184 bytes to 8,728 bytes (99.5% reduction).

## Verified Delivery APKs

Saved in `D:\CricketMania\release-delivery-v3\` (v1.0.0 `release-delivery\` and v2.0.0 `release-delivery-v2\` untouched; all excluded from Git):

| File | ABI | Bytes | Size | `versionCode` | SHA-256 |
|---|---|---:|---:|---:|---|
| `CricketMania-v3.0.0-arm64.apk` | `arm64-v8a` | `20,530,270` | **19.58 MB** | `2003` | `86DBC2AB7FD4C958BFDDDCB14D06B6BB1C06A6A78E38ACC75013203C20798283` |
| `CricketMania-v3.0.0-armv7.apk` | `armeabi-v7a` | `17,971,754` | **17.14 MB** | `1003` | `AAE5AC300D189D7436E2085F42B99FC8E1FC583FC1633B4B3F2954B113F7D27E` |

## Size Delta & Asset Footprint

- `arm64-v8a`: 18.30 MB (v1) → 19.23 MB (v2) → **19.58 MB (v3)** (+0.35 MB vs v2, well under 30 MB target)
- `armeabi-v7a`: 15.88 MB (v1) → 16.90 MB (v2) → **17.14 MB (v3)** (+0.24 MB vs v2)
- Bundled assets: `assets/fonts/` **633.6 KB** (7 files — SIL OFL `BarlowCondensed` + `Barlow` + license), `assets/audio/` **482.6 KB** (15 synthesized WAVs), `assets/images/` **467.2 KB** (10 compressed JPEGs). Total assets: ~1.58 MB.

## Permissions Audit (`aapt2 dump badging`)

Only `com.vedant.cricketmania.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` declared. Zero internet, storage, location, camera, microphone, contacts, ads, or analytics permissions/SDKs.

## Verification & Quality Gates

- `dart format lib test`: Clean (48 files formatted).
- `flutter analyze`: **No issues found!**
- `flutter test --reporter expanded`: **40 / 40 passed** (rules, balance simulation, ball/animation state machine, `BallPhase.ready` gate, Rookie timing scale `1.55x`, v1/v2→v3 save migration preserving `Difficulty.expert`, Stadium Edition theme tokens, 4-tab navigation, 320px/360px overflow checks, Locker showroom switching, Settings toggles).
- `flutter build web --release`: Succeeded cleanly before a 1-line `reducedMotion` fix in `lib/screens/gameplay_screen.dart:558` (Wasm dry run succeeded); Web bundle was not re-run after that 1-line Android chase-flag fix.
- **Visual Inspection:** Rendered and visually inspected 10 real-font Flutter/Skia PNG screenshots (`BarlowCondensed` & `Barlow` loaded via `FontLoader`), including unpaused live gameplay HUD and dusk/day pitch scenes. Fixed timing-bar overlap across the batsman's helmet (`h * 0.725` → `h * 0.665`), Career rank label (`Legend`), and Tournament singular `"1 Over"`.
- **Known Preview Limitations:**
  - `MaterialIcons` font is not loaded in headless golden tests, so Material icon glyphs render as small empty squares in the preview PNGs (real Android/Web release builds include the tree-shaken `MaterialIcons-Regular.otf`).
  - Chrome DevTools MCP could not attach for a live browser preview (`DevToolsActivePort ENOENT`).
  - `stadium_day.jpg`, `stadium_local.jpg`, and `mode_endless.jpg` retain V2 artwork because image-generation returned transient HTTP 503 capacity errors on those slots.
- **Physical Device Limitation:** No physical Android device was connected during development/packaging, so real-device FPS, speaker audio mix, touch ergonomics, gesture navigation bars, and in-place v2→v3 sideload upgrade must be verified by the owner before merging to `main` or creating a `v3.0.0` tag.
