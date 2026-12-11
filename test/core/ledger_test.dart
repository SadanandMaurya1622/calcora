import 'package:flutter_test/flutter_test.dart';
import 'package:emi_mitra/features/loan_tracker/loan_record.dart';

void main() {
  final loan = LoanRecord(
    id: 'a',
    name: 'Test',
    amount: 10000,
    rate: 36.5,
    start: DateTime(2024, 1, 1),
    due: DateTime(2024, 2, 1),
  );
  test('Partial payment pays interest before principal', () {
    final r = ledgerBalance(loan, [
      LedgerPayment('p', 'a', 1100, DateTime(2024, 1, 11), ''),
    ], DateTime(2024, 1, 21));
    expect(r.principal, 9000);
    expect(r.interest, 90);
    expect(r.paid, 1100);
    expect(r.outstanding, 9090);
  });
  test('Interest-only payment retains principal', () {
    final r = ledgerBalance(loan, [
      LedgerPayment('p', 'a', 50, DateTime(2024, 1, 11), ''),
    ], DateTime(2024, 1, 11));
    expect(r.principal, 10000);
    expect(r.interest, 50);
  });
  test('Full payment settles balance and stops interest', () {
    final r = ledgerBalance(loan, [
      LedgerPayment('p', 'a', 10100, DateTime(2024, 1, 11), ''),
    ], DateTime(2024, 3, 1));
    expect(r.outstanding, 0);
    expect(ledgerStatus(loan, r, DateTime(2024, 3, 1)), 'Paid');
  });
  test('Overdue status begins after due calendar day', () {
    final b = ledgerBalance(loan, [], DateTime(2024, 2, 1));
    expect(ledgerStatus(loan, b, DateTime(2024, 2, 1)), 'Pending');
    expect(ledgerStatus(loan, b, DateTime(2024, 2, 2)), 'Overdue');
  });
  test('Overpayment and predating rejected', () {
    expect(
      () => ledgerBalance(loan, [
        LedgerPayment('p', 'a', 20000, DateTime(2024, 1, 11), ''),
      ], DateTime(2024, 3, 1)),
      throwsFormatException,
    );
    expect(
      () => ledgerBalance(loan, [
        LedgerPayment('p', 'a', 1, DateTime(2023), ''),
      ], DateTime(2024, 3, 1)),
      throwsFormatException,
    );
  });
}
