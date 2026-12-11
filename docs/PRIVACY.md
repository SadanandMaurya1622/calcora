# Privacy policy publication template and Data safety guidance

Publish a reachable HTTPS privacy page before submitting the app. Replace the publisher/contact fields with real details; this document is a template, not a claim that an entity has been established.

Publisher: [legal publisher name]
Contact: [monitored support email]
Effective date: [publication date]
Application: EMI Mitra – Loan & Interest Calculator

## Local information

Calculations, optional person names/phone numbers, notes, loan/payment records and preferences are stored in the device's app sandbox. No account or backend is used. The publisher does not receive these financial records. The application does not request contacts, location, camera or microphone access. Notification permission is optional and requested only when reminders are enabled.

Local records are retained until the user deletes them or removes the app. Clear application data removes database contents and preferences and cancels notifications. Android system backup and device-transfer inclusion are disabled; iOS application data is excluded from backup. Exported backup/report files are separate copies and must be deleted separately. JSON backups are unencrypted; users should keep them private.

## Sharing

PDF/text sharing and backup export are initiated by the user through native system interfaces. The receiving app or person controls its copy and may apply its own privacy policy. No silent sharing occurs.

## Advertising

The included Google Mobile Ads SDK can process IP addresses, device/advertising identifiers, app/ad interactions and diagnostics for advertising, measurement, fraud prevention and security. Approximate location can be inferred from an IP address even though the app requests no location permission. Financial calculator inputs, names, phone numbers, notes and balances are not supplied to the SDK.

Applicable consent is collected through Google's UMP before ad requests. Required privacy options are available in Settings. If ads cannot load, all financial features remain available. Review [Google's privacy policy](https://policies.google.com/privacy), [SDK data disclosure](https://developers.google.com/admob/android/privacy/play-data-disclosure) and [UMP guidance](https://developers.google.com/admob/flutter/privacy) against the exact SDK version and demand sources used in the distributed build.

## Notifications

Reminders are scheduled locally. They show only generic reminder text, no person name or financial amount. Users can disable them in the app or system settings.

## Terms summary

This application is intended for informational and educational purposes only. Calculation results are estimates and may differ from actual bank or lender calculations. This application does not provide financial advice or lending services.

Users should verify inputs, lender terms, taxes, compounding conventions and dates. Investment returns are not guaranteed. No bank, lender or investment provider is recommended solely on a calculated result. Store billing is not active in this version.

## Data safety submission worksheet

The developer must answer the Play Console questionnaire for the actual release configuration, not just the app's own database. An ad-enabled build should not be declared “collects no data” merely because calculations are offline. Review Google's current SDK disclosures for device/other IDs, app interactions, diagnostics and approximate location, purposes, sharing, encryption in transit and deletion rights. Document any mediation changes separately. App financial records are local-only unless the user explicitly exports/shares them; ensure no future analytics or crash reporting starts capturing inputs.

Verify the Ads declaration, target audience, financial features declaration and any required account-deletion response against actual features. There are no user accounts to delete; the app provides local deletion. Declare the product as a calculator/planning tool, not a lending service. This worksheet does not replace the publisher's review of applicable store rules and laws.
