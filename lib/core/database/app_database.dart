import 'dart:convert';
import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import '../../features/history/history_record.dart';
import '../../features/loan_tracker/loan_record.dart';
import '../../features/settings/settings_model.dart';
import '../constants/app_constants.dart';
import '../utils/calculation.dart';

final databaseProvider = Provider<AppDatabase>(
  (ref) => throw StateError('Database not initialized'),
);
final historyProvider = FutureProvider<List<HistoryRecord>>((ref) {
  final db = ref.watch(databaseProvider);
  final subscription = db.historyChanges.stream.listen(
    (_) => ref.invalidateSelf(),
  );
  ref.onDispose(subscription.cancel);
  return db.history();
});
final loansProvider = FutureProvider<List<LoanRecord>>(
  (ref) => ref.watch(databaseProvider).loans(),
);
final paymentsProvider = FutureProvider.family<List<LedgerPayment>, String>(
  (ref, id) => ref.watch(databaseProvider).payments(id),
);

class AppDatabase {
  AppDatabase(this.db);
  final Database db;
  final historyChanges = StreamController<void>.broadcast();
  static Future<AppDatabase> open({
    DatabaseFactory? factory,
    String? path,
  }) async {
    final f = factory ?? databaseFactory;
    final file = path ?? p.join(await f.getDatabasesPath(), 'emi_mitra.db');
    return AppDatabase(
      await f.openDatabase(
        file,
        options: OpenDatabaseOptions(
          version: 2,
          onConfigure: (d) async {
            await d.execute('PRAGMA foreign_keys = ON');
          },
          onCreate: (d, v) async {
            await d.execute(
              'CREATE TABLE history(id TEXT PRIMARY KEY, type TEXT NOT NULL, input TEXT NOT NULL, created TEXT NOT NULL, favorite INTEGER NOT NULL DEFAULT 0)',
            );
            await d.execute(
              'CREATE TABLE loans(id TEXT PRIMARY KEY, name TEXT NOT NULL, amount REAL NOT NULL CHECK(amount>0), rate REAL NOT NULL CHECK(rate>=0), start TEXT NOT NULL, due TEXT NOT NULL, mobile TEXT NOT NULL, notes TEXT NOT NULL, lent INTEGER NOT NULL, reminder INTEGER NOT NULL)',
            );
            await d.execute(
              'CREATE TABLE payments(id TEXT PRIMARY KEY, loanId TEXT NOT NULL REFERENCES loans(id) ON DELETE CASCADE, amount REAL NOT NULL CHECK(amount>0), date TEXT NOT NULL, note TEXT NOT NULL)',
            );
            await _v2(d);
          },
          onUpgrade: (d, old, newVersion) async {
            if (old < 2) await _v2(d);
          },
          onDowngrade: (d, old, newVersion) async {
            throw StateError(
              'A newer app version is required for this database',
            );
          },
        ),
      ),
    );
  }

  static Future<void> _v2(Database d) async {
    await d.execute(
      "ALTER TABLE history ADD COLUMN currency TEXT NOT NULL DEFAULT 'INR'",
    );
    await d.execute(
      "ALTER TABLE loans ADD COLUMN currency TEXT NOT NULL DEFAULT 'INR'",
    );
    await d.execute('CREATE INDEX history_created ON history(created DESC)');
    await d.execute('CREATE INDEX payments_loan ON payments(loanId,date)');
  }

