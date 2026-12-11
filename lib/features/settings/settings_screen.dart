import 'dart:convert';
import 'dart:typed_data';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/constants/app_constants.dart';
import '../../core/database/app_database.dart';
import '../../core/localization/strings.dart';
import '../../core/services/ads.dart';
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
                ValueListenableBuilder(
                  valueListenable: AdService.instance.privacyRequired,
                  builder: (c, required, _) => required
                      ? ListTile(
                          leading: const Icon(Icons.privacy_tip_outlined),
                          title: Text(c.tr('Advertising privacy choices')),
                          onTap: () =>
                              guard(c, AdService.instance.privacyOptions),
                        )
                      : const SizedBox.shrink(),
                ),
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
    'Your calculations, loan records, names, optional phone numbers, notes and settings stay on this device. No account, backend or financial-data upload is used. The app does not access contacts, location, camera or microphone.\n\nExports and native sharing happen only when you request them. Files you share are then subject to the receiving app’s policies. Backups are unencrypted: store them securely. Clear application data deletes the local database records and settings; exported files must be deleted separately. Operating-system backups are disabled for Android and excluded on iOS.\n\nGoogle Mobile Ads may process IP addresses, device and advertising identifiers, ad interactions and diagnostics for advertising, fraud prevention and measurement. Financial input and loan records are never supplied to the advertising SDK. Required consent is requested before ads, and applicable privacy choices can be changed in Settings. Calculators work without an internet connection and when ads cannot load.\n\nReminders are local and optional; permission is requested only when enabled. Notifications contain no person name or amount.\n\nGoogle privacy policy: https://policies.google.com/privacy';
const privacyHi =
    'आपकी गणनाएँ, उधार रिकॉर्ड, नाम, वैकल्पिक फ़ोन नंबर, टिप्पणियाँ और सेटिंग्स इसी डिवाइस पर रहती हैं। कोई खाता, बैकएंड या वित्तीय डेटा अपलोड नहीं है। ऐप संपर्क, स्थान, कैमरा या माइक्रोफ़ोन का उपयोग नहीं करता।\n\nनिर्यात और साझा करना केवल आपके अनुरोध पर होता है। साझा फ़ाइल पर प्राप्तकर्ता ऐप की नीति लागू होती है। बैकअप एन्क्रिप्ट नहीं है; सुरक्षित रखें। ऐप डेटा मिटाने पर स्थानीय रिकॉर्ड और सेटिंग्स हटती हैं; निर्यात की गई फ़ाइलें अलग से हटाएँ। Android पर सिस्टम बैकअप बंद है और iOS पर ऐप डेटा उससे बाहर रखा गया है।\n\nGoogle Mobile Ads विज्ञापन, धोखाधड़ी रोकथाम और मापन के लिए आईपी पता, डिवाइस तथा विज्ञापन पहचानकर्ता, विज्ञापन गतिविधि और निदान डेटा संसाधित कर सकता है। वित्तीय जानकारी विज्ञापन SDK को नहीं दी जाती। आवश्यक सहमति विज्ञापनों से पहले ली जाती है और गोपनीयता विकल्प सेटिंग्स में बदले जा सकते हैं। कैलकुलेटर इंटरनेट के बिना भी चलते हैं।\n\nरिमाइंडर स्थानीय और वैकल्पिक हैं। अनुमति चालू करने पर ही माँगी जाती है। सूचनाओं में नाम या राशि नहीं होती।\n\nGoogle गोपनीयता नीति: https://policies.google.com/privacy';
