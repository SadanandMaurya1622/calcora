import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants/calculators.dart';
import '../../core/database/app_database.dart';
import '../../core/localization/strings.dart';
import '../../core/services/reminders.dart';
import '../../core/utils/finance.dart';
import '../../core/widgets/common.dart';
import '../history/history_record.dart';
import '../reports/report_actions.dart';
import '../reports/report_service.dart';
import '../settings/settings_model.dart';
import 'loan_record.dart';

Future<void> syncReminders(WidgetRef ref) async {
  try {
    await ReminderService.instance.sync(
      ref.read(databaseProvider),
      ref.read(settingsProvider),
    );
  } catch (_) {
    /* Core ledger remains available without notifications. */
  }
}

class TrackerScreen extends ConsumerWidget {
  const TrackerScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Loan Tracker'))),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => context.push('/tracker/new'),
      icon: const Icon(Icons.add),
      label: Text(context.tr('Add record')),
    ),
    body: PageBody(
      children: [
        Text(context.tr('Keep a private record of money lent and borrowed.')),
        const SizedBox(height: 20),
        ref
            .watch(loansProvider)
            .when(
              data: (loans) => loans.isEmpty
                  ? const EmptyState(
                      'No loans recorded',
                      'Keep a private record of money lent and borrowed.',
                      icon: Icons.account_balance_wallet_outlined,
                    )
                  : Column(
                      children: loans
                          .map((loan) => _LoanTile(loan: loan))
                          .toList(),
                    ),
              loading: () => const LinearProgressIndicator(),
              error: (e, s) =>
                  Text(context.tr('Something went wrong. Please try again.')),
            ),
        const SizedBox(height: 100),
      ],
    ),
  );
}

class _LoanTile extends ConsumerWidget {
  const _LoanTile({required this.loan});
  final LoanRecord loan;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final current = ref.watch(settingsProvider);
    final settings = AppSettings.fromJson({
      ...current.toJson(),
      'currency': loan.currency,
    });
    return ref
        .watch(paymentsProvider(loan.id))
        .when(
          data: (payments) {
            final b = ledgerBalance(loan, payments, DateTime.now());
            final status = ledgerStatus(loan, b, DateTime.now());
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Card(
                child: ListTile(
                  onTap: () => context.push('/tracker/${loan.id}'),
                  leading: CircleAvatar(
                    child: Icon(
                      loan.lent
                          ? Icons.north_east_rounded
                          : Icons.south_west_rounded,
                    ),
                  ),
                  title: Text(
                    loan.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    '${context.tr(loan.lent ? 'Lent' : 'Borrowed')} • ${settings.format(b.outstanding)}\n${context.tr('Due date')}: ${DateFormat.yMMMd(settings.language).format(loan.due)}',
                  ),
                  isThreeLine: true,
                  trailing: StatusBadge(
                    status,
                    color: status == 'Overdue'
                        ? const Color(0xFFB45309)
                        : const Color(0xFF087F5B),
                  ),
                ),
              ),
            );
          },
          loading: () => const LinearProgressIndicator(),
          error: (e, s) => Text(context.tr('Check the entered values')),
        );
  }
}

class NewLoanScreen extends ConsumerStatefulWidget {
  const NewLoanScreen({super.key});
  @override
  ConsumerState<NewLoanScreen> createState() => _NewLoanScreenState();
}

