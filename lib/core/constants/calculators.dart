import 'package:flutter/material.dart';
import '../utils/finance.dart';

class FieldSpec {
  const FieldSpec(
    this.key,
    this.label,
    this.initial, {
    this.min = 0,
    this.max = 1e12,
    this.sliderMax = 1000000,
    this.unit = '',
    this.options,
    this.date = false,
  });
  final String key, label, unit;
  final double initial, min, max, sliderMax;
  final Map<int, String>? options;
  final bool date;
}

const amountField = FieldSpec(
  'amount',
  'Principal amount',
  500000,
  sliderMax: 5000000,
);
const rateField = FieldSpec(
  'rate',
  'Annual interest rate',
  8.5,
  max: 100,
  sliderMax: 30,
  unit: '%',
);
const durationField = FieldSpec(
  'duration',
  'Duration',
  5,
  min: 1,
  max: 1200,
  sliderMax: 30,
);
const unitField = FieldSpec(
  'unit',
  'Duration type',
  0,
  options: {0: 'Years', 1: 'Months'},
);
const frequencyField = FieldSpec(
  'frequency',
  'Compounding frequency',
  4,
  options: {
    1: 'Yearly',
    2: 'Half-yearly',
    4: 'Quarterly',
    12: 'Monthly',
    365: 'Daily',
  },
);
const startField = FieldSpec('start', 'Start date', 0, date: true);
const endField = FieldSpec('end', 'End date', 0, date: true);
const basisField = FieldSpec(
  'basis',
  'Day-count convention',
  0,
  options: {0: 'Actual / 365', 1: 'Actual / Actual', 2: '30E / 360'},
);
const loanFields = [
  amountField,
  rateField,
  durationField,
  unitField,
  FieldSpec('fees', 'Processing fee', 0),
  FieldSpec('down', 'Down payment', 0),
  startField,
];

class CalculatorSpec {
  const CalculatorSpec(
    this.id,
    this.title,
    this.category,
    this.icon,
    this.fields,
    this.description,
  );
  final String id, title, category, description;
  final IconData icon;
  final List<FieldSpec> fields;
  Map<String, dynamic> defaults() => {
    for (final f in fields)
      f.key: f.date
          ? (f.key == 'end'
                    ? addMonths(DateTime.now(), 6)
                    : dateOnly(DateTime.now()))
                .toIso8601String()
          : f.initial,
  };
}

