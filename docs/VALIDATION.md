# Validation record

## mydigi package rename: 1.0.0+2

Validated on 11 December 2026:

- Android application ID/namespace and all iOS app configurations now use `com.mydigi.emimitra.app`; iOS test targets use `com.mydigi.emimitra.app.RunnerTests`.
- `flutter build apk --release`: succeeded. The initial `--no-pub` attempt encountered stale generated integration-test registration; the normal build command refreshed it and passed.
- `aapt dump badging build/app/outputs/flutter-apk/app-release.apk`: confirmed package `com.mydigi.emimitra.app` and launch activity `com.mydigi.emimitra.app.MainActivity`, version `1.0.0` / build `2`.
- `plutil -lint ios/Runner.xcodeproj/project.pbxproj ios/Runner/Info.plist`: passed. iOS and AAB artifacts were not rebuilt for this rename; earlier artifacts below retain the previous identifier.

## Ad-free release before the mydigi package rename: 1.0.0+2

Validated on 11 December 2026 using Flutter 3.44.8 stable, Dart 3.12.2 and Android SDK 36.

- `flutter pub get --offline`: removed the advertising plugin and its four WebView dependencies from the lockfile and generated plugin graph.
- `flutter analyze`: no issues.
- `flutter test --reporter expanded`: all 69 tests passed, including finance, calculator defaults, dates, ledger, database/migrations, backups, startup, navigation, localization, narrow layout and PDF generation.
- `flutter build appbundle --release`: built `build/app/outputs/bundle/release/app-release.aab` using the existing upload signing configuration. `jarsigner -verify` verified the signature; the self-signed upload certificate produces the expected trust-chain/timestamp warnings.
- `flutter build apk --release`: built `build/app/outputs/flutter-apk/app-release.apk`. `apksigner verify --verbose` verified its APK Signature Scheme v2 signature.
- Packaged APK permissions: notifications, boot completed, vibration and the app's signature-protected dynamic receiver permission. No internet, advertising ID, AdServices or network-state permissions remain.
- Scanned the AAB's manifest and DEX files: no advertising plugin, Google ads/consent class prefixes or internet/advertising permissions were found. The merged release manifest identifies `com.emimitra.app`, version name `1.0.0`, version code `2`, with no ad components.
- iOS Info.plist passed `plutil -lint`; advertising identifiers and Google ads/consent package pins were removed. The generated Swift package and native registrant no longer reference the advertising plugin.
- After `flutter clean`, `flutter build ios --release --no-codesign` with a UTF-8 locale succeeded. The final `build/ios/iphoneos/Runner.app` reports version `1.0.0` / build `2`, has no advertising/tracking plist keys, and embeds only objective_c, Flutter, App and printing frameworks. No Google ads or consent frameworks remain. This iOS build is unsigned and was not installed on a physical iPhone.
- Verified signed Android artifacts are saved in `output/release/EMI-Mitra-1.0.0-2-no-ads.aab` and `output/release/EMI-Mitra-1.0.0-2-no-ads.apk`, with SHA-256 checksums in the same directory.
- English and Hindi short descriptions are 78 and 79 characters respectively.
- `git diff --check`: no whitespace errors.

Use the documented normal release commands so generated plugin registration is refreshed after running tests.

## Earlier device and report validation

Before this change, the native SQLite integration test passed on an Android 8.0/API 26 tablet using a separate disposable database. A debug build was installed and its dashboard inspected. English/Hindi repayment reports were generated, and all six pages were visually reviewed with a zero closing balance. These physical-device and visual checks were not repeated for the ad removal.

OS-delivered reminders, physical iOS sharing, accessibility/device coverage and store submission still require the manual checks in [RELEASE.md](RELEASE.md). Rate app requires a real `STORE_URL`. Publisher name, public support email and privacy policy URL still need to be supplied before publication. No Play Console or store submission was performed.

The installed global Flutter SDK contains unrelated local modifications. Its upgrade command was not forced. A clean latest-stable SDK should be used for the publisher's release qualification; the tested SDK/version above is the reproducible baseline.
