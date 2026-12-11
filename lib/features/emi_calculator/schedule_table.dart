import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../core/localization/strings.dart';
import '../../core/utils/finance.dart';
import '../settings/settings_model.dart';

class ScheduleTable extends StatefulWidget {
  const ScheduleTable({super.key, required this.rows, required this.settings});
  final List<PaymentRow> rows;
  final AppSettings settings;
  @override
  State<ScheduleTable> createState() => _ScheduleTableState();
}

class _ScheduleTableState extends State<ScheduleTable> {
  bool yearly = false;
  @override
  Widget build(BuildContext context) {
    var rows = widget.rows;
    if (yearly) {
      final groups = <int, List<PaymentRow>>{};
      for (final r in rows) {
        (groups[(r.number - 1) ~/ 12] ??= []).add(r);
      }
      rows = groups.entries
          .map(
            (e) => PaymentRow(
              e.key + 1,
              e.value.last.date,
              money(e.value.fold(0.0, (s, r) => s + r.payment)),
              money(e.value.fold(0.0, (s, r) => s + r.principal)),
              money(e.value.fold(0.0, (s, r) => s + r.interest)),
              e.value.last.balance,
              extra: money(e.value.fold(0.0, (s, r) => s + r.extra)),
              charge: money(e.value.fold(0.0, (s, r) => s + r.charge)),
            ),
          )
          .toList();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SegmentedButton<bool>(
          segments: [
            ButtonSegment(value: false, label: Text(context.tr('Monthly'))),
            ButtonSegment(value: true, label: Text(context.tr('Yearly'))),
          ],
          selected: {yearly},
          onSelectionChanged: (s) => setState(() => yearly = s.first),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: PaginatedDataTable(
            key: ValueKey('$yearly-${rows.length}'),
            rowsPerPage: rows.length < 12 ? rows.length : 12,
            showFirstLastButtons: true,
            columnSpacing: 22,
            horizontalMargin: 16,
            columns: [
              'Installment',
              'Payment date',
              'Payment',
              'Principal',
              'Interest',
              'Balance',
              'Extra payment',
              'Charges',
            ].map((t) => DataColumn(label: Text(context.tr(t)))).toList(),
            source: _Rows(rows, widget.settings),
          ),
        ),
      ],
    );
  }
}

class _Rows extends DataTableSource {
  _Rows(this.rows, this.settings);
  final List<PaymentRow> rows;
  final AppSettings settings;
  @override
  DataRow? getRow(int index) {
    if (index >= rows.length) return null;
    final r = rows[index];
    return DataRow.byIndex(
      index: index,
      cells: [
        DataCell(Text('${r.number}')),
        DataCell(Text(DateFormat('dd MMM yyyy').format(r.date))),
        ...[
          r.payment,
          r.principal,
          r.interest,
          r.balance,
          r.extra,
          r.charge,
        ].map((v) => DataCell(Text(settings.format(v)))),
      ],
    );
  }

  @override
  bool get isRowCountApproximate => false;
  @override
  int get rowCount => rows.length;
  @override
  int get selectedRowCount => 0;
}
