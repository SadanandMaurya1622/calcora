import 'dart:math' as math;

/// All ledger entries are rounded to minor units; rates remain unrounded.
double money(num value) {
  if (!value.isFinite || value.abs() > 1e13) {
    throw const FormatException('Result exceeds the supported range');
  }
  return (value * 100).round() / 100;
}

void check(double value, String name, {double min = 0, double max = 1e12}) {
  if (!value.isFinite || value < min || value > max) {
    throw FormatException('$name is outside the supported range');
  }
}

DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
int daysBetween(DateTime start, DateTime end) {
  final days = dateOnly(end).difference(dateOnly(start)).inDays;
  if (days < 0) throw const FormatException('End date must follow start date');
  return days;
}

/// Keeps the original day where possible (31 Jan -> 28/29 Feb -> 31 Mar).
DateTime addMonths(DateTime date, int count) {
  final first = DateTime.utc(date.year, date.month + count);
  final lastDay = DateTime.utc(first.year, first.month + 1, 0).day;
  return DateTime.utc(first.year, first.month, math.min(date.day, lastDay));
}

enum DayBasis { actual365, actualActual, thirty360 }

double yearFraction(DateTime start, DateTime end, DayBasis basis) {
  final days = daysBetween(start, end);
  if (basis == DayBasis.actual365) return days / 365;
  if (basis == DayBasis.thirty360) {
    // European 30E/360: both month-end days capped at 30.
    return ((end.year - start.year) * 360 +
            (end.month - start.month) * 30 +
            math.min(end.day, 30) -
            math.min(start.day, 30)) /
        360;
  }
  var cursor = dateOnly(start);
  final finish = dateOnly(end);
  var fraction = 0.0;
  while (cursor.isBefore(finish)) {
    final nextYear = DateTime.utc(cursor.year + 1);
    final stop = nextYear.isBefore(finish) ? nextYear : finish;
    final length = nextYear.difference(DateTime.utc(cursor.year)).inDays;
    fraction += stop.difference(cursor).inDays / length;
    cursor = stop;
  }
  return fraction;
}

class PaymentRow {
  const PaymentRow(
    this.number,
    this.date,
    this.payment,
    this.principal,
    this.interest,
    this.balance, {
    this.extra = 0,
    this.charge = 0,
  });
  final int number;
  final DateTime date;
  final double payment, principal, interest, balance, extra, charge;
  Map<String, dynamic> toJson() => {
    'number': number,
    'date': date.toIso8601String(),
    'payment': payment,
    'principal': principal,
    'interest': interest,
    'balance': balance,
    'extra': extra,
    'charge': charge,
  };
}

class LoanResult {
  const LoanResult(this.emi, this.principal, this.rows, this.fees);
  final double emi, principal, fees;
  final List<PaymentRow> rows;
  double get interest => money(rows.fold(0.0, (s, r) => s + r.interest));
  double get repayment => money(principal + interest);
  double get charges => money(fees + rows.fold(0.0, (s, r) => s + r.charge));
  double get cost => money(repayment + charges);
}

enum PrepayMode { tenure, emi }

class Finance {
  static double emi(double principal, double annualRate, int months) {
    check(principal, 'Principal');
    check(annualRate, 'Interest rate', max: 100);
    if (months < 1 || months > 1200) {
      throw const FormatException('Use 1 to 1200 months');
    }
    if (annualRate == 0) return money(principal / months);
    final r = annualRate / 1200;
    // This form avoids overflow from (1+r)^n for long loans.
    return money(principal * r / (1 - math.pow(1 + r, -months)));
  }

  static LoanResult loan({
    required double principal,
    required double annualRate,
    required int months,
    required DateTime start,
    double fees = 0,
    double oneTime = 0,
    int prepayMonth = 1,
    double monthlyExtra = 0,
    double prepayFeePercent = 0,
    PrepayMode mode = PrepayMode.tenure,
  }) {
    check(fees, 'Fees');
    check(oneTime, 'Prepayment');
    check(monthlyExtra, 'Monthly prepayment');
    check(prepayFeePercent, 'Prepayment fee', max: 100);
    if (prepayMonth < 1 || prepayMonth > months) {
      throw const FormatException('Prepayment month must be within loan term');
    }
    final originalEmi = emi(principal, annualRate, months);
    var installment = originalEmi;
    var balance = (money(principal) * 100).round();
    final rows = <PaymentRow>[];
    for (var i = 1; i <= months && balance > 0; i++) {
      final interest = (balance * annualRate / 1200).round();
      var regular = math.min((installment * 100).round(), balance + interest);
      if (i == months) regular = balance + interest;
      // At cent-scale a rounded EMI can be less than monthly interest.
      regular = math.max(regular, math.min(balance + interest, interest + 1));
      final regularPrincipal = regular - interest;
      balance -= regularPrincipal;
      final extra = math.min(
        balance,
        ((monthlyExtra + (i == prepayMonth ? oneTime : 0)) * 100).round(),
      );
      balance -= extra;
      final charge = money(extra / 100 * prepayFeePercent / 100);
      rows.add(
        PaymentRow(
          i,
          addMonths(start, i),
          (regular + extra) / 100,
          (regularPrincipal + extra) / 100,
          interest / 100,
          balance / 100,
          extra: extra / 100,
          charge: charge,
        ),
      );
      if (mode == PrepayMode.emi && extra > 0 && balance > 0 && i < months) {
        installment = emi(balance / 100, annualRate, months - i);
      }
    }
    return LoanResult(originalEmi, money(principal), rows, money(fees));
  }

