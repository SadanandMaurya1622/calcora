import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/calculators.dart';
import '../../core/database/app_database.dart';
import '../../core/localization/strings.dart';
import '../../core/utils/calculation.dart';
import '../../core/widgets/common.dart';
import '../history/history_record.dart';
import '../reports/report_actions.dart';
import '../reports/report_service.dart';
import '../settings/settings_model.dart';

class ComparisonScreen extends ConsumerStatefulWidget {
  const ComparisonScreen({super.key, this.initial, this.currency});
  final Map<String, dynamic>? initial;
  final String? currency;
  @override
  ConsumerState<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends ConsumerState<ComparisonScreen> {
  late List<Map<String, dynamic>> offers;
  final id = newId();
  Timer? timer;
  int selected = 0;
  @override
  void initState() {
    super.initState();
    offers = widget.initial == null
        ? [
            calculatorById('emi').defaults(),
            {...calculatorById('emi').defaults(), 'rate': 9.0},
          ]
        : (widget.initial!['offers'] as List)
              .map((x) => Map<String, dynamic>.from(x))
              .toList();
    _saveLater();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void _saveLater() {
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 650), () async {
      try {
        for (final o in offers) {
          CalculationEngine.run('emi', o);
        }
        await ref
            .read(databaseProvider)
            .saveHistory(
              HistoryRecord(
                id: id,
                type: 'comparison',
                input: {'offers': offers},
                created: DateTime.now(),
                currency:
                    widget.currency ?? ref.read(settingsProvider).currency,
              ),
            );
        if (mounted) ref.invalidate(historyProvider);
      } catch (_) {
        /* Invalid input is never saved. */
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = ref.watch(settingsProvider);
    final settings = AppSettings.fromJson({
      ...current.toJson(),
      'currency': widget.currency ?? current.currency,
    });
    List<Calculation>? results;
    try {
      results = offers.map((o) => CalculationEngine.run('emi', o)).toList();
    } catch (_) {
      results = null;
    }
    final bestEmi = results?.map((r) => r.metrics[0].value).reduce(math.min),
        bestCost = results?.map((r) => r.metrics[5].value).reduce(math.min);
    final report = results == null
        ? null
        : ReportData(
            title: context.tr('Loan Comparison'),
            inputs: {
              for (var i = 0; i < offers.length; i++)
                '${context.tr('Offer')} ${i + 1}':
                    '${settings.format(offers[i]['amount'])} • ${offers[i]['rate']}% • ${offers[i]['duration']} ${context.tr(offers[i]['unit'] == 0 ? 'Years' : 'Months')} • ${context.tr('Processing fee')}: ${settings.format(offers[i]['fees'])}',
            },
            results: {
              for (var i = 0; i < results.length; i++)
                for (final m in results[i].metrics)
                  '${context.tr('Offer')} ${i + 1} • ${context.tr(m.label)}':
                      settings.format(m.value),
            },
            notes: [
              context.tr(
                'Compare total cost, fees and duration as well as EMI.',
              ),
            ],
          );
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Loan Comparison'))),
      body: PageBody(
        children: [
          Text(
            context.tr('Compare total cost, fees and duration as well as EMI.'),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (var i = 0; i < offers.length; i++)
                ChoiceChip(
                  label: Text('${context.tr('Offer')} ${i + 1}'),
                  selected: selected == i,
                  onSelected: (_) => setState(() => selected = i),
                ),
              if (offers.length < 3)
                ActionChip(
                  label: Text(context.tr('Add offer')),
                  avatar: const Icon(Icons.add, size: 18),
                  onPressed: () => setState(() {
                    offers.add(calculatorById('emi').defaults());
                    selected = offers.length - 1;
                    _saveLater();
                  }),
                ),
              if (offers.length > 2)
                ActionChip(
                  label: Text(context.tr('Remove offer')),
                  onPressed: () => setState(() {
                    offers.removeAt(selected);
                    selected = 0;
                    _saveLater();
                  }),
                ),
            ],
          ),
          const SizedBox(height: 20),
          Surface(
            child: Column(
              children: [
                for (final f in loanFields)
                  FieldInput(
                    key: ValueKey('$selected-${f.key}'),
                    spec: f,
                    value: offers[selected][f.key],
                    sliders: false,
                    onChanged: (v) => setState(() {
                      offers[selected][f.key] = v;
                      _saveLater();
                    }),
                  ),
              ],
            ),
          ),
          if (results == null)
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(context.tr('Check the entered values')),
            )
          else ...[
            const SectionTitle('Your estimate'),
            for (var i = 0; i < results.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Surface(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${context.tr('Offer')} ${i + 1}',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (results[i].metrics[0].value == bestEmi)
                            const StatusBadge('Lowest EMI'),
                          if (results[i].metrics[5].value == bestCost)
                            const StatusBadge('Lowest total cost'),
                        ],
                      ),
                      const SizedBox(height: 12),
                      for (final m in results[i].metrics)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              Expanded(child: Text(context.tr(m.label))),
                              Text(
                                settings.format(m.value),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ReportActions(data: report!, settings: settings),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
