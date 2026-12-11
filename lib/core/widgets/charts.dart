import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../localization/strings.dart';
import '../theme/app_theme.dart';
import '../utils/finance.dart';
import '../../features/settings/settings_model.dart';
import 'common.dart';

class BreakdownChart extends StatefulWidget {
  const BreakdownChart({
    super.key,
    required this.principal,
    required this.interest,
    required this.settings,
  });
  final double principal, interest;
  final AppSettings settings;
  @override
  State<BreakdownChart> createState() => _BreakdownChartState();
}

class _BreakdownChartState extends State<BreakdownChart> {
  int touched = -1;
  @override
  Widget build(BuildContext context) {
    final total = widget.principal + widget.interest;
    if (total <= 0) return const SizedBox.shrink();
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('Breakdown'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          SizedBox(
            height: 210,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    centerSpaceRadius: 64,
                    sectionsSpace: 4,
                    pieTouchData: PieTouchData(
                      touchCallback: (e, r) {
                        setState(
                          () => touched = e.isInterestedForInteractions
                              ? r?.touchedSection?.touchedSectionIndex ?? -1
                              : -1,
                        );
                      },
                    ),
                    sections: [
                      for (var i = 0; i < 2; i++)
                        PieChartSectionData(
                          value: i == 0 ? widget.principal : widget.interest,
                          color: i == 0 ? emerald : amber,
                          radius: touched == i ? 28 : 22,
                          showTitle: false,
                        ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${((touched == 1 ? widget.interest : widget.principal) / total * 100).toStringAsFixed(1)}%',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(context.tr(touched == 1 ? 'Interest' : 'Principal')),
                  ],
                ),
              ],
            ),
          ),
          for (final item in [
            (label: 'Principal', value: widget.principal, color: emerald),
            (label: 'Interest', value: widget.interest, color: amber),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                      color: item.color,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(context.tr(item.label))),
                  Text(
                    widget.settings.format(item.value),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class GrowthChart extends StatelessWidget {
  const GrowthChart({super.key, required this.values, required this.title});
  final List<double> values;
  final String title;
  @override
  Widget build(BuildContext context) {
    if (values.length < 2) return const SizedBox.shrink();
    final max = values.reduce(math.max);
    final stride = math.max(1, (values.length / 120).ceil());
    final points = [
      for (var i = 0; i < values.length; i += stride)
        FlSpot(i.toDouble(), values[i]),
      if ((values.length - 1) % stride != 0)
        FlSpot((values.length - 1).toDouble(), values.last),
    ];
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr(title),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 190,
            child: LineChart(
              LineChartData(
                minY: 0,
                maxY: max == 0 ? 1 : max * 1.1,
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: const FlTitlesData(show: false),
                lineBarsData: [
                  LineChartBarData(
                    spots: points,
                    color: emerald,
                    barWidth: 3,
                    isCurved: false,
                    dotData: const FlDotData(show: false),
                    belowBarData: BarAreaData(
                      show: true,
                      color: emerald.withValues(alpha: 0.12),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [const Text('0'), Text('${values.length - 1}')],
          ),
        ],
      ),
    );
  }
}

class YearlyChart extends StatelessWidget {
  const YearlyChart({super.key, required this.rows});
  final List<PaymentRow> rows;
  @override
  Widget build(BuildContext context) {
    final groups = <int, (double, double)>{};
    for (final r in rows) {
      final y = (r.number - 1) ~/ 12;
      final old = groups[y] ?? (0.0, 0.0);
      groups[y] = (old.$1 + r.principal, old.$2 + r.interest);
    }
    return Surface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.tr('Yearly repayment'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 180,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                gridData: const FlGridData(drawVerticalLine: false),
                borderData: FlBorderData(show: false),
                titlesData: const FlTitlesData(show: false),
                barGroups: groups.entries
                    .map(
                      (e) => BarChartGroupData(
                        x: e.key + 1,
                        barRods: [
                          BarChartRodData(
                            toY: e.value.$1 + e.value.$2,
                            width: math.min(16, 200 / groups.length),
                            borderRadius: BorderRadius.circular(3),
                            rodStackItems: [
                              BarChartRodStackItem(0, e.value.$1, emerald),
                              BarChartRodStackItem(
                                e.value.$1,
                                e.value.$1 + e.value.$2,
                                amber,
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${context.tr('Principal')} / ${context.tr('Interest')}  •  ${context.tr('Years')}: 1–${groups.length}',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}
