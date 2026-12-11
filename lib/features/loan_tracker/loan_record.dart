import '../../core/utils/finance.dart';

class LoanRecord {
  const LoanRecord({
    required this.id,
    required this.name,
    required this.amount,
    required this.rate,
    required this.start,
    required this.due,
    this.mobile = '',
    this.notes = '',
    this.lent = true,
    this.reminder = false,
    this.currency = 'INR',
  });
  final String id, name, mobile, notes, currency;
  final double amount, rate;
  final DateTime start, due;
  final bool lent, reminder;
  void validate() {
    if (id.isEmpty ||
        id.length > 100 ||
        name.trim().isEmpty ||
        name.length > 120 ||
        mobile.length > 32 ||
        notes.length > 2000) {
      throw const FormatException('Invalid loan record');
    }
    check(amount, 'Loan amount', min: 0.01);
    check(rate, 'Interest rate', max: 100);
    daysBetween(start, due);
    if (dateOnly(start).isAfter(dateOnly(DateTime.now()))) {
      throw const FormatException('Start date cannot be in the future');
    }
    if (![
      'INR',
      'USD',
      'EUR',
      'GBP',
      'JPY',
      'AED',
      'CAD',
      'AUD',
    ].contains(currency)) {
      throw const FormatException('Invalid currency');
    }
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'amount': amount,
    'rate': rate,
    'start': start.toIso8601String(),
    'due': due.toIso8601String(),
    'mobile': mobile,
    'notes': notes,
    'lent': lent ? 1 : 0,
    'reminder': reminder ? 1 : 0,
    'currency': currency,
  };
  factory LoanRecord.fromJson(Map<String, dynamic> j) => LoanRecord(
    id: j['id'],
    name: j['name'],
    amount: (j['amount'] as num).toDouble(),
    rate: (j['rate'] as num).toDouble(),
    start: DateTime.parse(j['start']),
    due: DateTime.parse(j['due']),
    mobile: j['mobile'],
    notes: j['notes'],
    lent: j['lent'] == 1,
    reminder: j['reminder'] == 1,
    currency: j['currency'] ?? 'INR',
  );
}

class LedgerPayment {
  const LedgerPayment(this.id, this.loanId, this.amount, this.date, this.note);
  final String id, loanId, note;
  final double amount;
  final DateTime date;
  Map<String, dynamic> toJson() => {
    'id': id,
    'loanId': loanId,
    'amount': amount,
    'date': date.toIso8601String(),
    'note': note,
  };
  factory LedgerPayment.fromJson(Map<String, dynamic> j) => LedgerPayment(
    j['id'],
    j['loanId'],
    (j['amount'] as num).toDouble(),
    DateTime.parse(j['date']),
    j['note'],
  );
}

class LedgerBalance {
  const LedgerBalance(this.principal, this.interest, this.paid);
  final double principal, interest, paid;
  double get outstanding => money(principal + interest);
}

LedgerBalance ledgerBalance(
  LoanRecord loan,
  List<LedgerPayment> payments,
  DateTime asOf,
) {
  loan.validate();
  var principal = money(loan.amount), interest = 0.0, paid = 0.0;
  var cursor = dateOnly(loan.start);
  final sorted = [...payments]
    ..sort((a, b) {
      final c = a.date.compareTo(b.date);
      return c == 0 ? a.id.compareTo(b.id) : c;
    });
  for (final p in sorted) {
    if (p.loanId != loan.id || dateOnly(p.date).isBefore(cursor)) {
      throw const FormatException('Invalid payment date');
    }
    check(p.amount, 'Payment amount', min: 0.01);
    if (dateOnly(p.date).isAfter(dateOnly(asOf))) continue;
    interest = money(
      interest +
          principal * loan.rate / 100 * daysBetween(cursor, p.date) / 365,
    );
    if (money(p.amount) > money(principal + interest)) {
      throw const FormatException('Payment exceeds outstanding balance');
    }
    var remaining = money(p.amount);
    final towardsInterest = remaining < interest ? remaining : interest;
    interest = money(interest - towardsInterest);
    remaining = money(remaining - towardsInterest);
    principal = money(principal - remaining);
    paid = money(paid + p.amount);
    cursor = dateOnly(p.date);
  }
  interest = money(
    interest + principal * loan.rate / 100 * daysBetween(cursor, asOf) / 365,
  );
  return LedgerBalance(principal, interest, paid);
}

String ledgerStatus(LoanRecord loan, LedgerBalance balance, DateTime now) =>
    balance.outstanding <= 0
    ? 'Paid'
    : dateOnly(now).isAfter(dateOnly(loan.due))
    ? 'Overdue'
    : 'Pending';
