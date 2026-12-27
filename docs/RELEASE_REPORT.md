# Release Report — CricketMania v1.0.0

Date: 2026-12-27

## Build Summary

- **Application ID:** `com.vedant.cricketmania`
- **Version:** `1.0.0+1` (`versionCode` 2001 for `arm64-v8a`, 1001 for `armeabi-v7a`)
- **Target SDK:** Android 36 (Android 16)
- **Minification & Resource Shrinking:** Enabled (R8 + `shrinkResources`)
- **Icon Tree-Shaking:** MaterialIcons reduced from 1,645,184 bytes to 6,952 bytes (99.6% reduction)
- **Tracked Source & Assets Size:** ~0.74 MB

## Verified Delivery APKs

Located in `D:\CricketMania\release-delivery\` (excluded from Git):

| File | ABI | Size | SHA-256 |
|---|---|---:|---|
| `CricketMania-v1.0.0-arm64.apk` | `arm64-v8a` | 18.30 MB | `8ADA3BC30ED8C6B7142D02E7015B9357D37F9C3A27BBD0D08A71D2576D913C24` |
| `CricketMania-v1.0.0-armv7.apk` | `armeabi-v7a` | 15.88 MB | `BB612320122A52207E796904E3DAC5D7A45277DA2F55125A5E41ABB531F203DF` |

## Signing Verification

Verified via Android SDK `apksigner` (build-tools 36.0.0):
- **Signer DN:** `CN=CricketMania, OU=Mobile, O=VedantVanga06, L=Hyderabad, ST=TS, C=IN`
- **Certificate SHA-256:** `a82fcae36044c2a70f3dd364192b1e308ca47803d88db6e5da78cff6a99a7f08`
- **Certificate SHA-1:** `fbc3220dcf936bf5718e089749c7882cd7706e5a`
- Keystore stored **outside** the repository at `C:\Users\shree\.cricketmania-signing\cricketmania-release.jks`.
- Credentials stored only in gitignored `android/key.properties`.

## Security & Privacy Audit (`aapt2 dump badging`)

Permissions declared in merged release APK:
- `com.vedant.cricketmania.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION` (standard AndroidX internal permission only)

Confirmed absent:
- No `INTERNET` permission
- No external storage permissions
- No location, camera, microphone, or contacts permissions
- No ad/analytics/tracking SDKs
- No signing keys, passwords, or `.env` files tracked by Git

## Future Updates

Keep a secure backup of `C:\Users\shree\.cricketmania-signing\cricketmania-release.jks` and `android/key.properties`. Increment `version:` in `pubspec.yaml` (e.g., `1.0.1+2`) and rebuild using the same keystore so Android allows seamless in-place updates.
