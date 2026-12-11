import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import '../../core/constants/app_constants.dart';
import '../../core/constants/calculators.dart';
import '../../core/localization/strings.dart';
import '../../core/utils/calculation.dart';
import '../settings/settings_model.dart';

class ReportData {
  const ReportData({
    required this.title,
    required this.inputs,
    required this.results,
    this.headers = const [],
    this.rows = const [],
    this.notes = const [],
  });
  final String title;
  final Map<String, String> inputs, results;
  final List<String> headers, notes;
  final List<List<String>> rows;
  String text(String language) => [
    'EMI Mitra - $title',
    DateFormat.yMMMd().format(DateTime.now()),
    ...inputs.entries.map((e) => '${e.key}: ${e.value}'),
    '',
    ...results.entries.map((e) => '${e.key}: ${e.value}'),
    '',
    ...notes,
    translate(disclaimer, language),
  ].join('\n');
  factory ReportData.calculation(
    CalculatorSpec spec,
    Map<String, dynamic> input,
    Calculation result,
    AppSettings settings,
  ) {
    String t(String v) => translate(v, settings.language);
    return ReportData(
      title: t(spec.title),
      inputs: {
        for (final f in spec.fields)
          t(f.label): f.date
              ? DateFormat.yMMMd(
                  settings.language,
                ).format(DateTime.parse(input[f.key]))
              : f.options != null
              ? t(f.options![(input[f.key] as num).toInt()]!)
              : '${input[f.key]} ${f.unit}',
      },
      results: {
        for (final m in result.metrics)
          t(m.label): m.unit == 'money'
              ? settings.format(m.value)
              : '${m.value.toStringAsFixed(2)} ${m.unit == 'count' ? '' : m.unit}',
        if (result.schedule.isNotEmpty)
          t('Loan completion'): DateFormat.yMMMd(
            settings.language,
          ).format(result.schedule.last.date),
      },
      headers: [
        'Installment',
        'Payment date',
        'Payment',
        'Principal',
        'Interest',
        'Balance',
        'Extra payment',
        'Charges',
      ].map(t).toList(),
      rows: result.schedule
          .map(
            (r) => [
              r.number.toString(),
              DateFormat('yyyy-MM-dd').format(r.date),
              ...[
                r.payment,
                r.principal,
                r.interest,
                r.balance,
                r.extra,
                r.charge,
              ].map((v) => v.toStringAsFixed(2)),
            ],
          )
          .toList(),
      notes: result.notes.map(t).toList(),
    );
  }
}

class ReportService {
  static Future<Uint8List> build(ReportData data, AppSettings settings) async {
    final logo = pw.MemoryImage(
      (await rootBundle.load(appLogoAsset)).buffer.asUint8List(),
    );
    final font = pw.Font.ttf(
      await rootBundle.load('assets/fonts/NotoSans-Regular.ttf'),
    );
    final all = <String>{
      data.title,
      translate(tagline, settings.language),
      translate(disclaimer, settings.language),
      ...data.inputs.keys,
      ...data.inputs.values,
      ...data.results.keys,
      ...data.results.values,
      ...data.headers,
      ...data.notes,
      ...data.rows.expand((r) => r),
    };
    // Flutter's text shaper correctly joins Indic glyphs. Embed these labels as
    // crisp 3x images because the PDF library does not shape Devanagari text.
    final shaped = <String, ({Uint8List bytes, double width, double height})>{};
    for (final text in all.where(
      (s) => RegExp(r'[\u0900-\u097f]').hasMatch(s),
    )) {
      final painter =
          TextPainter(
            text: TextSpan(
              text: text,
              style: const TextStyle(
                fontFamily: 'NotoSansDevanagari',
                fontFamilyFallback: ['NotoSans'],
                fontSize: 10,
                color: Colors.black,
              ),
            ),
            textDirection: ui.TextDirection.ltr,
          )..layout(
            maxWidth:
                data.notes.contains(text) ||
                    text == translate(disclaimer, settings.language)
                ? 500
                : 230,
          );
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder)..scale(3);
      painter.paint(canvas, Offset.zero);
      final picture = recorder.endRecording();
      final image = await picture.toImage(
        (painter.width * 3).ceil().clamp(1, 2000),
        (painter.height * 3).ceil().clamp(1, 10000),
      );
      final bytes = (await image.toByteData(
        format: ui.ImageByteFormat.png,
      ))!.buffer.asUint8List();
      shaped[text] = (
        bytes: bytes,
        width: painter.width,
        height: painter.height,
      );
      image.dispose();
      picture.dispose();
      painter.dispose();
    }
    pw.Widget text(String s, {double size = 10, PdfColor? color}) {
      final raster = shaped[s];
      if (raster != null) {
        return pw.Image(
          pw.MemoryImage(raster.bytes),
          width: raster.width * size / 10,
          height: raster.height * size / 10,
          fit: pw.BoxFit.contain,
          alignment: pw.Alignment.centerLeft,
        );
      }
      return pw.Text(
        s,
        style: pw.TextStyle(font: font, fontSize: size, color: color),
      );
    }

