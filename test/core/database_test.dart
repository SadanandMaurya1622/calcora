import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:emi_mitra/core/database/app_database.dart';
import 'package:emi_mitra/core/constants/calculators.dart';
import 'package:emi_mitra/features/history/history_record.dart';
import 'package:emi_mitra/features/loan_tracker/loan_record.dart';
import 'package:emi_mitra/features/settings/settings_model.dart';

void main() {
  late AppDatabase db;
  setUpAll(sqfliteFfiInit);
  setUp(() async {
    db = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: inMemoryDatabasePath,
    );
  });
  tearDown(() async {
    await db.db.close();
  });
  final loan = LoanRecord(
    id: 'loan',
    name: 'Local Person',
    amount: 10000,
    rate: 0,
    start: DateTime(2024),
    due: DateTime(2025),
  );
  test('History upserts keep favorites', () async {
    final h = HistoryRecord(
      id: 'h',
      type: 'emi',
      input: calculatorById('emi').defaults(),
      created: DateTime(2025),
    );
    await db.saveHistory(h);
    await db.favorite('h', true);
    await db.saveHistory(h);
    expect((await db.history()).single.favorite, isTrue);
    await db.deleteHistory('h');
    expect(await db.history(), isEmpty);
  });
  test('Loan deletion cascades to payment history', () async {
    await db.saveLoan(loan);
    await db.addPayment(
      loan,
      LedgerPayment('p', 'loan', 100, DateTime(2024, 2, 1), ''),
    );
    expect(await db.payments('loan'), hasLength(1));
    await db.deleteLoan('loan');
    expect(await db.payments('loan'), isEmpty);
  });
  test('Invalid payments cannot mutate the database', () async {
    await db.saveLoan(loan);
    await expectLater(
      db.addPayment(
        loan,
        LedgerPayment('p', 'loan', 10001, DateTime(2024, 2, 1), ''),
      ),
      throwsFormatException,
    );
    expect(await db.payments('loan'), isEmpty);
  });
  test('Backup round trip preserves all data and settings', () async {
    await db.saveLoan(loan);
    await db.addPayment(
      loan,
      LedgerPayment('p', 'loan', 100, DateTime(2024, 2, 1), 'Partial'),
    );
    await db.saveHistory(
      HistoryRecord(
        id: 'h',
        type: 'traditional',
        input: calculatorById('traditional').defaults(),
        created: DateTime(2025),
        favorite: true,
      ),
    );
    const s = AppSettings(language: 'hi', currency: 'USD', indian: false);
    final backup = await db.export(s);
    await db.clear();
    final restored = await db.import(backup);
    expect(restored.language, 'hi');
    expect(restored.currency, 'USD');
    expect((await db.history()).single.favorite, isTrue);
    expect((await db.loans()).single.name, 'Local Person');
    expect((await db.payments('loan')).single.note, 'Partial');
  });
  test('Corrupt and foreign backups leave existing records intact', () async {
    await db.saveLoan(loan);
    final data =
        jsonDecode(await db.export(const AppSettings()))
            as Map<String, dynamic>;
    data['loans'][0]['amount'] = -5;
    await expectLater(db.import(jsonEncode(data)), throwsFormatException);
    expect((await db.loans()).single.amount, 10000);
    data['version'] = 999;
    await expectLater(db.import(jsonEncode(data)), throwsFormatException);
    expect(await db.loans(), hasLength(1));
  });
  test('Migration from v1 preserves records', () async {
    final dir = await Directory.systemTemp.createTemp('emi_migration_');
    final path = '${dir.path}/legacy.db';
    final legacy = await databaseFactoryFfi.openDatabase(
      path,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (d, v) async {
          await d.execute(
            'CREATE TABLE history(id TEXT PRIMARY KEY,type TEXT,input TEXT,created TEXT,favorite INTEGER)',
          );
          await d.execute(
            'CREATE TABLE loans(id TEXT PRIMARY KEY,name TEXT,amount REAL,rate REAL,start TEXT,due TEXT,mobile TEXT,notes TEXT,lent INTEGER,reminder INTEGER)',
          );
          await d.execute(
            'CREATE TABLE payments(id TEXT PRIMARY KEY,loanId TEXT,amount REAL,date TEXT,note TEXT)',
          );
          await d.execute(
            "INSERT INTO history VALUES ('legacy','emi','{}','2025-01-01',1)",
          );
        },
      ),
    );
    await legacy.close();
    final upgraded = await AppDatabase.open(
      factory: databaseFactoryFfi,
      path: path,
    );
    expect(await upgraded.db.getVersion(), 2);
    final row = (await upgraded.db.query('history')).single;
    expect(row['id'], 'legacy');
    expect(row['currency'], 'INR');
    expect(row['favorite'], 1);
    await upgraded.db.close();
    await dir.delete(recursive: true);
  });
}
