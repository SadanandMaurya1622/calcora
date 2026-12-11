import '../constants/calculators.dart';
import 'finance.dart';

class Metric {
  const Metric(this.label, this.value, {this.unit = 'money'});
  final String label, unit;
  final double value;
}

class Calculation {
  const Calculation(
    this.metrics, {
    this.schedule = const [],
    this.growth = const [],
    this.principal = 0,
    this.gain = 0,
    this.notes = const [],
  });
  final List<Metric> metrics;
  final List<PaymentRow> schedule;
  final List<double> growth;
  final double principal, gain;
  final List<String> notes;
}

class CalculationEngine {
  static Calculation run(String id, Map<String, dynamic> input) {
    final spec = calculatorById(id);
    for (final f in spec.fields) {
      if (f.date) {
        DateTime.parse(input[f.key] as String);
        continue;
      }
      final v = (input[f.key] as num).toDouble();
      check(v, f.label, min: f.min, max: f.max);
      if (f.key == 'prepayMonth' && v != v.roundToDouble()) {
        throw const FormatException('Use a whole installment number');
      }
      if (f.options != null &&
          (!f.options!.containsKey(v.toInt()) || v != v.toInt())) {
        throw const FormatException('Invalid selection');
      }
    }
    double n(String key, [double fallback = 0]) =>
        (input[key] as num?)?.toDouble() ?? fallback;
    DateTime date(String key) => DateTime.parse(input[key] as String);
    final amount = n('amount'), rate = n('rate');
    final years = n('duration') / (n('unit') == 1 ? 12 : 1);
    int months() {
      final value = years * 12;
      if ((value - value.round()).abs() > 0.000001 ||
          value < 1 ||
          value > 1200) {
        throw const FormatException(
          'Duration must be whole months, up to 100 years',
        );
      }
      return value.round();
    }

    if ([
      'emi',
      'home',
      'personal',
      'car',
      'bike',
      'education',
      'prepayment',
    ].contains(id)) {
      final principal = money(amount - n('down'));
      check(principal, 'Loan after down payment', min: 0.01);
      final original = Finance.loan(
        principal: principal,
        annualRate: rate,
        months: months(),
        start: date('start'),
        fees: n('fees'),
      );
      final result = id == 'prepayment'
          ? Finance.loan(
              principal: principal,
              annualRate: rate,
              months: months(),
              start: date('start'),
              fees: n('fees'),
              oneTime: n('oneTime'),
              prepayMonth: n('prepayMonth', 1).toInt(),
              monthlyExtra: n('extra'),
              prepayFeePercent: n('prepayFee'),
              mode: n('mode') == 0 ? PrepayMode.tenure : PrepayMode.emi,
            )
          : original;
      return Calculation(
        [
          Metric('Monthly EMI', result.emi),
          Metric('Principal amount', principal),
          Metric('Total interest', result.interest),
          Metric('Total repayment', result.repayment),
          Metric('Additional charges', result.charges),
          Metric('Total loan cost', result.cost),
          if (id == 'prepayment') ...[
            Metric(
              'Interest savings',
              money(original.interest - result.interest),
            ),
            Metric(
              'Net savings after charges',
              money(original.cost - result.cost),
            ),
            Metric(
              'Months saved',
              (original.rows.length - result.rows.length).toDouble(),
              unit: 'count',
            ),
            Metric(
              'Final regular installment',
              result.rows.last.payment - result.rows.last.extra,
            ),
          ],
        ],
        schedule: result.rows,
        principal: principal,
        gain: result.interest,
        notes: [
          'Reducing balance • monthly interest • installments rounded to 2 decimals',
          'Loan cost excludes down payment; charges are paid separately.',
          if (id == 'education')
            'No moratorium is assumed. Start date is the repayment-phase opening date.',
        ],
      );
    }
    if (id == 'eligibility') {
      final p = Finance.eligibility(
        n('income'),
        n('obligations'),
        n('ratio'),
        rate,
        months(),
      );
      return Calculation(
        [
          Metric('Estimated eligible loan', p),
          Metric('Monthly EMI', Finance.emi(p, rate, months())),
        ],
        notes: [
          'Estimate based on your income ratio; approval depends on lender criteria.',
        ],
      );
    }
    if ([
      'simple',
      'monthly',
      'daily',
      'yearly',
      'traditional',
      'dates',
    ].contains(id)) {
      var time = switch (id) {
        'monthly' => n('duration') / 12,
        'daily' => n('duration') / 365,
        _ => years,
      };
      final notes = <String>['Simple interest • no compounding'];
      if (id == 'dates' || (id == 'traditional' && n('dated') == 1)) {
        time = yearFraction(
          date('start'),
          date('end'),
          DayBasis.values[n('basis').toInt()],
        );
        notes.add(basisField.options![n('basis').toInt()]!);
        notes.add(
          'Start excluded, end included; calendar dates ignore time zones.',
        );
      }
      double interest;
      if (id == 'traditional') {
        final frequency = n('frequency').toInt();
        final periods = n('dated') == 0
            ? n('duration')
            : frequency == 0
            ? daysBetween(date('start'), date('end')).toDouble()
            : time * (frequency == 1 ? 12 : 1);
        interest = money(amount * rate / 100 * periods);
        notes.add(
          'Rate per 100 per selected period. Monthly date calculations use year fraction × 12.',
        );
      } else {
        interest = Finance.simple(amount, rate, time);
      }
      return Calculation(
        [
          Metric('Total interest', interest),
          Metric('Total payable', money(amount + interest)),
          Metric('Principal amount', amount),
        ],
        principal: amount,
        gain: interest,
        notes: notes,
      );
    }
    if (['compound', 'fd', 'lumpsum', 'sip', 'rd', 'ppf'].contains(id)) {
      final freq = n('frequency', 1).toInt();
      var invested = amount;
      late double maturity;
      final growth = <double>[0];
      final count = id == 'ppf' ? n('duration').toInt() : months();
      double at(int t) => switch (id) {
        'sip' => Finance.sip(amount, rate, t, beginning: n('timing') == 1),
        'rd' => Finance.rd(amount, rate, t, freq),
        'ppf' => _ppfGrowth(amount, rate, t),
        _ => Finance.compound(amount, rate, t / 12, freq),
      };
      if (id == 'ppf') {
        if (n('duration') != count) {
          throw const FormatException('Use whole years');
        }
        maturity = Finance.ppf(amount, rate, count);
        invested = amount * count;
      } else {
        maturity = at(count);
        if (id == 'sip' || id == 'rd') invested = amount * count;
      }
      for (var t = 1; t <= count; t++) {
        growth.add(at(t));
      }
      if (!['sip', 'rd', 'ppf'].contains(id)) growth[0] = amount;
      return Calculation(
        [
          Metric('Estimated maturity', maturity),
          Metric('Total invested', money(invested)),
          Metric('Estimated returns', money(maturity - invested)),
          if (input.containsKey('inflation'))
            Metric(
              'Inflation-adjusted maturity',
              Finance.presentValue(maturity, n('inflation'), years),
            ),
        ],
        growth: growth,
        principal: invested,
        gain: money(maturity - invested),
        notes: [
          'Investment returns are estimates, not guaranteed. Taxes are excluded.',
          if (id == 'sip')
            'Nominal annual rate / 12; deposit timing as selected.',
          if (id == 'rd')
            'Deposits at month start; fractional compounding periods. Bank conventions may differ.',
          if (id == 'ppf')
            'Annual deposit by 5 April; constant assumed rate; annual interest credit. No withdrawals.',
        ],
      );
    }
    if (id == 'returns') {
      final r = Finance.returns(amount, n('final'), years);
      return Calculation(
        [
          Metric('Net return', r.gain),
          Metric('Absolute return', r.absolute, unit: '%'),
          Metric('Annualized return (CAGR)', r.cagr, unit: '%'),
        ],
        notes: [
          'Investment returns are estimates, not guaranteed. Taxes are excluded.',
        ],
      );
    }
    if (id == 'gst') {
      final r = Finance.gst(amount, rate, inclusive: n('inclusive') == 1);
      return Calculation([
        Metric('Total amount', r.gross),
        Metric('Base amount', r.net),
        Metric('GST amount', r.tax),
        Metric('CGST (half)', money(r.tax / 2)),
        Metric('SGST (remainder)', money(r.tax - money(r.tax / 2))),
      ]);
    }
    if (id == 'discount') {
      final r = Finance.discount(amount, rate);
      return Calculation([
        Metric('Final price', r.payable),
        Metric('You save', r.saved),
      ]);
    }
    if (id == 'percentage') {
      return Calculation([Metric('Result', Finance.percentage(amount, rate))]);
    }
    if (id == 'profit') {
      final r = Finance.profit(amount, n('selling'));
      return Calculation([
        Metric('Profit / loss', r.profit),
        Metric('Profit / loss percentage', r.percent, unit: '%'),
      ]);
    }
    if (id == 'inflation') {
      return Calculation(
        [
          Metric('Future cost', Finance.inflation(amount, rate, years)),
          Metric(
            'Today’s purchasing power',
            Finance.presentValue(amount, rate, years),
          ),
        ],
        growth: [
          for (var y = 0; y <= years.ceil(); y++)
            Finance.inflation(amount, rate, y.toDouble()),
        ],
      );
    }
    throw const FormatException('Unknown calculator');
  }

  static double _ppfGrowth(double p, double r, int years) {
    var total = 0.0;
    for (var i = 0; i < years; i++) {
      total = money((total + p) * (1 + r / 100));
    }
    return total;
  }
}