    final green = PdfColor.fromHex('#087F5B');
    pw.Widget pairs(Map<String, String> values) => pw.Table(
      columnWidths: {
        0: const pw.FlexColumnWidth(),
        1: const pw.FlexColumnWidth(),
      },
      children: values.entries
          .map(
            (e) => pw.TableRow(
              children: [
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 8,
                  ),
                  child: text(e.key),
                ),
                pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 8,
                  ),
                  child: text(e.value),
                ),
              ],
            ),
          )
          .toList(),
      border: pw.TableBorder(
        horizontalInside: pw.BorderSide(color: PdfColors.grey200),
      ),
    );
    final doc = pw.Document(
      title: 'EMI Mitra - ${data.title}',
      author: 'EMI Mitra',
    );
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(36),
        maxPages: 100,
        theme: pw.ThemeData.withFont(base: font, bold: font),
        header: (c) => pw.Container(
          padding: const pw.EdgeInsets.only(bottom: 12),
          decoration: pw.BoxDecoration(
            border: pw.Border(bottom: pw.BorderSide(color: green, width: 2)),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Row(
                children: [
                  pw.Image(logo, width: 44, height: 44),
                  pw.SizedBox(width: 12),
                  text('EMI MITRA', size: 20, color: green),
                ],
              ),
              text(DateFormat('dd MMM yyyy').format(DateTime.now()), size: 9),
            ],
          ),
        ),
        footer: (c) => pw.Padding(
          padding: const pw.EdgeInsets.only(top: 12),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              text(
                'EMI Mitra | ${settings.currency} | Offline calculation',
                size: 8,
                color: PdfColors.grey600,
              ),
              text('${c.pageNumber} / ${c.pagesCount}', size: 8),
            ],
          ),
        ),
        build: (c) => [
          pw.SizedBox(height: 18),
          text(data.title, size: 22),
          pw.SizedBox(height: 5),
          text(translate(tagline, settings.language), color: green),
          pw.SizedBox(height: 18),
          pairs(data.inputs),
          pw.SizedBox(height: 18),
          pw.Container(
            color: PdfColor.fromHex('#EAF7F0'),
            padding: const pw.EdgeInsets.all(8),
            child: pairs(data.results),
          ),
          pw.SizedBox(height: 14),
          ...data.notes.map(
            (s) => pw.Padding(
              padding: const pw.EdgeInsets.only(bottom: 6),
              child: text(s, size: 9),
            ),
          ),
          pw.SizedBox(height: 12),
          text(
            translate(disclaimer, settings.language),
            size: 9,
            color: PdfColors.grey700,
          ),
          if (data.rows.isNotEmpty) ...[
            pw.SizedBox(height: 22),
            pw.Table(
              columnWidths: {
                for (var i = 0; i < data.headers.length; i++)
                  i: const pw.FlexColumnWidth(),
              },
              border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.4),
              children: [
                pw.TableRow(
                  repeat: true,
                  decoration: pw.BoxDecoration(
                    color: PdfColor.fromHex('#EAF7F0'),
                  ),
                  children: data.headers
                      .map(
                        (s) => pw.Padding(
                          padding: const pw.EdgeInsets.all(4),
                          child: text(s, size: 7),
                        ),
                      )
                      .toList(),
                ),
                ...data.rows.map(
                  (r) => pw.TableRow(
                    children: r
                        .map(
                          (s) => pw.Padding(
                            padding: const pw.EdgeInsets.all(4),
                            child: text(s, size: 7),
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
    return doc.save();
  }

  static Rect origin(BuildContext context) {
    final box = context.findRenderObject() as RenderBox?;
    return box == null
        ? const Rect.fromLTWH(0, 0, 1, 1)
        : box.localToGlobal(Offset.zero) & box.size;
  }

  static Future<void> shareText(BuildContext context, String text) async {
    await SharePlus.instance.share(
      ShareParams(text: text, sharePositionOrigin: origin(context)),
    );
  }

  static Future<void> action(
    BuildContext context,
    String action,
    ReportData data,
    AppSettings settings,
  ) async {
    if (action == 'copy') {
      await Clipboard.setData(
        ClipboardData(text: data.text(settings.language)),
      );
      return;
    }
    if (action == 'text') {
      await shareText(context, data.text(settings.language));
      return;
    }
    final bytes = await build(data, settings);
    if (action == 'save') {
      await FilePicker.saveFile(
        fileName: 'emi-mitra-report.pdf',
        bytes: bytes,
        mimeType: 'application/pdf',
      );
    }
    if (action == 'print') {
      await Printing.layoutPdf(name: 'EMI Mitra', onLayout: (_) => bytes);
    }
    if (action == 'pdf' && context.mounted) {
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              bytes,
              mimeType: 'application/pdf',
              name: 'emi-mitra-report.pdf',
            ),
          ],
          fileNameOverrides: ['emi-mitra-report.pdf'],
          sharePositionOrigin: origin(context),
        ),
      );
    }
  }
}
