# Privacy publication and Play Console declarations

The current release has no advertisements, advertising SDKs, analytics, remote crash reporting, accounts or developer-operated backend. Calculation and loan records stay on the device. PDF sharing and backup export happen only when the user selects a file destination or recipient.

## Publish the privacy policy

Use [PRIVACY_POLICY.md](PRIVACY_POLICY.md) as the public policy. Replace the publisher name, support email and effective date with real details. Confirm that the support-email retention terms match the publisher's actual practices.

Publish the policy at an active HTTPS URL that is publicly accessible without login or geographic restrictions. Use a webpage, not a PDF or a document that visitors can edit. Enter that URL in Play Console. The in-app English/Hindi policy is available in Settings; add the real publisher/contact information there before submission and keep its disclosures consistent with the public page.

Google requires developer/contact details, data handling, security, retention and deletion information in the policy, including for apps without data collection. See [Google Play User Data policy](https://support.google.com/googleplay/android-developer/answer/10144311?hl=en).

## Data safety worksheet for this release

| Play Console item | Answer for the current app |
| --- | --- |
| Contains ads | No |
| Uses advertising ID | No |
| Collects user data off device | No |
| Shares user data under the Data safety definition | No; exports and sharing occur only through explicit user actions with a chosen destination |
| Allows account creation | No |
| Data deletion | Individual record deletion, Settings > Clear application data, Android storage clearing or uninstall; exported/shared copies must be deleted separately |

These answers apply to the current build. Google excludes purely local processing from data collection and provides a sharing exception for specific, expected user-initiated transfers. Review [the Data safety definitions](https://support.google.com/googleplay/android-developer/answer/10787469?hl=en) if the implementation changes. Do not describe local records as encrypted by the app: the database and exported files have no additional app-level encryption. No account-deletion website is needed for account creation because the app has no accounts.

All active distributed versions must be considered when completing the listing's Data safety declaration. If an older version with advertising is still available to users in a release track, review its practices as well before changing the declaration.

## Local records, permissions and security

- Inputs, calculation history, names, optional manually entered phone numbers, notes, loan/payment records and preferences are stored in the app's private storage.
- The app requests no contacts, location, SMS, call log, camera or microphone access. Android release builds have no internet or advertising ID permission. Debug/profile internet permission is only for Flutter tooling.
- Notification permission is optional. Reminders are local and contain generic text without names or amounts.
- Local records remain until deletion or removal of the app. Clear application data deletes financial/history records, resets preferences and cancels reminders.
- Android system backup/device transfer inclusion is disabled; iOS app data is excluded from backup. User-created exports and shared copies are separate and must be deleted separately.
- Database and export files are not separately encrypted by the app. Device storage protection and the operating-system sandbox protect local records.

## Financial features

Declare the actual calculator/planning and personal record-keeping features. The app does not offer loans, loan applications, payments or financial advice. Results are estimates, and investment returns are not guaranteed. No subscription or in-app purchase is implemented.

Before submission, verify the target audience, financial features declaration, public support contact and privacy URL against the actual release. These publisher details cannot be inferred from the app's source code.
