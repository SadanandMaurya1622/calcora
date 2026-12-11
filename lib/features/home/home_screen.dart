import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/calculators.dart';
import '../../core/database/app_database.dart';
import '../../core/localization/strings.dart';
import '../../core/services/ads.dart';
import '../../core/theme/app_theme.dart';
import '../../core/widgets/common.dart';
import '../history/history_screen.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
    appBar: AppBar(
      title: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: emerald,
              borderRadius: BorderRadius.circular(11),
            ),
            child: const Icon(
              Icons.stacked_line_chart_rounded,
              color: Colors.white,
              size: 24,
            ),
          ),
          const SizedBox(width: 10),
          const Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                'EMI Mitra',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
      actions: [
        IconButton(
          tooltip: context.tr('Favorites'),
          onPressed: () => context.push('/favorites'),
          icon: const Icon(Icons.star_outline_rounded),
        ),
        const SizedBox(width: 8),
      ],
    ),
    body: PageBody(
      children: [
        const SizedBox(height: 8),
        Text(
          context.tr('Your money, a little clearer.'),
          style: Theme.of(context).textTheme.headlineLarge,
        ),
        const SizedBox(height: 8),
        Text(
          context.tr('Simple tools for life’s big decisions.'),
          style: TextStyle(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 24),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF064E3B), emerald],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.auto_graph_rounded,
                color: Color(0xFFA7F3D0),
                size: 38,
              ),
              const SizedBox(height: 20),
              Text(
                context.tr(tagline),
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 14,
                runSpacing: 10,
                children: [
                  for (final item in [
                    (Icons.wifi_off_rounded, 'Works offline'),
                    (Icons.lock_outline_rounded, 'No account needed'),
                  ])
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(item.$1, color: const Color(0xFFA7F3D0), size: 15),
                        const SizedBox(width: 6),
                        Text(
                          context.tr(item.$2),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFD1FAE5),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
        SectionTitle(
          'Popular calculators',
          trailing: TextButton(
            onPressed: () => context.go('/calculators'),
            child: Text(context.tr('See all')),
          ),
        ),
        CalculatorGrid(
          items: [
            'emi',
            'sip',
            'traditional',
            'comparison',
            'fd',
            'prepayment',
          ].map(calculatorById).toList(),
        ),
        const SectionTitle('Explore calculators'),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final group in [
              'Loans',
              'Interest',
              'Investments',
              'Everyday',
            ])
              ActionChip(
                label: Text(context.tr(group)),
                avatar: Icon(switch (group) {
                  'Loans' => Icons.account_balance_outlined,
                  'Interest' => Icons.percent,
                  'Investments' => Icons.trending_up,
                  _ => Icons.apps,
                }, size: 18),
                onPressed: () => context.go('/calculators?category=$group'),
              ),
          ],
        ),
        const SectionTitle('Your recent calculations'),
        ref
            .watch(historyProvider)
            .when(
              data: (items) => items.isEmpty
                  ? const EmptyState(
                      'No calculations yet',
                      'Your calculations will appear here.',
                    )
                  : Column(
                      children: items
                          .take(3)
                          .map((r) => HistoryTile(record: r))
                          .toList(),
                    ),
              loading: () => const LinearProgressIndicator(),
              error: (e, s) =>
                  Text(context.tr('Something went wrong. Please try again.')),
            ),
        const AdPlacement(),
        const SizedBox(height: 24),
        Text(
          context.tr(disclaimer),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 12),
      ],
    ),
  );
}

class CalculatorGrid extends StatelessWidget {
  const CalculatorGrid({super.key, required this.items});
  final List<CalculatorSpec> items;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (c, size) {
      final columns = size.maxWidth > 850
          ? 4
          : size.maxWidth > 600
          ? 3
          : 2;
      return Wrap(
        spacing: 12,
        runSpacing: 12,
        children: items
            .map(
              (spec) => SizedBox(
                width: (size.maxWidth - 12 * (columns - 1)) / columns,
                child: Card(
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () async {
                      await context.push('/calculator/${spec.id}');
                      AdService.instance.naturalBreak();
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(17),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .primaryContainer
                                  .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Icon(
                              spec.icon,
                              color: Theme.of(context).colorScheme.primary,
                              size: 25,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            context.tr(spec.title),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            context.tr(spec.description),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 12),
                          Icon(
                            Icons.arrow_forward_rounded,
                            color: Theme.of(context).colorScheme.primary,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      );
    },
  );
}

class CatalogScreen extends StatefulWidget {
  const CatalogScreen({super.key, this.category = 'All'});
  final String category;
  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  late String category;
  String search = '';
  @override
  void initState() {
    super.initState();
    category = widget.category;
  }

  @override
  void didUpdateWidget(CatalogScreen old) {
    super.didUpdateWidget(old);
    if (old.category != widget.category) category = widget.category;
  }

  @override
  Widget build(BuildContext context) {
    final items = calculators
        .where(
          (c) =>
              (category == 'All' || c.category == category) &&
              (context
                      .tr(c.title)
                      .toLowerCase()
                      .contains(search.toLowerCase()) ||
                  c.title.toLowerCase().contains(search.toLowerCase())),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Calculators'))),
      body: PageBody(
        children: [
          TextField(
            decoration: InputDecoration(
              hintText: context.tr('Search calculators'),
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (v) => setState(() => search = v),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: ['All', 'Loans', 'Interest', 'Investments', 'Everyday']
                .map(
                  (g) => ChoiceChip(
                    label: Text(context.tr(g)),
                    selected: category == g,
                    onSelected: (_) => setState(() => category = g),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 22),
          if (items.isEmpty)
            const EmptyState('No matches', 'Try another search.')
          else
            CalculatorGrid(items: items),
          const AdPlacement(native: true),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}