  static double simple(double p, double rate, double years) {
    check(p, 'Principal');
    check(rate, 'Interest rate', max: 10000);
    check(years, 'Duration', max: 200);
    return money(p * rate * years / 100);
  }

  static double compound(double p, double rate, double years, int frequency) {
    check(p, 'Principal');
    check(rate, 'Interest rate', max: 100);
    check(years, 'Duration', max: 100);
    if (![1, 2, 4, 12, 365].contains(frequency)) {
      throw const FormatException('Invalid compounding frequency');
    }
    return money(p * math.pow(1 + rate / 100 / frequency, frequency * years));
  }

  static double sip(
    double monthly,
    double rate,
    int months, {
    bool beginning = false,
  }) {
    check(monthly, 'Monthly investment');
    check(rate, 'Return rate', max: 100);
    if (months < 1 || months > 1200) {
      throw const FormatException('Use 1 to 1200 months');
    }
    final r = rate / 1200;
    if (r == 0) return money(monthly * months);
    return money(
      monthly * (math.pow(1 + r, months) - 1) / r * (beginning ? 1 + r : 1),
    );
  }

  /// Deposits at the beginning of each month, nominal rate compounded f/year.
  static double rd(double monthly, double rate, int months, int frequency) {
    if (months < 1 || months > 1200) {
      throw const FormatException('Use 1 to 1200 months');
    }
    var total = 0.0;
    for (var m = 1; m <= months; m++) {
      total += compound(monthly, rate, m / 12, frequency);
    }
    return money(total);
  }

  /// Annual contribution by 5 April; fixed hypothetical rate, annual credit.
  static double ppf(double annual, double rate, int years) {
    check(annual, 'Annual PPF contribution', min: 500, max: 150000);
    check(rate, 'Return rate', max: 100);
    if (years < 15 || years > 50) {
      throw const FormatException('PPF term must be 15 to 50 years');
    }
    var value = 0.0;
    for (var y = 0; y < years; y++) {
      value = money((value + annual) * (1 + rate / 100));
    }
    return value;
  }

  static double inflation(double amount, double rate, double years) =>
      compound(amount, rate, years, 1);
  static double presentValue(double future, double rate, double years) {
    check(future, 'Future value');
    check(rate, 'Inflation rate', max: 100);
    check(years, 'Duration', max: 100);
    return money(future / math.pow(1 + rate / 100, years));
  }

  static double eligibility(
    double income,
    double obligations,
    double ratio,
    double rate,
    int months,
  ) {
    check(income, 'Monthly income');
    check(obligations, 'Existing EMIs');
    check(ratio, 'Income ratio', max: 100);
    final available = math.max(0.0, income * ratio / 100 - obligations);
    check(rate, 'Interest rate', max: 100);
    if (months < 1 || months > 1200) {
      throw const FormatException('Use 1 to 1200 months');
    }
    return money(
      rate == 0
          ? available * months
          : available *
                (1 - math.pow(1 + rate / 1200, -months)) /
                (rate / 1200),
    );
  }

  static double percentage(double base, double percent) {
    check(base, 'Base');
    check(percent, 'Percentage', max: 10000);
    return money(base * percent / 100);
  }

  static ({double net, double tax, double gross}) gst(
    double amount,
    double rate, {
    bool inclusive = false,
  }) {
    check(amount, 'Amount');
    check(rate, 'GST rate', max: 100);
    final net = inclusive ? money(amount / (1 + rate / 100)) : money(amount);
    final gross = inclusive ? money(amount) : money(net * (1 + rate / 100));
    return (net: net, tax: money(gross - net), gross: gross);
  }

  static ({double saved, double payable}) discount(
    double amount,
    double percent,
  ) {
    check(percent, 'Discount', max: 100);
    final saved = percentage(amount, percent);
    return (saved: saved, payable: money(amount - saved));
  }

  static ({double profit, double percent}) profit(double cost, double selling) {
    check(cost, 'Cost price', min: 0.01);
    check(selling, 'Selling price');
    return (
      profit: money(selling - cost),
      percent: (selling - cost) / cost * 100,
    );
  }

  static ({double gain, double absolute, double cagr}) returns(
    double invested,
    double finalValue,
    double years,
  ) {
    check(invested, 'Invested amount', min: 0.01);
    check(finalValue, 'Final value');
    check(years, 'Duration', min: 1 / 365, max: 100);
    return (
      gain: money(finalValue - invested),
      absolute: (finalValue / invested - 1) * 100,
      cagr: (math.pow(finalValue / invested, 1 / years) - 1) * 100,
    );
  }
}