class _NewLoanScreenState extends ConsumerState<NewLoanScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      mobile = TextEditingController(),
      notes = TextEditingController();
  double amount = 10000, rate = 0;
  DateTime start = dateOnly(DateTime.now()), due = addMonths(DateTime.now(), 1);
  bool lent = true, reminder = false, busy = false;
  @override
  void dispose() {
    name.dispose();
    mobile.dispose();
    notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(context.tr('Add record'))),
    body: PageBody(
      children: [
        Form(
          key: form,
          child: Surface(
            child: Column(
              children: [
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(
                      value: true,
                      label: Text(context.tr('Lent')),
                      icon: const Icon(Icons.north_east),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text(context.tr('Borrowed')),
                      icon: const Icon(Icons.south_west),
                    ),
                  ],
                  selected: {lent},
                  onSelectionChanged: (s) => setState(() => lent = s.first),
                ),
                const SizedBox(height: 24),
                TextFormField(
                  controller: name,
                  maxLength: 120,
                  decoration: InputDecoration(labelText: context.tr('Name')),
                  validator: (v) => v == null || v.trim().isEmpty
                      ? context.tr('Please enter a valid value')
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: mobile,
                  maxLength: 32,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: context.tr('Mobile number (optional)'),
                  ),
                ),
                const SizedBox(height: 12),
                NumberInput(
                  spec: const FieldSpec(
                    'amount',
                    'Loan amount',
                    10000,
                    min: 0.01,
                  ),
                  value: amount,
                  onChanged: (v) => setState(() => amount = v),
                  sliders: false,
                ),
                NumberInput(
                  spec: rateField,
                  value: rate,
                  onChanged: (v) => setState(() => rate = v),
                  sliders: false,
                ),
                FieldInput(
                  spec: startField,
                  value: start.toIso8601String(),
                  onChanged: (v) => setState(() => start = DateTime.parse(v)),
                ),
                FieldInput(
                  spec: const FieldSpec('due', 'Due date', 0, date: true),
                  value: due.toIso8601String(),
                  onChanged: (v) => setState(() => due = DateTime.parse(v)),
                ),
                TextFormField(
                  controller: notes,
                  maxLines: 3,
                  maxLength: 2000,
                  decoration: InputDecoration(labelText: context.tr('Notes')),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(context.tr('Payment reminder')),
                  subtitle: Text(context.tr('Remind me on the due date')),
                  value: reminder,
                  onChanged: (v) => setState(() => reminder = v),
                ),
                Text(
                  context.tr(
                    'Simple interest on outstanding principal • Actual / 365 • payments clear interest first.',
                  ),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: busy ? null : _save,
                  icon: const Icon(Icons.check),
                  label: Text(context.tr('Save record')),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
  Future<void> _save() async {
    if (!form.currentState!.validate()) return;
    final loan = LoanRecord(
      id: newId(),
      name: name.text.trim(),
      amount: amount,
      rate: rate,
      start: start,
      due: due,
      mobile: mobile.text.trim(),
      notes: notes.text.trim(),
      lent: lent,
      reminder: reminder,
      currency: ref.read(settingsProvider).currency,
    );
    try {
      loan.validate();
    } catch (_) {
      toast(context, 'Check the entered values');
      return;
    }
    setState(() => busy = true);
    await guard(context, () async {
      if (reminder) {
        final granted = await ReminderService.instance.requestPermission();
        if (granted) {
          await ref
              .read(settingsProvider.notifier)
              .update('notifications', true);
        } else if (mounted) {
          toast(context, 'Notification permission was not granted.');
        }
      }
      await ref.read(databaseProvider).saveLoan(loan);
      ref.invalidate(loansProvider);
      await syncReminders(ref);
      if (mounted) context.pop();
    });
    if (mounted) setState(() => busy = false);
  }
}

class LoanDetailScreen extends ConsumerWidget {
  const LoanDetailScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) => ref
      .watch(loansProvider)
      .when(
        loading: () =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
        error: (e, s) => Scaffold(
          body: Center(
            child: Text(context.tr('Something went wrong. Please try again.')),
          ),
        ),
        data: (loans) {
          final matches = loans.where((l) => l.id == id);
          if (matches.isEmpty) {
            return Scaffold(
              appBar: AppBar(),
              body: const EmptyState(
                'No loans recorded',
                'Keep a private record of money lent and borrowed.',
              ),
            );
          }
          final loan = matches.first;
          return ref
              .watch(paymentsProvider(id))
              .when(
                loading: () => const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
                error: (e, s) => Scaffold(
                  appBar: AppBar(),
                  body: Text(
                    context.tr('Something went wrong. Please try again.'),
                  ),
                ),
                data: (payments) {
                  final current = ref.watch(settingsProvider);
                  final settings = AppSettings.fromJson({
                    ...current.toJson(),
                    'currency': loan.currency,
                  });
                  final b = ledgerBalance(loan, payments, DateTime.now());
                  final results = {
                    context.tr('Original principal'): settings.format(
                      loan.amount,
                    ),
                    context.tr('Accrued interest'): settings.format(b.interest),
                    context.tr('Total paid'): settings.format(b.paid),
                    context.tr('Outstanding balance'): settings.format(
                      b.outstanding,
                    ),
                  };
                  final report = ReportData(
                    title: '${context.tr('Statement')} • ${loan.name}',
                    inputs: {
                      context.tr('Name'): loan.name,
                      context.tr('Direction'): context.tr(
                        loan.lent ? 'Lent' : 'Borrowed',
                      ),
                      context.tr('Annual interest rate'): '${loan.rate}%',
                      context.tr('Start date'): DateFormat.yMMMd().format(
                        loan.start,
                      ),
                      context.tr('Due date'): DateFormat.yMMMd().format(
                        loan.due,
                      ),
                      context.tr('Notes'): loan.notes,
                    },
                    results: results,
                    headers: [
                      'Payment date',
                      'Payment amount',
                      'Notes',
                    ].map(context.tr).toList(),
                    rows: payments
                        .map(
                          (p) => [
                            DateFormat.yMMMd().format(p.date),
                            settings.format(p.amount),
                            p.note,
                          ],
                        )
                        .toList(),
                    notes: [
                      context.tr(
                        'Simple interest on outstanding principal • Actual / 365 • payments clear interest first.',
                      ),
                    ],
                  );
                  return Scaffold(
                    appBar: AppBar(
                      title: Text(loan.name),
                      actions: [
                        IconButton(
                          tooltip: context.tr('Delete'),
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            if (await confirm(
                              context,
                              'Delete this record and its payments?',
                            )) {
                              await ref.read(databaseProvider).deleteLoan(id);
                              ref.invalidate(loansProvider);
                              await syncReminders(ref);
                              if (context.mounted) context.pop();
                            }
                          },
                        ),
                      ],
                    ),
                    body: PageBody(
                      children: [
                        StatusBadge(ledgerStatus(loan, b, DateTime.now())),
                        const SizedBox(height: 20),
                        Surface(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(context.tr('Outstanding balance')),
                              const SizedBox(height: 8),
                              FittedBox(
                                child: Text(
                                  settings.format(b.outstanding),
                                  style: Theme.of(
                                    context,
                                  ).textTheme.headlineLarge,
                                ),
                              ),
                              const SizedBox(height: 16),
                              for (final r in results.entries)
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: Row(
                                    children: [
                                      Expanded(child: Text(r.key)),
                                      Text(r.value),
                                    ],
                                  ),
                                ),
                              Text(
                                '${context.tr('Due date')}: ${DateFormat.yMMMd(settings.language).format(loan.due)}',
                              ),
                              if (loan.mobile.isNotEmpty) Text(loan.mobile),
                              if (loan.notes.isNotEmpty) Text(loan.notes),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (b.outstanding > 0)
                          FilledButton.icon(
                            onPressed: () => _payment(context, ref, loan),
                            icon: const Icon(Icons.add),
                            label: Text(context.tr('Add payment')),
                          ),
                        const SectionTitle('Payment history'),
                        if (payments.isEmpty)
                          Text(context.tr('No payments yet')),
                        for (final p in payments)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(settings.format(p.amount)),
                            subtitle: Text(
                              '${DateFormat.yMMMd(settings.language).format(p.date)}\n${p.note}',
                            ),
                            trailing: IconButton(
                              tooltip: context.tr('Delete'),
                              icon: const Icon(Icons.delete_outline),
                              onPressed: () async {
                                if (await confirm(
                                  context,
                                  'Delete this payment?',
                                )) {
                                  await ref
                                      .read(databaseProvider)
                                      .deletePayment(p.id);
                                  ref.invalidate(paymentsProvider(id));
                                  await syncReminders(ref);
                                }
                              },
                            ),
                          ),
                        const SizedBox(height: 24),
                        ReportActions(data: report, settings: settings),
                        const SizedBox(height: 20),
                        Text(
                          context.tr(
                            'Simple interest on outstanding principal • Actual / 365 • payments clear interest first.',
                          ),
                        ),
                      ],
                    ),
                  );
                },
              );
        },
      );
  Future<void> _payment(
    BuildContext context,
    WidgetRef ref,
    LoanRecord loan,
  ) async {
    double amount = 0;
    DateTime date = dateOnly(DateTime.now());
    final note = TextEditingController();
    bool saving = false;
    await showDialog<void>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (c, setState) => AlertDialog(
          title: Text(c.tr('Add payment')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                NumberInput(
                  spec: const FieldSpec(
                    'payment',
                    'Payment amount',
                    0,
                    min: 0.01,
                  ),
                  value: amount,
                  sliders: false,
                  onChanged: (v) => amount = v,
                ),
                FieldInput(
                  spec: const FieldSpec('date', 'Payment date', 0, date: true),
                  value: date.toIso8601String(),
                  onChanged: (v) => setState(() => date = DateTime.parse(v)),
                ),
                TextField(
                  controller: note,
                  maxLength: 2000,
                  decoration: InputDecoration(labelText: c.tr('Notes')),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(c),
              child: Text(c.tr('Cancel')),
            ),
            FilledButton(
              onPressed: saving
                  ? null
                  : () async {
                      setState(() => saving = true);
                      try {
                        await ref
                            .read(databaseProvider)
                            .addPayment(
                              loan,
                              LedgerPayment(
                                newId(),
                                loan.id,
                                amount,
                                date,
                                note.text,
                              ),
                            );
                        ref.invalidate(paymentsProvider(id));
                        await syncReminders(ref);
                        if (c.mounted) Navigator.pop(c);
                      } catch (_) {
                        if (c.mounted) {
                          toast(c, 'Check the entered values');
                          setState(() => saving = false);
                        }
                      }
                    },
              child: Text(c.tr('Save payment')),
            ),
          ],
        ),
      ),
    );
    note.dispose();
  }
}
