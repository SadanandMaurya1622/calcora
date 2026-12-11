# Validation record

Validated on 11 December 2026 in this workspace using Flutter 3.44.8 stable, Dart 3.12.2, Android SDK 36 and Xcode 16.3.

- `flutter analyze`: no issues.
- `flutter test`: 66 tests passed (finance, all calculator defaults, dates, ledger, database, migrations, backup integrity, UI/navigation, localization, narrow layout, PDF generation).
- `flutter test integration_test/offline_flow_test.dart -d DEVICE_ID --dart-define=ENABLE_ADS=false`: 1 test passed on the connected Android 8.0/API 26 tablet. The test calculated an EMI, saved through native SQLite, closed/reopened the database, and verified persisted inputs. It used a separate disposable test database.
- Android debug APK built, installed and launched successfully on that device. Dashboard visually inspected.
- Android release App Bundle built successfully. It is unsigned pending publisher upload-key configuration.
- iOS release `Runner.app` built successfully with `--no-codesign`; deployment minimum is iOS 14. It has not been installed on a physical iPhone or submitted to App Store.
- English/Hindi sample repayment reports generated from the app's report code. All six pages were rendered and visually inspected. The schedule runs through the final installment with zero closing balance. Fixed column widths keep multi-page tables aligned. Hindi uses native Indic shaping and bundled fonts.

The Android native smoke run disabled ad requests. Live UMP regions, banner/native rendering, interstitial frequency across a long session, OS-delivered reminders, iOS runtime sharing/printing, and store submission need the manual checks in RELEASE.md. The integrated code uses Google's test IDs; there is no production ad account, billing product, signing credential or public store listing supplied here. Rate app becomes visible only with a real `STORE_URL`; Remove Ads billing remains a future entitlement integration as requested.

The installed global Flutter SDK contains unrelated local modifications. Its upgrade command was not forced. A clean latest-stable SDK should be used for the publisher's release qualification; the tested SDK/version above is the reproducible baseline.
