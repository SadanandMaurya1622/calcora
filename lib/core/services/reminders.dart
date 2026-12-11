import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../database/app_database.dart';
import '../localization/strings.dart';
import '../../features/settings/settings_model.dart';
import '../../features/loan_tracker/loan_record.dart';

class ReminderService {
  ReminderService._();
  static final instance = ReminderService._();
  final plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  Future<void> initialize() async {
    if (_ready) return;
    tzdata.initializeTimeZones();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    _ready = true;
  }

  Future<bool> requestPermission() async {
    await initialize();
    if (Platform.isAndroid) {
      return await plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    if (Platform.isIOS) {
      return await plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.requestPermissions(alert: true, badge: true, sound: true) ??
          false;
    }
    return false;
  }

  Future<void> clear() async {
    await initialize();
    await plugin.cancelAll();
  }

  Future<void> sync(AppDatabase db, AppSettings settings) async {
    await initialize();
    await plugin.cancelAll();
    if (!settings.notifications) return;
    // iOS supports at most 64 pending requests. Keep the nearest 60.
    final records = await db.loans();
    var id = 0;
    for (final loan in records) {
      if (!loan.reminder) continue;
      final balance = ledgerBalance(
        loan,
        await db.payments(loan.id),
        DateTime.now(),
      );
      if (balance.outstanding <= 0) continue;
      final due = tz.TZDateTime(
        tz.local,
        loan.due.year,
        loan.due.month,
        loan.due.day,
        9,
      );
      if (!due.isAfter(tz.TZDateTime.now(tz.local))) continue;
      await plugin.zonedSchedule(
        id: ++id,
        title: 'EMI Mitra',
        body: translate('Payment reminder', settings.language),
        scheduledDate: due,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'loan_due',
            'Payment reminders',
            channelDescription: 'Private reminders for loan due dates',
            importance: Importance.defaultImportance,
            visibility: NotificationVisibility.private,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: loan.id,
      );
      if (id >= 60) break;
    }
  }
}
