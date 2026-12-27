# Release Report — CricketMania v2.0.0

Date: 2026-12-27
Branch: `feature/v2-game-overhaul` (awaiting owner review before merging to `main` & tagging `v2.0.0`)

## Build & Upgrade Verification

- **Application ID:** `com.vedant.cricketmania` (preserved from v1.0.0)
- **Version:** `2.0.0+2`
  - `arm64-v8a`: `versionCode='2002'` (> v1.0.0 `2001`)
  - `armeabi-v7a`: `versionCode='1002'` (> v1.0.0 `1001`)
- **Signing Certificate SHA-256:** `a82fcae36044c2a70f3dd364192b1e308ca47803d88db6e5da78cff6a99a7f08` (exact match with v1.0.0 — supports seamless in-place upgrade without uninstalling or losing progress!)
- **Minification & Resource Shrinking:** Enabled (R8 + `shrinkResources`) with **narrowed** Play Core `-dontwarn` rules (11 exact classes, no wildcard).
- **Icon Tree-Shaking:** MaterialIcons reduced from 1,645,184 bytes to 7,460 bytes (99.5% reduction).

## Verified Delivery APKs

Saved in `D:\CricketMania\release-delivery-v2\` (v1.0.0 `release-delivery\` untouched; both excluded from Git):

| File | ABI | Size | `versionCode` | SHA-256 |
|---|---|---:|---:|---|
| `CricketMania-v2.0.0-arm64.apk` | `arm64-v8a` | **19.23 MB** | `2002` | `E4CB106E44D6F124024C232FAA2FE9D2B9B385DF1B2BD58C79571297E53CB842` |
| `CricketMania-v2.0.0-armv7.apk` | `armeabi-v7a` | **16.90 MB** | `1002` | `09AD4D776206CBE578F23CE4578D9E6C9130C56EEB48EB0BFBAC65D19E72333B` |

## Size Delta vs v1.0.0

- `arm64-v8a`: 18.30 MB → **19.23 MB** (+0.93 MB including 10 original raster illustrations + upgraded 22.05 kHz audio + stadium ambience!)
- `armeabi-v7a`: 15.88 MB → **16.90 MB** (+1.02 MB)

## Permissions Audit (`aapt2 dump badging`)

Only `com.vedant.cricketmania.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` declared. Zero internet, storage, location, camera, microphone, contacts, ads, or analytics SDKs.

## Verification & Quality Gates

- `dart format`: Clean (48 files formatted).
- `flutter analyze`: **No issues found!**
- `flutter test --reporter expanded`: **38 / 38 passed** (rules, balance simulation, ball/animation state machine, v1→v2 save migration, duplicate reward prevention, 320px/360px layout overflow checks across all key screens).
- `flutter build web --release`: Succeeded cleanly (Wasm dry run passed).
- **Visual Inspection:** Inspected all 10 source illustrations + rendered & visually inspected 10 Flutter/Skia PNG screenshots (fixing 5 layout/perspective/silhouette issues in V2.1 pass). Chrome DevTools MCP could not attach live (`DevToolsActivePort ENOENT` — Chrome remote debugging not enabled on host).
- **Physical Device Limitation:** No physical Android device was connected during the build, so real-device FPS, speaker audio mix, touch ergonomics, and live sideload install over v1.0.0 should be tested by the owner on device before merging/tagging.
