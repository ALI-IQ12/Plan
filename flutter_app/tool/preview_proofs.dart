// Optional A4 references drawn by the native renderer from a linked timetable.
import 'dart:io';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:khattati/daily_sheet.dart';
import 'package:khattati/plan_pdf.dart';
import 'package:khattati/plans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('write native PDF proofs for the linked preview', () async {
    final folder = Platform.environment['KHATTATI_LINKED_PROOFS']!;
    final data = jsonDecode(await File('$folder/demo.json').readAsString());
    for (final font in ['Alexandria', 'NotoArabic', 'KhattatiRoboto', 'KhattatiSymbols']) {
      final loader = FontLoader(font);
      for (final file in switch (font) {
        'Alexandria' => ['Alexandria-400', 'Alexandria-700'],
        'NotoArabic' => ['NotoSansArabic-Regular', 'NotoSansArabic-Bold'],
        'KhattatiSymbols' => ['KhattatiSymbols-Regular'],
        _ => ['KhattatiRoboto'],
      }) {
        loader.addFont(rootBundle.load('assets/$file.ttf'));
      }
      await loader.load();
    }
    final catalog = await Catalog.load();
    final rows = (data['rows'] as List).cast<Map<String, dynamic>>();
    final dates = rows.where((r) => r['id'] == '6.1.3').map((r) => r['date']).toList();
    final daily = DailySettings(catalog, {
      'paperStyle': 'jade',
      'id': '6.1.3',
      'date': dates.first,
      'secondDate': dates.last,
    });
    final dailyPdf = await PlanPdf.daily(DailySheet.build(daily, catalog));
    await File('$folder/Khattati-Daily.pdf').writeAsBytes(dailyPdf);
    final c = readMap(data['c']);
    final annual = AnnualPlan.distribute(
      AnnualSettings({...c, 'grade': 6, 'breaks': c['events']}),
      catalog,
      sample: true,
    );
    final weeks = annual.months.values.expand((v) => v).toList();
    for (final w in weeks) {
      w.items.clear();
    }
    for (final r in rows) {
      final date = readDate(r['date'])!;
      final week = weeks.singleWhere((w) => !date.isBefore(w.first) && !date.isAfter(w.last));
      final l = catalog.byId[r['id']]!;
      final session = r['i'] == 1 ? 'الحصة الأولى' : 'الحصة الثانية';
      final item = Lesson({...l.data, 'chapterName': '${l.chapterName}  /  $session'});
      week.items.add((lesson: item, date: date));
    }
    expect(annual.available, data['days']);
    expect(rows.length, annual.count * 2);
    final annualPdf = await PlanPdf.annual(annual, paperStyles.firstWhere((s) => s.id == 'river'));
    await File('$folder/Khattati-Annual.pdf').writeAsBytes(annualPdf);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
