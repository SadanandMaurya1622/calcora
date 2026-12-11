import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import '../constants/calculators.dart';
import '../localization/strings.dart';
import '../theme/app_theme.dart';

class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.children, this.padding = 20});
  final List<Widget> children;
  final double padding;
  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: EdgeInsets.all(padding),
    child: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1120),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: children,
        ),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 14),
    child: Row(
      children: [
        Expanded(
          child: Text(
            context.tr(title),
            style: Theme.of(context).textTheme.titleLarge,
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class Surface extends StatelessWidget {
  const Surface({super.key, required this.child, this.padding = 20});
  final Widget child;
  final double padding;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(padding: EdgeInsets.all(padding), child: child),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState(
    this.title,
    this.subtitle, {
    super.key,
    this.icon = Icons.calculate_outlined,
  });
  final String title, subtitle;
  final IconData icon;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 36),
    child: Center(
      child: Column(
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 16),
          Text(
            context.tr(title),
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(context.tr(subtitle), textAlign: TextAlign.center),
        ],
      ),
    ),
  );
}

class FieldInput extends StatelessWidget {
  const FieldInput({
    super.key,
    required this.spec,
    required this.value,
    required this.onChanged,
    this.sliders = true,
  });
  final FieldSpec spec;
  final dynamic value;
  final ValueChanged<dynamic> onChanged;
  final bool sliders;
  @override
  Widget build(BuildContext context) {
    if (spec.date) {
      final d = DateTime.parse(value);
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          tileColor: Theme.of(context).colorScheme.surfaceContainerLow,
          leading: const Icon(Icons.calendar_today_outlined),
          title: Text(context.tr(spec.label)),
          subtitle: Text(
            DateFormat.yMMMd(
              Localizations.localeOf(context).languageCode,
            ).format(d),
          ),
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: d,
              firstDate: DateTime(1900),
              lastDate: DateTime(2200),
            );
            if (picked != null) onChanged(picked.toIso8601String());
          },
        ),
      );
    }
    if (spec.options != null) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 18),
        child: DropdownButtonFormField<int>(
          key: ValueKey('${spec.key}-$value'),
          initialValue: (value as num).toInt(),
          isExpanded: true,
          decoration: InputDecoration(labelText: context.tr(spec.label)),
          items: spec.options!.entries
              .map(
                (e) => DropdownMenuItem(
                  value: e.key,
                  child: Text(context.tr(e.value)),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(v.toDouble());
          },
        ),
      );
    }
    return NumberInput(
      spec: spec,
      value: (value as num).toDouble(),
      onChanged: onChanged,
      sliders: sliders,
    );
  }
}

class NumberInput extends StatefulWidget {
  const NumberInput({
    super.key,
    required this.spec,
    required this.value,
    required this.onChanged,
    this.sliders = true,
  });
  final FieldSpec spec;
  final double value;
  final ValueChanged<double> onChanged;
  final bool sliders;
  @override
  State<NumberInput> createState() => _NumberInputState();
}

class _NumberInputState extends State<NumberInput> {
  late final TextEditingController controller;
  String label(double v) => v.isFinite
      ? (v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2))
      : '';
  @override
  void initState() {
    super.initState();
    controller = TextEditingController(text: label(widget.value));
  }

  @override
  void didUpdateWidget(NumberInput old) {
    super.didUpdateWidget(old);
    if (double.tryParse(controller.text) != widget.value &&
        widget.value.isFinite) {
      controller.text = label(widget.value);
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.spec;
    final valid =
        widget.value.isFinite && widget.value >= s.min && widget.value <= s.max;
    final max = math.min(
      s.max,
      math.max(s.sliderMax, valid ? widget.value : s.min + 1),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            key: ValueKey('input-${s.key}'),
            controller: controller,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
            ],
            decoration: InputDecoration(
              labelText: context.tr(s.label),
              suffixText: s.unit,
              errorText: valid
                  ? null
                  : context.tr('Please enter a valid value'),
            ),
            onChanged: (v) =>
                widget.onChanged(double.tryParse(v) ?? double.nan),
          ),
          if (widget.sliders && max > s.min)
            SizedBox(
              height: 34,
              child: Slider(
                min: s.min,
                max: max,
                value: valid ? widget.value.clamp(s.min, max) : s.min,
                semanticFormatterCallback: (v) => label(v),
                onChanged: (v) => widget.onChanged(
                  s.unit == '%' ? (v * 10).round() / 10 : v.roundToDouble(),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.text, {super.key, this.color = emerald});
  final String text;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(30),
    ),
    child: Text(
      context.tr(text),
      style: TextStyle(
        color: Theme.of(context).brightness == Brightness.dark
            ? Color.lerp(color, Colors.white, 0.5)
            : color,
        fontSize: 12,
        fontWeight: FontWeight.w700,
      ),
    ),
  );
}

void toast(BuildContext context, String text) {
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.tr(text))));
  }
}

Future<void> guard(BuildContext context, Future<void> Function() action) async {
  try {
    await action();
  } catch (_) {
    if (context.mounted) {
      toast(context, 'Something went wrong. Please try again.');
    }
  }
}

Future<bool> confirm(BuildContext context, String title) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(c.tr(title)),
        content: Text(c.tr('This cannot be undone.')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(c.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(c.tr('Confirm')),
          ),
        ],
      ),
    ) ??
    false;
