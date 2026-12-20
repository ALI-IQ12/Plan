import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:khattati/native_engine.dart';
import 'package:khattati/plans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Rust assigns all six grades, skips review days, and preserves lesson order', () async {
    final catalog = await Catalog.load();
    for (var grade = 1; grade <= 6; ++grade) {
      final plan = AnnualPlan.example(grade, catalog);
      final lessons = plan.months.values.expand((weeks) => weeks).expand((week) => week.items).toList();
      expect(lessons.map((row) => row.lesson.id), catalog.inGrade(grade).map((l) => l.id));
      final dates = lessons.map((row) => dateKey(row.date)).toList();
      expect(dates.first, '2026-10-01');
      expect(dates.toSet().length, lessons.length);
      expect(dates, orderedEquals(dates.toList()..sort()));
      for (final date in dates) {
        expect(date.compareTo('2027-01-17') < 0 || date.compareTo('2027-02-04') > 0, isTrue);
        expect(date.compareTo('2027-04-18'), isNegative);
      }
    }
    expect(() => NativeEngine.distribute(['2027-02-01', '2027-01-01'], 2), throwsFormatException);
  }, skip: !NativeEngine.enabled);

  test('Dart FFI assembles and cleans up an interrupted batch safely', () async {
    final dir = await Directory.systemTemp.createTemp('خطتي-');
    addTearDown(() => dir.delete(recursive: true));
    final page = img.encodeJpg(img.Image(width: 16, height: 24));
    final file = File('${dir.path}/course.pdf');
    await File('${dir.path}/0.jpg').writeAsBytes(page);
    await expectLater(NativeEngine.assemble(dir.path, 16, 24, 2), throwsA(isA<FileSystemException>()));
    expect(file.existsSync(), isFalse);
    expect(File('${dir.path}/course.part').existsSync(), isFalse);
    await File('${dir.path}/1.jpg').writeAsBytes(page);
    await NativeEngine.assemble(dir.path, 16, 24, 2);
    final pdf = latin1.decode(await file.readAsBytes());
    expect(pdf, contains('/Count 2 '));
    expect(pdf, endsWith('%%EOF\n'));
    expect(pdf.indexOf('xref\n'), int.parse(pdf.split('startxref\n').last.split('\n').first));
  }, skip: !NativeEngine.enabled);
}
