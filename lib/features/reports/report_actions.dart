import 'package:flutter/material.dart';
import '../../core/localization/strings.dart';
import '../../core/widgets/common.dart';
import '../settings/settings_model.dart';
import 'report_service.dart';

class ReportActions extends StatefulWidget {
  const ReportActions({super.key, required this.data, required this.settings});
  final ReportData data;
  final AppSettings settings;
  @override
  State<ReportActions> createState() => _ReportActionsState();
}

class _ReportActionsState extends State<ReportActions> {
  bool busy = false;
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    runSpacing: 8,
    children: [
      if (busy)
        const SizedBox(
          width: 30,
          height: 30,
          child: CircularProgressIndicator(),
        ),
      for (final e in {
        'save': 'Save PDF',
        'pdf': 'Share PDF',
      }.entries)
        OutlinedButton.icon(
          onPressed: busy
              ? null
              : () async {
                  setState(() => busy = true);
                  await guard(context, () async {
                    await ReportService.action(
                      context,
                      e.key,
                      widget.data,
                      widget.settings,
                    );
                  });
                  if (mounted) setState(() => busy = false);
                },
          icon: Icon(switch (e.key) {
            'save' => Icons.download_outlined,
            _ => Icons.share_outlined,
          }, size: 18),
          label: Text(context.tr(e.value)),
        ),
    ],
  );
}
