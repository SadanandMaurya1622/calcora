# Build and distribution

## Android

The app uses application ID `com.emimitra.app`, minimum API 24, compile/target API 36, Java 17 and core-library desugaring. Keep the identifier stable after publishing. Changing the ID creates a separate installation; use Settings → Export backup in an earlier development installation, then Import backup in the new installation to transfer local records.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --debug --dart-define=ENABLE_ADS=false
flutter build appbundle --release
```

The AAB is written to `build/app/outputs/bundle/release/app-release.aab`. Without signing configuration this is an unsigned validation artifact. Never publish a debug-signed build.

Generate an upload key on your own machine, store it privately, and configure Play App Signing. Create ignored `android/key.properties`:

```properties
storeFile=/absolute/private/path/emi-mitra-upload.jks
storePassword=YOUR_PRIVATE_PASSWORD
keyAlias=upload
keyPassword=YOUR_PRIVATE_PASSWORD
```

Example key-generation command (supply passwords interactively):

```sh
keytool -genkeypair -v -keystore /private/path/emi-mitra-upload.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Do not commit keys or passwords. With the file present, the release build uses the release signing configuration automatically. Use Play internal testing, review the pre-launch report, check 16 KB page-size compatibility, tablet layouts and large fonts. Increment `version` in `pubspec.yaml` for each upload.

Google's official [target API requirements](https://support.google.com/googleplay/android-developer/answer/11926878) were checked on 11 December 2026: new mobile apps and updates require API 36 from 31 August 2026. Recheck before uploading, as these requirements change annually.

## iOS

Use current stable Flutter, compatible Xcode, CocoaPods and an Apple developer account. This project uses Flutter's Swift Package Manager integration; Printing also needs CocoaPods. A UTF-8 shell locale is required by CocoaPods:

```sh
export LANG=en_US.UTF-8
export LC_ALL=en_US.UTF-8
flutter pub get
flutter build ios --release --no-codesign
open ios/Runner.xcworkspace
```

In Xcode select your development team. The app bundle identifier is `com.emimitra.app` in Debug, Profile and Release; the test target uses `com.emimitra.app.RunnerTests`. The iOS deployment minimum is 14.0, matching the file-picker plugin. Recheck dependency minimums when upgrading. Configure provisioning and archive. For a signed distributable archive:

```sh
flutter build ipa --release --dart-define=STORE_URL=https://YOUR_ACTUAL_STORE_LISTING
```

No Apple certificates or developer team credentials are created by this project. Verify sharing popovers on iPad, print/save destinations, Hindi text, backup exclusion, notifications, and ad-consent behavior on a physical iPhone. Store submission may require newer Xcode than the local build machine.

## Advertising and store configuration

Google's [sample ad IDs](https://developers.google.com/admob/flutter/test-ads) are used throughout development. Dart ad unit IDs and caps are centralized in `lib/core/services/ads.dart`; platform-required test application IDs are in AndroidManifest and Info.plist. Replace both application metadata and ad unit IDs with your real account configuration before launch. Never click production ads while testing.

Configure published privacy messages in AdMob. The app refreshes UMP consent at launch, displays required forms, checks `canRequestAds()` before initializing ads, and provides required privacy options in Settings. See [Google UMP Flutter guidance](https://developers.google.com/admob/flutter/privacy). A consent failure or timeout leaves calculations and records usable with no ads. No analytics SDK is added. Update SKAdNetwork identifiers if required for your chosen iOS ad demand; do not add tracking permission unless your actual data practices require it and the flow is implemented.

- `ENABLE_ADS=false`: no SDK initialization or placements; useful for offline validation.
- `ENABLE_INTERSTITIALS=true`: enables the capped natural-break interstitial service. Default false.
- `STORE_URL`: a real published platform listing for Rate app and Share app. Omit until published.
- Future Remove Ads: connect a verified/restored billing entitlement to `AdService.removed`. Billing, product IDs and server verification are intentionally not fabricated.
- Rewarded ads: optional service hook; all existing features remain free and accessible.

Local notifications use inexact scheduling, no exact-alarm permission, and generic private content. Due-day reminders are scheduled for 09:00 in the device time zone. OEM battery controls and notification denial can prevent delivery. The app schedules the nearest 60 future reminders to respect iOS limits, resyncs at startup and after ledger changes; opening the app replenishes the queue. Reopen after a time-zone change to refresh scheduled times.

## Manual release QA

Test offline calculation and restart persistence, zero-interest and maximum supported inputs, early payoff, yearly schedules, import cancellation/corrupt backups, notification denial, due reminder delivery/reboot, PDF save/print/share to WhatsApp, dark mode and Hindi, phone/tablet landscape and larger accessibility text. Check UMP consent required/not-required/denied flows and no-fill ads. Perform release-mode testing separately from debug; store approval, signing and live ad delivery are external to unit tests.
