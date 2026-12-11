import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as p;
import 'package:emi_mitra/app/app.dart';
import 'package:emi_mitra/core/database/app_database.dart';
import 'package:emi_mitra/features/settings/settings_model.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('Offline calculation survives a native SQLite reopen', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final path = p.join(
      await getDatabasesPath(),
      'emi_mitra_integration_${DateTime.now().microsecondsSinceEpoch}.db',
    );
    var db = await AppDatabase.open(path: path);
    try {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            preferencesProvider.overrideWithValue(prefs),
          ],
          child: const EmiMitraApp(services: false),
        ),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('EMI Calculator'));
      await tester.tap(find.text('EMI Calculator'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('input-amount')),
        '120000',
      );
      await tester.enterText(find.byKey(const ValueKey('input-rate')), '0');
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect((await db.history()).single.input['amount'], 120000);
      await tester.pumpWidget(const SizedBox());
      await db.db.close();
      db = await AppDatabase.open(path: path);
      expect((await db.history()).single.input['rate'], 0);
    } finally {
      await db.db.close();
      await deleteDatabase(path);
    }
  });
}
