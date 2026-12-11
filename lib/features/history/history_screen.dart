import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/constants/calculators.dart';
import '../../core/database/app_database.dart';
import '../../core/localization/strings.dart';
import '../../core/utils/calculation.dart';
import '../../core/widgets/common.dart';
import '../settings/settings_model.dart';
import 'history_record.dart';

class HistoryScreen extends ConsumerStatefulWidget {
  const HistoryScreen({super.key, this.favorites = false});
  final bool favorites;
  @override
  ConsumerState<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends ConsumerState<HistoryScreen> {
  String search = '', type = 'All';
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(context.tr(widget.favorites ? 'Favorites' : 'History')),
      actions: [
        if (!widget.favorites)
          IconButton(
            tooltip: context.tr('Clear history'),
            icon: const Icon(Icons.delete_sweep_outlined),
            onPressed: () async {
              if (await confirm(context, 'Delete all saved calculations?')) {
                await ref.read(databaseProvider).clearHistory();
                ref.invalidate(historyProvider);
              }
            },
          ),
      ],
    ),
    body: PageBody(
      children: [
        TextField(
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: context.tr('Search history'),
          ),
          onChanged: (v) => setState(() => search = v),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: type,
          isExpanded: true,
          decoration: InputDecoration(labelText: context.tr('Calculators')),
          items: [
            DropdownMenuItem(value: 'All', child: Text(context.tr('All'))),
            ...calculators.map(
              (c) => DropdownMenuItem(
                value: c.id,
                child: Text(context.tr(c.title)),
              ),
            ),
          ],
          onChanged: (v) => setState(() => type = v!),
        ),
        const SizedBox(height: 20),
        ref
            .watch(historyProvider)
            .when(
              data: (all) {
                final items = all
                    .where(
                      (r) =>
                          (!widget.favorites || r.favorite) &&
                          (type == 'All' || r.type == type) &&
                          (context
                                  .tr(calculatorById(r.type).title)
                                  .toLowerCase()
                                  .contains(search.toLowerCase()) ||
                              r.input.values.join(' ').contains(search)),
                    )
                    .toList();
                return items.isEmpty
                    ? const EmptyState(
                        'No calculations yet',
                        'Your calculations will appear here.',
                      )
                    : Column(
                        children: items
                            .map((r) => HistoryTile(record: r))
                            .toList(),
                      );
              },
              loading: () => const LinearProgressIndicator(),
              error: (e, s) =>
                  Text(context.tr('Something went wrong. Please try again.')),
            ),
      ],
    ),
  );
}

class HistoryTile extends ConsumerWidget {
  const HistoryTile({super.key, required this.record});
  final HistoryRecord record;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final spec = calculatorById(record.type);
    final current = ref.watch(settingsProvider);
    final settings = AppSettings.fromJson({
      ...current.toJson(),
      'currency': record.currency,
    });
    String value = '';
    if (record.type != 'comparison') {
      try {
        final m = CalculationEngine.run(
          record.type,
          record.input,
        ).metrics.first;
        value = m.unit == 'money'
            ? settings.format(m.value)
            : '${m.value.toStringAsFixed(2)} ${m.unit}';
      } catch (_) {
        value = context.tr('Check the entered values');
      }
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 8,
          ),
          leading: Icon(
            spec.icon,
            color: Theme.of(context).colorScheme.primary,
          ),
          title: Text(
            context.tr(spec.title),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '$value\n${DateFormat.yMMMd(settings.language).format(record.created)}',
          ),
          isThreeLine: true,
          onTap: () =>
              context.push('/calculator/${record.type}', extra: record),
          trailing: PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'favorite') {
                await ref
                    .read(databaseProvider)
                    .favorite(record.id, !record.favorite);
              } else if (v == 'delete') {
                await ref.read(databaseProvider).deleteHistory(record.id);
              }
              ref.invalidate(historyProvider);
            },
            itemBuilder: (c) => [
              PopupMenuItem(
                value: 'favorite',
                child: Row(
                  children: [
                    Icon(record.favorite ? Icons.star : Icons.star_outline),
                    const SizedBox(width: 8),
                    Text(c.tr('Favorite')),
                  ],
                ),
              ),
              PopupMenuItem(value: 'delete', child: Text(c.tr('Delete'))),
            ],
          ),
        ),
      ),
    );
  }
}
