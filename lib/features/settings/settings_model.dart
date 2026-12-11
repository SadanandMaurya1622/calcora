import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart';

final preferencesProvider = Provider<SharedPreferences>(
  (ref) => throw StateError('Preferences not initialized'),
);
final settingsProvider = NotifierProvider<SettingsController, AppSettings>(
  SettingsController.new,
);

class AppSettings {
  const AppSettings({
    this.language = 'en',
    this.theme = 'system',
    this.currency = 'INR',
    this.indian = true,
    this.frequency = 1,
    this.notifications = false,
  });
  final String language, theme, currency;
  final bool indian, notifications;
  final int frequency;
  ThemeMode get themeMode => switch (theme) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
  String format(num value) => NumberFormat.currency(
    locale: indian ? 'en_IN' : 'en_US',
    name: currency,
    symbol:
        const {
          'INR': '₹',
          'USD': '\$',
          'EUR': '€',
          'GBP': '£',
          'JPY': '¥',
          'AED': 'AED ',
          'CAD': 'C\$',
          'AUD': 'A\$',
        }[currency] ??
        '$currency ',
    decimalDigits: 2,
  ).format(value);
  Map<String, dynamic> toJson() => {
    'language': language,
    'theme': theme,
    'currency': currency,
    'indian': indian,
    'frequency': frequency,
    'notifications': notifications,
  };
  factory AppSettings.fromJson(Map<String, dynamic> j) {
    if (!['en', 'hi'].contains(j['language']) ||
        !['system', 'light', 'dark'].contains(j['theme']) ||
        ![
          'INR',
          'USD',
          'EUR',
          'GBP',
          'JPY',
          'AED',
          'CAD',
          'AUD',
        ].contains(j['currency']) ||
        j['indian'] is! bool ||
        j['notifications'] is! bool ||
        ![0, 1, 2].contains(j['frequency'])) {
      throw const FormatException('Invalid settings');
    }
    return AppSettings(
      language: j['language'],
      theme: j['theme'],
      currency: j['currency'],
      indian: j['indian'],
      frequency: j['frequency'],
      notifications: j['notifications'],
    );
  }
}

class SettingsController extends Notifier<AppSettings> {
  @override
  AppSettings build() {
    final p = ref.read(preferencesProvider);
    return AppSettings(
      language: p.getString('language') ?? 'en',
      theme: p.getString('theme') ?? 'system',
      currency: p.getString('currency') ?? 'INR',
      indian: p.getBool('indian') ?? true,
      frequency: p.getInt('frequency') ?? 1,
      notifications: p.getBool('notifications') ?? false,
    );
  }

  Future<void> update(String key, dynamic value) async {
    await replace(AppSettings.fromJson({...state.toJson(), key: value}));
  }

  Future<void> replace(AppSettings value) async {
    final p = ref.read(preferencesProvider);
    for (final e in value.toJson().entries) {
      if (e.value is bool) {
        await p.setBool(e.key, e.value);
      } else if (e.value is int) {
        await p.setInt(e.key, e.value);
      } else {
        await p.setString(e.key, e.value);
      }
    }
    state = value;
  }
}
