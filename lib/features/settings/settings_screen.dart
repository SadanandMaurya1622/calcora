import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/localization/strings.dart';
import '../../core/services/reminders.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/app_logo.dart';
import '../reports/report_service.dart';
import '../loan_tracker/tracker_screen.dart';
import 'settings_model.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    Widget select<T>(
      String title,
      T value,
      Map<T, String> values,
      String key,
    ) => Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: DropdownButtonFormField<T>(
        key: ValueKey('$key-$value'),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: context.tr(title)),
        items: values.entries
            .map(
              (e) => DropdownMenuItem(
                value: e.key,
                child: Text(context.tr(e.value)),
              ),
            )
            .toList(),
        onChanged: (v) => guard(context, () => controller.update(key, v)),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: PageBody(
        children: [
          Row(
            children: [
              const AppLogo(size: 64),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      appName,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(context.tr(tagline)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Surface(
            child: Column(
              children: [
                select('Language', s.language, {
                  'en': 'English',
                  'hi': 'Hindi',
                }, 'language'),
                select('Appearance', s.theme, {
                  'system': 'System',
                  'light': 'Light',
                  'dark': 'Dark',
                }, 'theme'),
                select('Currency', s.currency, {
                  for (final code in [
                    'INR',
                    'USD',
                    'EUR',
                    'GBP',
                    'JPY',
                    'AED',
                    'CAD',
                    'AUD',
                  ])
                    code: code,
                }, 'currency'),
                Text(
                  context.tr(
                    'Currency changes formatting only; no conversion.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 18),
                select('Number format', s.indian, {
                  true: 'Indian',
                  false: 'International',
                }, 'indian'),
                select('Default interest frequency', s.frequency, {
                  0: 'Daily',
                  1: 'Monthly',
                  2: 'Yearly',
                }, 'frequency'),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('Notifications')),
                  value: s.notifications,
                  onChanged: (v) => guard(context, () async {
                    if (v &&
                        !await ReminderService.instance.requestPermission()) {
                      if (context.mounted) {
                        toast(
                          context,
                          'Notification permission was not granted.',
                        );
                      }
                      return;
                    }
                    await controller.update('notifications', v);
                    await syncReminders(ref);
                  }),
                ),
              ],
            ),
          ),
          const SectionTitle('Local data'),
          Surface(
            padding: 0,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.file_upload_outlined),
                  title: Text(context.tr('Export backup')),
                  onTap: () => guard(context, () async {
                    final json = await ref.read(databaseProvider).export(s);
                    await FilePicker.saveFile(
                      fileName: 'emi-mitra-backup.json',
                      bytes: Uint8List.fromList(utf8.encode(json)),
                      mimeType: 'application/json',
                    );
                  }),
                ),
                ListTile(
                  leading: const Icon(Icons.file_download_outlined),
                  title: Text(context.tr('Import backup')),
                  onTap: () => _import(context, ref),
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline),
                  title: Text(context.tr('Clear application data')),
                  onTap: () => guard(context, () async {
                    if (!await confirm(context, 'Clear application data')) {
                      return;
                    }
                    await ReminderService.instance.clear();
                    await ref.read(databaseProvider).clear();
                    await ref.read(databaseProvider).db.execute('VACUUM');
                    await controller.replace(const AppSettings());
                    ref.invalidate(historyProvider);
                    ref.invalidate(loansProvider);
                    ref.invalidate(paymentsProvider);
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            context.tr(
              'Backups contain private financial records. Keep them safe.',
            ),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
          Surface(
            padding: 0,
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.share_outlined),
                  title: Text(context.tr('Share app')),
                  onTap: () => guard(
                    context,
                    () => ReportService.shareText(
                      context,
                      'EMI Mitra – Loan & Interest Calculator\n${context.tr(tagline)}\n${const String.fromEnvironment('STORE_URL')}',
                    ),
                  ),
                ),
                if (const String.fromEnvironment('STORE_URL').isNotEmpty)
                  ListTile(
                    leading: const Icon(Icons.star_outline),
                    title: Text(context.tr('Rate app')),
                    onTap: () => guard(context, () async {
                      if (!await launchUrl(
                        Uri.parse(const String.fromEnvironment('STORE_URL')),
                        mode: LaunchMode.externalApplication,
                      )) {
                        throw StateError('Store unavailable');
                      }
                    }),
                  ),
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: Text(context.tr('Privacy policy')),
                  onTap: () => _legal(
                    context,
                    'Privacy policy',
                    s.language == 'hi' ? privacyHi : privacyEn,
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.description_outlined),
                  title: Text(context.tr('Terms & conditions')),
                  onTap: () => _legal(
                    context,
                    'Terms & conditions',
                    '${context.tr(disclaimer)}\n\n${s.language == 'hi' ? 'दर्ज जानकारी की शुद्धता आपकी ज़िम्मेदारी है। स्थानीय डेटा और निर्यात की सुरक्षा करें। ब्याज, शुल्क और कर की पुष्टि अपने ऋणदाता से करें।' : 'You are responsible for the accuracy of inputs and the security of your device and exported files. Confirm rates, fees, taxes and repayment terms with your financial institution.'}',
                  ),
                ),
                ListTile(
                  leading: const AppLogo(size: 32),
                  title: Text(context.tr('About EMI Mitra')),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'EMI Mitra',
                    applicationIcon: const AppLogo(size: 56),
                    applicationVersion: '1.0.0',
                    applicationLegalese: context.tr(tagline),
                    children: [
                      const SizedBox(height: 16),
                      Text(context.tr(disclaimer)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            context.tr(disclaimer),
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    try {
      final file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: ['json'],
      );
      if (file == null) return;
      final length = await file.length();
      if (length == null || length > maxBackupBytes) {
        throw const FormatException('Too large');
      }
      final source = utf8.decode(await file.readAsBytes());
      AppDatabase.validateBackup(source);
      if (!context.mounted ||
          !await confirm(context, 'Replace local data with this backup?')) {
        return;
      }
      final settings = await ref.read(databaseProvider).import(source);
      await ref.read(settingsProvider.notifier).replace(settings);
      ref.invalidate(historyProvider);
      ref.invalidate(loansProvider);
      ref.invalidate(paymentsProvider);
      await syncReminders(ref);
      if (context.mounted) toast(context, 'Backup imported');
    } catch (_) {
      if (context.mounted) toast(context, 'Invalid backup file');
    }
  }

  void _legal(BuildContext context, String title, String body) =>
      showDialog<void>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(c.tr(title)),
          content: SingleChildScrollView(child: Text(body)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(c.tr('Close')),
            ),
          ],
        ),
      );
}

const privacyEn =
    'EMI Mitra works offline and contains no advertisements, advertising SDKs, analytics or remote crash reporting. No account or developer-operated backend is used.\n\nYour calculation inputs and history, loan and payment records, names, optional phone numbers, notes and settings stay on this device. They are used for calculations, records, reports and reminders. The app does not upload them or collect advertising identifiers. It does not access contacts, SMS, call logs, location, camera or microphone.\n\nRecords remain until you delete them, clear app storage or uninstall the app. Settings > Clear application data deletes calculation history and loan/payment records, resets settings and cancels reminders. Saved reports, exported backups and shared copies must be deleted separately. Operating-system backups are disabled for Android and excluded on iOS.\n\nExports and sharing happen only when you request them, using the file picker or share sheet. The receiving app, person or cloud service handles its copy under its own policies. Store links open outside EMI Mitra and are subject to the destination’s policies.\n\nLocal records use the device’s app storage protections. The app does not separately encrypt its database, reports or backup files. Protect your device and exported files.\n\nReminders are local and optional; notification permission is requested only when enabled. Notifications contain no person name or amount. Disable them in app or device settings.';
const privacyHi =
    'ईएमआई मित्र ऑफ़लाइन काम करता है। इसमें विज्ञापन, विज्ञापन SDK, उपयोग की निगरानी या सर्वर पर क्रैश रिपोर्ट भेजने की सुविधा नहीं है। कोई खाता या डेवलपर का बैकएंड नहीं है।\n\nआपकी गणना की जानकारी और इतिहास, उधार तथा भुगतान रिकॉर्ड, नाम, वैकल्पिक फ़ोन नंबर, टिप्पणियाँ और सेटिंग्स इसी डिवाइस पर रहती हैं। इनका उपयोग गणना, रिकॉर्ड, रिपोर्ट और रिमाइंडर के लिए होता है। ऐप इन्हें अपलोड नहीं करता और विज्ञापन पहचानकर्ता एकत्र नहीं करता। यह संपर्क, SMS, कॉल लॉग, स्थान, कैमरा या माइक्रोफ़ोन का उपयोग नहीं करता।\n\nरिकॉर्ड आपके मिटाने, ऐप का स्टोरेज साफ़ करने या ऐप हटाने तक रहते हैं। सेटिंग्स > ऐप का डेटा मिटाएँ से गणना इतिहास, उधार और भुगतान रिकॉर्ड हटते हैं, सेटिंग्स रीसेट होती हैं और रिमाइंडर रद्द होते हैं। सहेजी गई रिपोर्ट, निर्यात किए गए बैकअप और साझा प्रतियाँ अलग से मिटानी होंगी। Android पर सिस्टम बैकअप बंद है और iOS पर ऐप डेटा उससे बाहर रखा गया है।\n\nनिर्यात और साझा करना केवल आपके अनुरोध पर फ़ाइल पिकर या शेयर शीट से होता है। प्राप्तकर्ता ऐप, व्यक्ति या क्लाउड सेवा अपनी नीति के अनुसार उस प्रति को संभालते हैं। स्टोर लिंक ईएमआई मित्र के बाहर खुलते हैं और संबंधित सेवा की नीति लागू होती है।\n\nस्थानीय रिकॉर्ड डिवाइस के ऐप स्टोरेज की सुरक्षा पर निर्भर हैं। ऐप डेटाबेस, रिपोर्ट और बैकअप फ़ाइलों को अलग से एन्क्रिप्ट नहीं करता। अपने डिवाइस और निर्यात की गई फ़ाइलों को सुरक्षित रखें।\n\nरिमाइंडर स्थानीय और वैकल्पिक हैं। सूचना की अनुमति चालू करने पर ही माँगी जाती है। सूचनाओं में नाम या राशि नहीं होती। इन्हें ऐप या डिवाइस की सेटिंग्स में बंद कर सकते हैं।';
