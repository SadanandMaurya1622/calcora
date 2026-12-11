import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/calculators.dart';
import '../../core/database/app_database.dart';
import '../../core/localization/strings.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/calculation.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/charts.dart';
import '../history/history_record.dart';
import '../reports/report_actions.dart';
import '../reports/report_service.dart';
import '../settings/settings_model.dart';
import 'schedule_table.dart';

class CalculatorScreen extends ConsumerStatefulWidget {
  const CalculatorScreen({
    super.key,
    required this.id,
    this.initial,
    this.currency,
  });
  final String id;
  final Map<String, dynamic>? initial;
  final String? currency;
  @override
  ConsumerState<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends ConsumerState<CalculatorScreen> {
  late CalculatorSpec spec;
  late Map<String, dynamic> input;
  late AppDatabase db;
  final sessionId = newId();
  Timer? timer;
  Calculation? result;
  String? error;
  bool favorite = false;
  @override
  void initState() {
    super.initState();
    spec = calculatorById(widget.id);
    db = ref.read(databaseProvider);
    input = {...spec.defaults(), ...?widget.initial};
    if (widget.initial == null && widget.id == 'traditional') {
      input['frequency'] = ref.read(settingsProvider).frequency.toDouble();
    }
    _calculate();
  }

  void _calculate() {
    timer?.cancel();
    try {
      result = CalculationEngine.run(widget.id, input);
      error = null;
      timer = Timer(const Duration(milliseconds: 650), _save);
    } catch (_) {
      result = null;
      error = 'Check the entered values';
    }
  }

  HistoryRecord get record => HistoryRecord(
    id: sessionId,
    type: widget.id,
    input: Map.of(input),
    created: DateTime.now(),
    favorite: favorite,
    currency: widget.currency ?? ref.read(settingsProvider).currency,
  );
  Future<void> _save() async {
    if (result == null) return;
    try {
      await db.saveHistory(record);
      if (mounted) ref.invalidate(historyProvider);
    } catch (_) {
      if (mounted) toast(context, 'Something went wrong. Please try again.');
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(settingsProvider);
    final settings = widget.currency == null
        ? current
        : AppSettings.fromJson({
            ...current.toJson(),
            'currency': widget.currency,
          });
    final form = Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(spec.icon, color: Theme.of(context).colorScheme.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  context.tr(spec.description),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          for (final field in spec.fields)
            if (_visible(field))
              FieldInput(
                spec: field,
                value: input[field.key],
                onChanged: (value) {
                  setState(() {
                    input[field.key] = value;
                    _calculate();
                  });
                },
              ),
          if (error != null)
            Text(
              context.tr(error!),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
      ),
    );
    return PopScope(
      onPopInvokedWithResult: (didPop, r) {
        if (didPop && result != null) {
          timer?.cancel();
          final saved = record;
          unawaited(
            db.saveHistory(saved).catchError((Object error) {
              /* A failed write never changes the calculated result. */
            }),
          );
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.tr(spec.title)),
          actions: [
            IconButton(
              tooltip: context.tr('Favorite'),
              icon: Icon(
                favorite ? Icons.star_rounded : Icons.star_outline_rounded,
              ),
              onPressed: result == null
                  ? null
                  : () async {
                      await _save();
                      await db.favorite(sessionId, !favorite);
                      setState(() => favorite = !favorite);
                      ref.invalidate(historyProvider);
                    },
            ),
          ],
        ),
        body: PageBody(
          children: [
            LayoutBuilder(
              builder: (c, constraints) {
                final output = result == null
                    ? const SizedBox.shrink()
                    : _results(context, result!, settings);
                return constraints.maxWidth > 760
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: form),
                          const SizedBox(width: 24),
                          Expanded(child: output),
                        ],
                      )
                    : Column(
                        children: [form, const SizedBox(height: 20), output],
                      );
              },
            ),
            if (result != null) ...[
              if (result!.schedule.isNotEmpty) ...[
                const SizedBox(height: 20),
                YearlyChart(rows: result!.schedule),
                const SizedBox(height: 20),
                GrowthChart(
                  values: [
                    result!.principal,
                    ...result!.schedule.map((r) => r.balance),
                  ],
                  title: 'Outstanding balance',
                ),
                const SectionTitle('Repayment schedule'),
                ScheduleTable(rows: result!.schedule, settings: settings),
              ],
              if (result!.growth.isNotEmpty) ...[
                const SizedBox(height: 20),
                GrowthChart(values: result!.growth, title: 'Growth over time'),
              ],
              const SectionTitle('Assumptions'),
              for (final note in result!.notes)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(context.tr(note)),
                ),
              const SizedBox(height: 16),
              ReportActions(
                data: ReportData.calculation(spec, input, result!, settings),
                settings: settings,
              ),
            ],
            const SizedBox(height: 24),
            Text(
              context.tr(disclaimer),
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  bool _visible(FieldSpec f) {
    if (widget.id != 'traditional') return true;
    if (['start', 'end', 'basis'].contains(f.key)) return input['dated'] == 1;
    if (f.key == 'duration') return input['dated'] == 0;
    return true;
  }

  Widget _results(
    BuildContext context,
    Calculation data,
    AppSettings settings,
  ) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF065F46), emerald],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr(data.metrics.first.label),
              style: const TextStyle(color: Color(0xFFD4F4E4), fontSize: 14),
            ),
            const SizedBox(height: 12),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                _formatted(data.metrics.first, settings),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(
                  Icons.check_circle_outline_rounded,
                  color: Color(0xFFA7E4C7),
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  context.tr('Your estimate'),
                  style: const TextStyle(
                    color: Color(0xFFD4F4E4),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      Surface(
        child: Column(
          children: [
            for (final metric in data.metrics.skip(1))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: Text(context.tr(metric.label))),
                    const SizedBox(width: 14),
                    Flexible(
                      child: Text(
                        _formatted(metric, settings),
                        textAlign: TextAlign.right,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            if (data.schedule.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Row(
                  children: [
                    Expanded(child: Text(context.tr('Loan completion'))),
                    Text(
                      DateFormat.yMMMd(
                        settings.language,
                      ).format(data.schedule.last.date),
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      if (data.principal + data.gain > 0 && data.gain >= 0) ...[
        const SizedBox(height: 16),
        BreakdownChart(
          principal: data.principal,
          interest: data.gain,
          settings: settings,
        ),
      ],
    ],
  );
  String _formatted(Metric m, AppSettings s) => m.unit == 'money'
      ? s.format(m.value)
      : '${m.value.toStringAsFixed(m.unit == 'count' ? 0 : 2)}${m.unit == 'count' ? '' : ' ${m.unit}'}';
}