const calculators = <CalculatorSpec>[
  CalculatorSpec(
    'emi',
    'EMI Calculator',
    'Loans',
    Icons.calculate_outlined,
    loanFields,
    'Plan your monthly repayments',
  ),
  CalculatorSpec(
    'home',
    'Home Loan',
    'Loans',
    Icons.home_outlined,
    loanFields,
    'Make room for your dream home',
  ),
  CalculatorSpec(
    'personal',
    'Personal Loan',
    'Loans',
    Icons.person_outline,
    loanFields,
    'Borrow with a clearer picture',
  ),
  CalculatorSpec(
    'car',
    'Car Loan',
    'Loans',
    Icons.directions_car_outlined,
    loanFields,
    'Plan your next set of wheels',
  ),
  CalculatorSpec(
    'bike',
    'Bike Loan',
    'Loans',
    Icons.two_wheeler_outlined,
    loanFields,
    'A smarter way to ride',
  ),
  CalculatorSpec(
    'education',
    'Education Loan',
    'Loans',
    Icons.school_outlined,
    loanFields,
    'Plan repayments after disbursement',
  ),
  CalculatorSpec(
    'comparison',
    'Loan Comparison',
    'Loans',
    Icons.compare_arrows_rounded,
    [],
    'Compare up to three offers',
  ),
  CalculatorSpec(
    'prepayment',
    'Loan Prepayment',
    'Loans',
    Icons.savings_outlined,
    [
      ...loanFields,
      FieldSpec('oneTime', 'One-time prepayment', 50000),
      FieldSpec(
        'prepayMonth',
        'Prepayment installment',
        12,
        min: 1,
        max: 1200,
        sliderMax: 60,
      ),
      FieldSpec('extra', 'Monthly prepayment', 0),
      FieldSpec(
        'prepayFee',
        'Prepayment charge',
        0,
        max: 100,
        sliderMax: 10,
        unit: '%',
      ),
      FieldSpec(
        'mode',
        'Prepayment option',
        0,
        options: {0: 'Reduce tenure', 1: 'Reduce EMI'},
      ),
    ],
    'See how extra payments help',
  ),
  CalculatorSpec(
    'eligibility',
    'Loan Eligibility',
    'Loans',
    Icons.verified_user_outlined,
    [
      FieldSpec('income', 'Monthly income', 50000),
      FieldSpec('obligations', 'Existing monthly EMIs', 5000),
      FieldSpec(
        'ratio',
        'Income available for EMIs',
        40,
        max: 100,
        sliderMax: 100,
        unit: '%',
      ),
      rateField,
      durationField,
      unitField,
    ],
    'Estimate a comfortable borrowing limit',
  ),
  CalculatorSpec(
    'simple',
    'Simple Interest',
    'Interest',
    Icons.percent_rounded,
    [amountField, rateField, durationField, unitField],
    'Interest on your original principal',
  ),
  CalculatorSpec(
    'compound',
    'Compound Interest',
    'Interest',
    Icons.auto_graph_rounded,
    [amountField, rateField, durationField, unitField, frequencyField],
    'Watch interest earn interest',
  ),
  CalculatorSpec(
    'monthly',
    'Monthly Interest',
    'Interest',
    Icons.calendar_month_outlined,
    [
      amountField,
      rateField,
      FieldSpec('duration', 'Months', 6, min: 1, max: 1200, sliderMax: 60),
    ],
    'Simple interest, month by month',
  ),
  CalculatorSpec(
    'daily',
    'Daily Interest',
    'Interest',
    Icons.today_outlined,
    [
      amountField,
      rateField,
      FieldSpec('duration', 'Days', 30, min: 1, max: 36500, sliderMax: 365),
    ],
    'Actual days with a 365-day year',
  ),
  CalculatorSpec(
    'yearly',
    'Yearly Interest',
    'Interest',
    Icons.event_note_outlined,
    [
      amountField,
      rateField,
      FieldSpec('duration', 'Years', 1, min: 1, max: 100, sliderMax: 30),
    ],
    'Annual simple interest',
  ),
  CalculatorSpec(
    'traditional',
    'Rupees per ₹100',
    'Interest',
    Icons.currency_rupee_rounded,
    [
      FieldSpec('amount', 'Principal amount', 10000),
      FieldSpec('rate', 'Interest per ₹100', 2, max: 100, sliderMax: 10),
      FieldSpec(
        'frequency',
        'Interest frequency',
        1,
        options: {0: 'Daily', 1: 'Monthly', 2: 'Yearly'},
      ),
      FieldSpec(
        'dated',
        'Duration method',
        0,
        options: {0: 'Manual duration', 1: 'Date to date'},
      ),
      FieldSpec(
        'duration',
        'Number of periods',
        6,
        min: 0,
        max: 36500,
        sliderMax: 60,
      ),
      startField,
      endField,
      basisField,
    ],
    'रुपये सैकड़ा • Simple, familiar calculations',
  ),
  CalculatorSpec(
    'dates',
    'Date-to-Date Interest',
    'Interest',
    Icons.date_range_outlined,
    [amountField, rateField, startField, endField, basisField],
    'Calculate for an exact date range',
  ),
  CalculatorSpec(
    'sip',
    'SIP Calculator',
    'Investments',
    Icons.trending_up_rounded,
    [
      FieldSpec('amount', 'Monthly investment', 5000),
      rateField,
      durationField,
      unitField,
      FieldSpec(
        'timing',
        'Deposit timing',
        0,
        options: {0: 'End of month', 1: 'Beginning of month'},
      ),
      FieldSpec(
        'inflation',
        'Inflation rate',
        6,
        max: 100,
        sliderMax: 20,
        unit: '%',
      ),
    ],
    'Small steps. Bigger possibilities.',
  ),
  CalculatorSpec(
    'fd',
    'Fixed Deposit',
    'Investments',
    Icons.account_balance_outlined,
    [amountField, rateField, durationField, unitField, frequencyField],
    'Estimate your deposit maturity',
  ),
  CalculatorSpec(
    'rd',
    'Recurring Deposit',
    'Investments',
    Icons.repeat_rounded,
    [
      FieldSpec('amount', 'Monthly deposit', 5000),
      rateField,
      durationField,
      unitField,
      frequencyField,
    ],
    'Build a regular saving habit',
  ),
  CalculatorSpec(
    'lumpsum',
    'Lump Sum',
    'Investments',
    Icons.donut_small_outlined,
    [
      amountField,
      rateField,
      durationField,
      unitField,
      frequencyField,
      FieldSpec(
        'inflation',
        'Inflation rate',
        6,
        max: 100,
        sliderMax: 20,
        unit: '%',
      ),
    ],
    'Give your savings time to grow',
  ),
  CalculatorSpec(
    'ppf',
    'PPF Calculator',
    'Investments',
    Icons.shield_outlined,
    [
      FieldSpec(
        'amount',
        'Annual contribution',
        150000,
        min: 500,
        max: 150000,
        sliderMax: 150000,
      ),
      rateField,
      FieldSpec('duration', 'Years', 15, min: 15, max: 50, sliderMax: 50),
    ],
    'A long-term savings estimate',
  ),
  CalculatorSpec(
    'returns',
    'Investment Return',
    'Investments',
    Icons.insights_outlined,
    [
      amountField,
      FieldSpec('final', 'Final value', 750000),
      FieldSpec('duration', 'Years', 5, min: 0.01, max: 100, sliderMax: 30),
    ],
    'Understand growth and annual returns',
  ),
  CalculatorSpec(
    'gst',
    'GST Calculator',
    'Everyday',
    Icons.receipt_long_outlined,
    [
      FieldSpec('amount', 'Amount', 1000),
      FieldSpec('rate', 'GST rate', 18, max: 100, sliderMax: 28, unit: '%'),
      FieldSpec(
        'inclusive',
        'Tax treatment',
        0,
        options: {0: 'Add GST', 1: 'Remove GST'},
      ),
    ],
    'Add or remove goods and services tax',
  ),
  CalculatorSpec(
    'discount',
    'Discount Calculator',
    'Everyday',
    Icons.sell_outlined,
    [
      FieldSpec('amount', 'Original price', 1000),
      FieldSpec('rate', 'Discount', 20, max: 100, sliderMax: 100, unit: '%'),
    ],
    'Know what you actually save',
  ),
  CalculatorSpec(
    'percentage',
    'Percentage Calculator',
    'Everyday',
    Icons.percent_rounded,
    [
      FieldSpec('amount', 'Base amount', 1000),
      FieldSpec(
        'rate',
        'Percentage',
        15,
        max: 10000,
        sliderMax: 100,
        unit: '%',
      ),
    ],
    'Quick percentages, made simple',
  ),
  CalculatorSpec(
    'profit',
    'Profit & Loss',
    'Everyday',
    Icons.balance_outlined,
    [
      FieldSpec('amount', 'Cost price', 1000, min: 0.01),
      FieldSpec('selling', 'Selling price', 1200),
    ],
    'Calculate profit, loss and margin',
  ),
  CalculatorSpec(
    'inflation',
    'Inflation Calculator',
    'Everyday',
    Icons.show_chart_rounded,
    [
      amountField,
      FieldSpec(
        'rate',
        'Inflation rate',
        6,
        max: 100,
        sliderMax: 20,
        unit: '%',
      ),
      durationField,
      unitField,
    ],
    'See the future cost of today’s money',
  ),
];
CalculatorSpec calculatorById(String id) =>
    calculators.firstWhere((c) => c.id == id);
