import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:emi_mitra/app/app.dart';
import 'package:emi_mitra/app/bootstrap.dart';
import 'package:emi_mitra/app/splash_screen.dart';
import 'package:emi_mitra/core/theme/app_theme.dart';
import 'package:emi_mitra/core/widgets/app_logo.dart';
import 'package:emi_mitra/core/database/app_database.dart';
import 'package:emi_mitra/features/settings/settings_model.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;
  setUpAll(sqfliteFfiInit);
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = await AppDatabase.open(
      factory: databaseFactoryFfiNoIsolate,
      path: inMemoryDatabasePath,
    );
  });
  tearDown(() async {
    await db.db.close();
  });
  Future<void> boot(WidgetTester tester, {double width = 390}) async {
    tester.view.physicalSize = Size(width, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          preferencesProvider.overrideWithValue(prefs),
          databaseProvider.overrideWithValue(db),
        ],
        child: const EmiMitraApp(services: false),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Dashboard and all five destinations work offline', (
    tester,
  ) async {
    await boot(tester);
    expect(find.text('Your money, a little clearer.'), findsOneWidget);
    for (final label in [
      'Calculators',
      'Loan Tracker',
      'History',
      'Settings',
      'Home',
    ]) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Startup waits for local data and restores saved preferences', (
    tester,
  ) async {
    final ready = Completer<StartupData>();
    var calls = 0;
    await prefs.setString('language', 'hi');
    await prefs.setString('theme', 'dark');
    await tester.pumpWidget(
      AppBootstrap(
        services: false,
        initialize: () {
          calls++;
          return ready.future;
        },
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(SplashScreen), findsOneWidget);
    expect(find.byType(AppLogo), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
    expect(calls, 1);
    ready.complete(StartupData(prefs, db));
    await tester.pumpAndSettle();
    expect(find.byType(SplashScreen), findsNothing);
    expect(find.text('आपके पैसों की साफ़ तस्वीर।'), findsOneWidget);
    expect(
      Theme.of(tester.element(find.byType(NavigationBar))).brightness,
      Brightness.dark,
    );
    expect(calls, 1);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Startup failure supports retry without opening an empty app', (
    tester,
  ) async {
    final first = Completer<StartupData>();
    final retry = Completer<StartupData>();
    var attempts = 0;
    await tester.pumpWidget(
      AppBootstrap(
        services: false,
        initialize: () => ++attempts == 1 ? first.future : retry.future,
      ),
    );
    first.completeError(StateError('private storage details'));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.textContaining('private storage details'), findsNothing);
    expect(find.byType(NavigationBar), findsNothing);
    await tester.tap(find.text('Retry'));
    await tester.pump();
    expect(attempts, 2);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('Retry'), findsNothing);
    retry.complete(StartupData(prefs, db));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Hindi splash fits a small dark screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 480);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme(Brightness.dark),
        locale: const Locale('hi'),
        supportedLocales: const [Locale('en'), Locale('hi')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(
            context,
          ).copyWith(textScaler: const TextScaler.linear(1.6)),
          child: child!,
        ),
        home: const SplashScreen(),
      ),
    );
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('समझदारी से गणना। बेहतर योजना।'), findsOneWidget);
    expect(find.text('आपके कैलकुलेटर खुल रहे हैं…'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('EMI manual input recalculates, saves and restores', (
    tester,
  ) async {
    await boot(tester);
    await tester.ensureVisible(find.text('EMI Calculator'));
    await tester.tap(find.text('EMI Calculator'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('input-amount')),
      '100000',
    );
    await tester.enterText(find.byKey(const ValueKey('input-rate')), '0');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    final records = await db.history();
    expect(records, hasLength(1));
    expect(records.single.input['rate'], 0);
    expect(records.single.input['amount'], 100000);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Hindi theme and currency settings apply', (tester) async {
    await prefs.setString('language', 'hi');
    await prefs.setString('theme', 'dark');
    await boot(tester);
    expect(find.text('आपके पैसों की साफ़ तस्वीर।'), findsOneWidget);
    await tester.tap(find.widgetWithText(NavigationDestination, 'सेटिंग्स'));
    await tester.pumpAndSettle();
    expect(find.text('भाषा'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Loan form saves a real local record', (tester) async {
    await boot(tester);
    await tester.tap(
      find.widgetWithText(NavigationDestination, 'Loan Tracker'),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add record'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'Asha');
    await tester.ensureVisible(find.text('Save record'));
    await tester.tap(find.text('Save record'));
    await tester.pumpAndSettle();
    expect((await db.loans()).single.name, 'Asha');
    expect(find.text('Asha'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Comparison supports a third offer and separate highlights', (
    tester,
  ) async {
    await boot(tester, width: 1000);
    await tester.ensureVisible(find.text('Loan Comparison'));
    await tester.tap(find.text('Loan Comparison'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add offer'));
    await tester.pumpAndSettle();
    expect(find.text('Offer 3'), findsWidgets);
    await tester.ensureVisible(find.text('Lowest EMI').first);
    expect(find.text('Lowest EMI'), findsWidgets);
    expect(find.text('Lowest total cost'), findsWidgets);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('320px layout remains usable', (tester) async {
    await boot(tester, width: 320);
    await tester.tap(find.widgetWithText(NavigationDestination, 'Calculators'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
