# EMI Mitra – Loan & Interest Calculator

Android package name and iOS bundle ID: `com.emimitra.app`.

**Calculate Smart. Plan Better.** An offline Android/iOS Flutter app in English and Hindi, with 27 working calculators, local loan records, reports, reminders, and consent-gated AdMob test integration. No account, backend, Firebase, or paid calculation API.

## Run

```sh
flutter pub get
flutter run --dart-define=ENABLE_ADS=false
```

Enable Google's sample ads by omitting `ENABLE_ADS=false`. All calculations and local records work without a network. Android requires API 24+ and iOS requires 14.0+. Ads and platform store links need a connection.

This workspace was implemented with Flutter **3.44.8 stable / Dart 3.12.2**. The global SDK has local changes; `flutter upgrade` refused to overwrite them. Upgrade a clean SDK to the latest stable separately, then rerun analysis and tests. `pubspec.lock` is committed for reproducibility. `image` is intentionally pinned to 4.5.4 because newer image 4.11 uses an archive API incompatible with the dependency constraints of notifications 21. The latter supports this project's Android API 36 toolchain.

## Features

- EMI, home/personal/car/bike/education loans, comparison of two or three offers, prepayment with reduced EMI or tenure, and income-based eligibility.
- Simple, compound, monthly, daily, yearly, rupees-per-100 and date-to-date interest. Traditional default example: 10,000 at 2 per 100 monthly for 6 months produces 1,200 interest and 11,200 total.
- SIP, FD, RD, lump sum, PPF, investment return/CAGR and inflation. Every projection states its assumptions.
- GST addition/removal, discount, percentage, profit/loss.
- Interactive principal/interest donut, repayment and outstanding-balance charts; monthly/yearly paginated schedules.
- SQLite loan tracker with partial payments, due status, notes, optional mobile numbers, local reminders and statements. Currency is captured per loan; currencies are never combined or converted.
- Automatically saved calculations, search/type filters, favorites, deletion and edit/recalculate. A calculator session updates its history record instead of adding a record for each slider tick. Opening a history item starts a new calculation session.
- Offline PDF creation with only Save PDF and Share PDF actions, using the document picker and native share sheet. Hindi labels are shaped by Flutter before embedding in PDF, avoiding broken Indic glyphs.
- JSON backup export/import with schema and financial validation before transactional replacement. Separate confirmation for destructive actions.
- Light/dark/system themes, bundled Noto fonts, Hindi/English, Indian/international grouping and eight currencies.

## Structure

`lib/app/` contains the Riverpod application and GoRouter navigation. `lib/core/` contains the reusable input/card/chart components, theme/localization, SQLite repository, finance engines, notifications and ads. `lib/features/` contains dashboard/catalog, shared calculator rendering and schedules, comparison, tracker, history/favorites, reporting and settings. Declarative calculator definitions share one calculation screen and pure calculation engine, avoiding divergent formulas between loan-specific screens. Business calculations contain no platform calls. Records never enter ad requests or logs.

Key files:

- `lib/core/utils/finance.dart`: arithmetic, monetary bounds, date conventions and schedules.
- `lib/core/utils/calculation.dart`: validated calculator inputs and results.
- `lib/core/constants/calculators.dart`: calculator catalog and input definitions.
- `lib/features/loan_tracker/loan_record.dart`: payment allocation and daily interest.
- `lib/core/database/app_database.dart`: schema version 2 and additive migrations.
- `lib/features/reports/report_service.dart`: multilingual report generation and sharing.

## Branding and startup

The circular logo is shared by the launcher, dashboard, Settings/About and PDF headers. `lib/core/widgets/app_logo.dart` is the reusable Flutter widget. Native Android/iOS launch screens show the same artwork in light and dark mode; `lib/app/bootstrap.dart` keeps a branded splash visible while local preferences and SQLite open, then enters the dashboard without a fixed delay. Storage failures offer a retry and never replace user records. Run `python3 tool/generate_branding.py` (Pillow required) to regenerate platform icons and launch images from `design/app-icon-circular.png`.

Native launch configuration follows the [Flutter Android splash guide](https://docs.flutter.dev/platform-integration/android/splash-screen), [Android icon safe-area guidance](https://developer.android.com/develop/ui/views/launch/splash-screen#dimensions) and [Flutter iOS launch guide](https://docs.flutter.dev/platform-integration/ios/launch-screen).

## Calculation conventions

See [docs/CALCULATIONS.md](docs/CALCULATIONS.md). Defaults are examples, not current bank quotes. Inputs and results use explicit finite limits. Financial ledger amounts are rounded to two minor-unit digits; display currency does not change calculation precision. PPF is an annual-deposit illustration, not an account administration tool. Education loans assume the repayment phase with no moratorium or capitalized grace-period interest.

## Validate

```sh
flutter analyze
flutter test
flutter test integration_test/offline_flow_test.dart -d DEVICE_ID --dart-define=ENABLE_ADS=false
```

Tests cover every formula and calculator's defaults, cent reconciliation, zero rates, prepayment, leap dates, payment allocation, SQLite backup validation, actual schema migration, navigation, bilingual UI, small screens and reports. The report test writes English/Hindi QA samples to ignored `output/pdf/`. Device tests use a separate test database and do not overwrite personal app records.

## Android and iOS releases

See [docs/RELEASE.md](docs/RELEASE.md) for signing, build commands, AdMob consent setup, target SDK sources, and checks requiring a real device. Release builds without `android/key.properties` are **unsigned**; they do not silently use a debug signing key. You must configure your own Play/App Store identities, keys and consent messages before distribution.

Store listing and screenshot copy: [docs/STORE_LISTING.md](docs/STORE_LISTING.md). Privacy template and advertising data-safety guidance: [docs/PRIVACY.md](docs/PRIVACY.md).

`STORE_URL` enables the Rate app link and adds the published listing URL to Share app. This action is deliberately unavailable until there is a real listing. Remove Ads has an entitlement hook; no fake purchase button or payment flow is presented. Rewarded ads are an opt-in service hook with no features locked behind ads. Interstitials default off and, when enabled, only run at a natural break after five calculator visits with a ten-minute minimum interval.

## Privacy

Financial data stays in SQLite/SharedPreferences in the app sandbox. OS cloud/device-transfer backups are disabled on Android; app data directories are excluded from iOS backup. Exported files are unencrypted and are under the user's control. Notifications omit names and amounts. No contacts, location, camera or microphone permissions are requested. Google advertising SDK data practices are disclosed separately. SQLite itself is not encrypted; device encryption and the OS sandbox protect data at rest.

> This application is intended for informational and educational purposes only. Calculation results are estimates and may differ from actual bank or lender calculations. This application does not provide financial advice or lending services.
