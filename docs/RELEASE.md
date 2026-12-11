# Build and distribution

## Android

The app uses application ID `com.mydigi.emimitra.app`, minimum API 24, compile/target API 36, Java 17 and core-library desugaring. Keep the identifier stable after publishing. Changing the ID creates a separate installation; use Settings → Export backup in an earlier development installation, then Import backup in the new installation to transfer local records.

```sh
flutter pub get
flutter analyze
flutter test
flutter build apk --release
flutter build appbundle --release
```

The AAB is written to `build/app/outputs/bundle/release/app-release.aab`. Without signing configuration this is an unsigned validation artifact. Never publish a debug-signed build.

After removing a native SDK, run `flutter clean` and `flutter pub get` before rebuilding. Incremental iOS output can retain old embedded frameworks even after the dependency is removed; inspect the final app package. The Android files named `EMI-Mitra-1.0.0-2-no-ads.*` in `output/release/` predate the `mydigi` package rename; rebuild with the commands above to use the current identifier.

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

In Xcode select your development team. The app bundle identifier is `com.mydigi.emimitra.app` in Debug, Profile and Release; the test target uses `com.mydigi.emimitra.app.RunnerTests`. The iOS deployment minimum is 14.0, matching the file-picker plugin. Recheck dependency minimums when upgrading. Configure provisioning and archive. For a signed distributable archive:

```sh
flutter build ipa --release --dart-define=STORE_URL=https://YOUR_ACTUAL_STORE_LISTING
```

No Apple certificates or developer team credentials are created by this project. Verify sharing popovers on iPad, print/save destinations, Hindi text, backup exclusion and notifications on a physical iPhone. Store submission may require newer Xcode than the local build machine.

## Store configuration

This release contains no ads, advertising SDKs, analytics, remote crash reporting or billing. The Android release has no internet or advertising ID permission. Debug/profile builds retain internet access for Flutter development tools.

In Play Console select **No** for Contains ads and advertising ID use for this build. Follow [PRIVACY.md](PRIVACY.md) for Data safety and privacy publication. Fill in the publisher name, support email and publication date in [PRIVACY_POLICY.md](PRIVACY_POLICY.md), publish it on a public HTTPS webpage, and add the real publisher/contact details to the in-app policy before submission. No ad account or consent configuration is needed.

- `STORE_URL`: a real published platform listing for Rate app and Share app. Omit until published.

Local notifications use inexact scheduling, no exact-alarm permission, and generic private content. Due-day reminders are scheduled for 09:00 in the device time zone. OEM battery controls and notification denial can prevent delivery. The app schedules the nearest 60 future reminders to respect iOS limits, resyncs at startup and after ledger changes; opening the app replenishes the queue. Reopen after a time-zone change to refresh scheduled times.

## Manual release QA

Test offline calculation and restart persistence, zero-interest and maximum supported inputs, early payoff, yearly schedules, import cancellation/corrupt backups, notification denial, due reminder delivery/reboot, PDF save/share to WhatsApp, dark mode and Hindi, phone/tablet landscape and larger accessibility text. Inspect the release manifest and resolved dependencies to confirm there is no advertising SDK or advertising ID permission. Perform release-mode testing separately from debug; store approval and device-specific behavior are external to unit tests.