  Future<List<HistoryRecord>> history() async => (await db.query(
    'history',
    orderBy: 'created DESC',
  )).map(HistoryRecord.fromJson).toList();
  Future<void> saveHistory(HistoryRecord r) async {
    await db.transaction((t) async {
      final old = await t.query(
        'history',
        columns: ['favorite'],
        where: 'id=?',
        whereArgs: [r.id],
      );
      final values = r.toJson();
      if (old.isNotEmpty) values['favorite'] = old.first['favorite'];
      await t.insert(
        'history',
        values,
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    historyChanges.add(null);
  }

  Future<void> favorite(String id, bool value) => db.update(
    'history',
    {'favorite': value ? 1 : 0},
    where: 'id=?',
    whereArgs: [id],
  );
  Future<void> deleteHistory(String id) =>
      db.delete('history', where: 'id=?', whereArgs: [id]);
  Future<void> clearHistory() => db.delete('history');
  Future<List<LoanRecord>> loans() async => (await db.query(
    'loans',
    orderBy: 'due ASC',
  )).map(LoanRecord.fromJson).toList();
  Future<List<LedgerPayment>> payments(String id) async => (await db.query(
    'payments',
    where: 'loanId=?',
    whereArgs: [id],
    orderBy: 'date ASC, id ASC',
  )).map(LedgerPayment.fromJson).toList();
  Future<void> saveLoan(LoanRecord loan) async {
    loan.validate();
    ledgerBalance(loan, [], DateTime.now());
    await db.insert('loans', loan.toJson());
  }

  Future<void> deleteLoan(String id) =>
      db.delete('loans', where: 'id=?', whereArgs: [id]);
  Future<void> addPayment(LoanRecord loan, LedgerPayment payment) async {
    if (payment.date.isAfter(DateTime.now()) || payment.note.length > 2000) {
      throw const FormatException('Invalid payment');
    }
    await db.transaction((t) async {
      final previous = (await t.query(
        'payments',
        where: 'loanId=?',
        whereArgs: [loan.id],
      )).map(LedgerPayment.fromJson).toList();
      ledgerBalance(loan, [...previous, payment], DateTime.now());
      await t.insert('payments', payment.toJson());
    });
  }

  Future<void> deletePayment(String id) =>
      db.delete('payments', where: 'id=?', whereArgs: [id]);
  Future<void> clear() async {
    await db.transaction((t) async {
      await t.delete('history');
      await t.delete('payments');
      await t.delete('loans');
    });
  }

  Future<String> export(AppSettings settings) async => jsonEncode({
    'app': 'EMI Mitra',
    'version': 2,
    'exported': DateTime.now().toIso8601String(),
    'settings': settings.toJson(),
    'history': await db.query('history'),
    'loans': await db.query('loans'),
    'payments': await db.query('payments'),
  });
  static Map<String, dynamic> validateBackup(String source) {
    if (utf8.encode(source).length > maxBackupBytes) {
      throw const FormatException('Backup too large');
    }
    final j = Map<String, dynamic>.from(jsonDecode(source));
    if (j['app'] != 'EMI Mitra' || j['version'] != 2) {
      throw const FormatException('Unsupported backup');
    }
    AppSettings.fromJson(Map<String, dynamic>.from(j['settings']));
    final histories = (j['history'] as List)
        .map((r) => HistoryRecord.fromJson(Map<String, dynamic>.from(r)))
        .toList();
    final loans = (j['loans'] as List)
        .map((r) => LoanRecord.fromJson(Map<String, dynamic>.from(r)))
        .toList();
    final payments = (j['payments'] as List)
        .map((r) => LedgerPayment.fromJson(Map<String, dynamic>.from(r)))
        .toList();
    if (histories.length > 10000 ||
        loans.length > 10000 ||
        payments.length > 50000) {
      throw const FormatException('Too many records');
    }
    for (final list in [
      histories.map((x) => x.id),
      loans.map((x) => x.id),
      payments.map((x) => x.id),
    ]) {
      if (list.toSet().length != list.length) {
        throw const FormatException('Duplicate identifiers');
      }
    }
    for (final h in histories) {
      if (h.id.isEmpty || h.id.length > 100 || !['INR','USD','EUR','GBP','JPY','AED','CAD','AUD'].contains(h.currency)) {throw const FormatException('Invalid calculation record');}
      if (h.type == 'comparison') {
        final offers=h.input['offers'] as List;
        if(offers.length<2 || offers.length>3) throw const FormatException('Expected two or three offers');
        for (final offer in h.input['offers'] as List) {
          CalculationEngine.run('emi', Map<String, dynamic>.from(offer));
        }
      } else {
        CalculationEngine.run(h.type, h.input);
      }
    }
    for (final loan in loans) {
      loan.validate();
      ledgerBalance(
        loan,
        payments.where((p) => p.loanId == loan.id).toList(),
        DateTime.now(),
      );
    }
    for (final payment in payments) {
      if (!loans.any((l) => l.id == payment.loanId) ||
          payment.date.isAfter(DateTime.now()) ||
          payment.note.length > 2000) {
        throw const FormatException('Invalid payment');
      }
    }
    return {
      'settings': j['settings'],
      'history': histories.map((h) => h.toJson()).toList(),
      'loans': loans.map((l) => l.toJson()).toList(),
      'payments': payments.map((p) => p.toJson()).toList(),
    };
  }

  Future<AppSettings> import(String source) async {
    final j = validateBackup(source);
    await db.transaction((t) async {
      await t.delete('history');
      await t.delete('payments');
      await t.delete('loans');
      for (final table in ['history', 'loans', 'payments']) {
        for (final row in j[table] as List) {
          await t.insert(table, Map<String, Object?>.from(row));
        }
      }
    });
    return AppSettings.fromJson(Map<String, dynamic>.from(j['settings']));
  }
}
