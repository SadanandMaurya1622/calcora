# Calculation specification

All rates are configurable illustrative values, not a feed of current financial product rates. Monetary values use two decimal places in all currencies. Negative inputs, non-finite values, reversed date ranges, unsupported compounding, excessive durations and out-of-range outputs are rejected. Maximum numeric input is 10^12 unless a field has a smaller limit; maximum absolute monetary result is 10^13. Large but supported results remain within Dart's exact integer minor-unit range.

## Loans

EMI = P r / (1 - (1+r)^(-n)); r = annual percentage / 1200. Zero rate uses P/n. Down payment reduces P and may not exceed the entered price/principal. Processing fees are additional fixed cash charges, not financed into the loan. The schedule rounds interest, regular payment, extra principal and charges to cents. Final regular payment is adjusted to settle the debt. Sum of principal payments equals original principal and final balance is exactly zero. Months must be integral and between 1 and 1200.

Payment dates are monthly anniversaries from the original start date. A day beyond a month's last day is clamped to that month-end; subsequent dates retain the original anchor (31 January → 28/29 February → 31 March). Holidays and bank working-day adjustments are excluded.

Prepayments happen after the scheduled payment in the selected installment. Monthly extra payments begin with installment 1. Extra principal is capped at the outstanding debt. Fees are calculated on the actual extra amount and paid separately. Reduce tenure retains regular EMI; reduce EMI recalculates over the original remaining installments whenever extra principal is paid. Interest savings and savings after charges are distinct.

Loan eligibility applies a user-selected obligation/income ratio, subtracts existing monthly EMIs, and calculates the present value of the remaining payment capacity. It is not a credit decision. Comparison highlights lowest regular EMI and lowest all-in loan cost separately, including ties, without ranking lenders.

## Interest and calendar conventions

Simple interest = P × annual percentage × year fraction / 100. Monthly uses months/12; daily uses actual days/365. Calendar date calculations discard time zones and time of day. The start date is excluded and the end date included.

- Actual/365 uses actual days / 365, including leap-day interest.
- Actual/Actual splits the interval across calendar years and divides each portion by 365 or 366.
- 30E/360 caps both day numbers at 30 (European convention). February is not artificially changed to day 30.

Traditional lending accepts interest per 100 for the selected daily, monthly or annual period. Manual duration is a number of those periods. Dated daily interest uses actual days; monthly uses year fraction × 12; yearly uses the selected year fraction. There is no compounding. Rate 2 per 100 monthly is 2% per month, not 2% per year.

## Investments

- Compound interest / FD / lump sum: P × (1 + rate/(100×f))^(f×years), with annual, semiannual, quarterly, monthly or daily nominal compounding. Partial periods use fractional exponents.
- SIP: monthly nominal rate = annual rate/12; monthly deposits form an ordinary annuity, optionally multiplied by (1+r) for beginning-of-month deposits. At 0%, maturity is exactly contributions.
- RD: sum the individual beginning-of-month deposits compounded for each deposit's remaining period. Bank rounding, quarterly posting and early-withdrawal conventions may differ.
- PPF: annual deposit by 5 April, interest credited yearly at a constant assumed rate, annual contribution 500–150,000 and projection 15–50 years. Extension periods use the same illustrative annual-deposit convention. No withdrawals or changing quarterly rates. Cent-rounded annual interest is an estimate; actual account rounding may differ.
- Inflation: future cost = present × (1+inflation)^years. Purchasing power divides by the same factor. SIP/lump-sum inflation-adjusted maturity discounts the terminal value; it is not an inflation-adjusted profit calculation across dated contributions.
- Absolute return = (final / invested - 1) × 100. CAGR = ((final/invested)^(1/years)-1) × 100. Invested amount and years must be greater than zero. A total loss produces -100%.

## Everyday

GST added = base × rate/100. GST removed recovers base = inclusive/(1+rate/100); the tax is the difference. CGST rounds half the tax and SGST takes the remainder to reconcile. Discount is capped at 100%. Profit/loss percentage uses cost price as denominator. A zero cost basis is rejected.

## Local loan ledger

Simple interest accrues only on unpaid principal using Actual/365. At each payment date interest is rounded to cents, payment clears unpaid interest first, then principal. Unpaid interest is never capitalized. Multiple same-day payments have no intervening accrual. Backdated partial payments trigger a full chronological recalculation; any payment that would overpay at its position is rejected. Future payments and payments before the loan date are rejected. Remaining balance is computed as of today. Paid records cease accruing. Overdue begins the calendar day after the due date, with no penalty rate assumed.
