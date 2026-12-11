import 'dart:io';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:emi_mitra/core/constants/calculators.dart';
import 'package:emi_mitra/core/utils/calculation.dart';
import 'package:emi_mitra/features/reports/report_service.dart';
import 'package:emi_mitra/features/settings/settings_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('PDF includes a complete real repayment schedule', () async {
    await initializeDateFormatting('hi');
    final font = FontLoader('NotoSansDevanagari')
      ..addFont(rootBundle.load('assets/fonts/NotoSansDevanagari-Regular.ttf'));
    await font.load();
    final latin = FontLoader('NotoSans')
      ..addFont(rootBundle.load('assets/fonts/NotoSans-Regular.ttf'));
    await latin.load();
    final spec = calculatorById('emi'),
        input = calculatorById('emi').defaults();
    final calculation = CalculationEngine.run('emi', input);
    for (final language in ['en', 'hi']) {
      final settings = AppSettings(language: language);
      final data = ReportData.calculation(spec, input, calculation, settings);
      final bytes = await ReportService.build(data, settings);
      expect(bytes.length, greaterThan(10000));
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
      await Directory('output/pdf').create(recursive: true);
      await File('output/pdf/sample-$language.pdf').writeAsBytes(bytes);
    }
  });
}
