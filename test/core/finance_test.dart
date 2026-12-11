import 'package:flutter_test/flutter_test.dart';
import 'package:emi_mitra/core/utils/finance.dart';
import 'package:emi_mitra/core/utils/calculation.dart';
import 'package:emi_mitra/core/constants/calculators.dart';
import 'package:emi_mitra/core/localization/strings.dart';

void main() {
  test('EMI agrees with a known reducing balance example', () {
    expect(Finance.emi(100000, 12, 12), 8884.88);
  });
  test('Zero interest EMI and final cent reconcile', () {
    final r = Finance.loan(
      principal: 100,
      annualRate: 0,
      months: 3,
      start: DateTime(2024, 1, 31),
    );
    expect(r.emi, 33.33);
    expect(r.interest, 0);
    expect(r.rows.last.payment, 33.34);
    expect(r.rows.last.balance, 0);
    expect(r.rows[0].date, DateTime.utc(2024, 2, 29));
    expect(r.rows[1].date, DateTime.utc(2024, 3, 31));
  });
  test('All amortization ledgers reconcile exactly in minor units', () {
    for (final p in [0.01, 100.01, 500000.0, 1e10]) {
      for (final rate in [0.0, 0.001, 8.5, 100.0]) {
        final r = Finance.loan(
          principal: p,
          annualRate: rate,
          months: 360,
          start: DateTime(2025),
        );
        expect(
          r.rows.fold<int>(0, (s, r) => s + (r.principal * 100).round()),
          (p * 100).round(),
        );
        expect(r.rows.last.balance, 0);
        expect(money(r.rows.fold(0.0, (s, r) => s + r.payment)), r.repayment);
      }
    }
  });
  test('Prepayment saves interest and shortens term', () {
    final base = Finance.loan(
      principal: 500000,
      annualRate: 9,
      months: 120,
      start: DateTime(2025),
    );
    final changed = Finance.loan(
      principal: 500000,
      annualRate: 9,
      months: 120,
      start: DateTime(2025),
      oneTime: 50000,
      prepayMonth: 12,
      monthlyExtra: 1000,
      prepayFeePercent: 2,
    );
    expect(changed.interest, lessThan(base.interest));
    expect(changed.rows.length, lessThan(base.rows.length));
    expect(changed.rows.last.balance, 0);
    expect(changed.charges, greaterThan(1000));
  });
  test('Reduce EMI preserves term, lowers later regular payments', () {
    final r = Finance.loan(
      principal: 100000,
      annualRate: 12,
      months: 24,
      start: DateTime(2025),
      oneTime: 20000,
      prepayMonth: 6,
      mode: PrepayMode.emi,
    );
    expect(r.rows.length, 24);
    expect(r.rows[6].payment, lessThan(r.emi));
    expect(r.rows.last.balance, 0);
  });
  test('Oversized prepayment is capped at outstanding debt', () {
    final r = Finance.loan(
      principal: 10000,
      annualRate: 10,
      months: 12,
      start: DateTime(2025),
      oneTime: 1e8,
    );
    expect(r.rows.length, 1);
    expect(r.rows.last.balance, 0);
    expect(r.rows.single.principal, 10000);
  });
  test('Invalid inputs and unsupported results are rejected', () {
    expect(() => Finance.emi(-1, 10, 12), throwsFormatException);
    expect(() => Finance.emi(100, 10, 0), throwsFormatException);
    expect(() => Finance.emi(100, double.nan, 12), throwsFormatException);
    expect(() => Finance.compound(1e12, 100, 100, 12), throwsFormatException);
    expect(() => Finance.compound(10, 2, 2, 0), throwsFormatException);
  });
  test('Simple interest', () {
    expect(Finance.simple(10000, 24, 0.5), 1200);
  });
  test('Compound and fixed deposit nominal frequency', () {
    expect(Finance.compound(10000, 10, 2, 1), 12100);
    expect(Finance.compound(10000, 8, 1, 4), 10824.32);
  });
  test('SIP end/beginning and zero interest', () {
    expect(Finance.sip(5000, 12, 12), 63412.52);
    expect(Finance.sip(5000, 12, 12, beginning: true), 64046.64);
    expect(Finance.sip(5000, 0, 12), 60000);
  });
  test('Recurring deposit beginning monthly and quarterly convention', () {
    expect(Finance.rd(1000, 0, 12, 4), 12000);
    expect(Finance.rd(1000, 12, 1, 12), 1010);
    expect(Finance.rd(1000, 12, 2, 12), 2030.10);
  });
  test('PPF contributes before annual interest', () {
    expect(Finance.ppf(1000, 0, 15), 15000);
    expect(Finance.ppf(150000, 7.1, 15), 4068209.23);
    expect(() => Finance.ppf(150001, 7.1, 15), throwsFormatException);
    expect(() => Finance.ppf(1000, 7.1, 14), throwsFormatException);
  });
  test('Inflation future cost and purchasing power', () {
    expect(Finance.inflation(10000, 10, 2), 12100);
    expect(Finance.presentValue(12100, 10, 2), 10000);
  });
  test('Eligibility and debt ratio', () {
    expect(Finance.eligibility(50000, 5000, 40, 0, 12), 180000);
    expect(Finance.eligibility(50000, 30000, 40, 10, 12), 0);
  });
  test('GST inclusive and exclusive', () {
    final r = Finance.gst(1180, 18, inclusive: true);
    expect(r.net, 1000);
    expect(r.tax, 180);
    expect(Finance.gst(1000, 18).gross, 1180);
  });
  test('Discount and percentage', () {
    expect(Finance.discount(1000, 15).payable, 850);
    expect(Finance.percentage(200, 12.5), 25);
    expect(() => Finance.discount(100, 101), throwsFormatException);
  });
  test('Profit and loss including zero cost rejection', () {
    expect(Finance.profit(100, 80).profit, -20);
    expect(Finance.profit(100, 125).percent, 25);
    expect(() => Finance.profit(0, 100), throwsFormatException);
  });
  test('Investment CAGR and complete loss', () {
    expect(Finance.returns(10000, 12100, 2).cagr, closeTo(10, 1e-9));
    expect(Finance.returns(10000, 0, 2).cagr, -100);
  });
  test('Actual dates, leap years and 30E/360', () {
    expect(daysBetween(DateTime(2024, 2, 28), DateTime(2024, 3, 1)), 2);
    expect(
      yearFraction(DateTime(2024), DateTime(2025), DayBasis.actualActual),
      1,
    );
    expect(
      yearFraction(DateTime(2024), DateTime(2025), DayBasis.actual365),
      366 / 365,
    );
    expect(
      yearFraction(
        DateTime(2025, 1, 31),
        DateTime(2025, 2, 28),
        DayBasis.thirty360,
      ),
      28 / 360,
    );
    expect(
      () => daysBetween(DateTime(2025), DateTime(2024)),
      throwsFormatException,
    );
  });
  test('Traditional example: 10000 at 2 rupees per 100 for 6 months', () {
    final spec = calculatorById('traditional');
    final r = CalculationEngine.run(spec.id, spec.defaults());
    expect(r.metrics.first.value, 1200);
    expect(r.metrics[1].value, 11200);
  });
  test('Monthly daily yearly and dated simple interest', () {
    for (final pair in [
      ('monthly', 6.0, 600.0),
      ('daily', 365.0, 1200.0),
      ('yearly', 2.0, 2400.0),
    ]) {
      final input = {
        ...calculatorById(pair.$1).defaults(),
        'amount': 10000.0,
        'rate': 12.0,
        'duration': pair.$2,
      };
      expect(
        CalculationEngine.run(pair.$1, input).metrics.first.value,
        pair.$3,
      );
    }
    final input = {
      ...calculatorById('dates').defaults(),
      'amount': 10000.0,
      'rate': 10.0,
      'start': '2024-01-01',
      'end': '2025-01-01',
      'basis': 1.0,
    };
    expect(CalculationEngine.run('dates', input).metrics.first.value, 1000);
  });
  for (final spec in calculators.where((c) => c.id != 'comparison')) {
    test('${spec.id} defaults produce finite results', () {
      final result = CalculationEngine.run(spec.id, spec.defaults());
      expect(result.metrics, isNotEmpty);
      for (final m in result.metrics) {
        expect(m.value.isFinite, isTrue);
      }
    });
  }
  test('All calculator titles, descriptions and fields are translated', () {
    for (final s in calculators) {
      expect(hindi.containsKey(s.title), isTrue, reason: s.title);
      expect(hindi.containsKey(s.description), isTrue, reason: s.description);
      for (final f in s.fields) {
        expect(hindi.containsKey(f.label), isTrue, reason: f.label);
        for (final option in f.options?.values ?? <String>[]) {
          expect(hindi.containsKey(option), isTrue, reason: option);
        }
      }
    }
  });
}
