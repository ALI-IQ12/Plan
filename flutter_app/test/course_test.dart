import 'dart:convert';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:khattati/course_writer.dart';
import 'package:khattati/plan_pdf.dart';
import 'package:khattati/plans.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUp(() async {
    dir = await Directory.systemTemp.createTemp('pdf-test-');
    addTearDown(() => dir.delete(recursive: true));
  });

  test('course PDF uses exact byte offsets, page count and one JPEG per page', () async {
    final file = File('${dir.path}/course.pdf');
    final handle = await file.open(mode: FileMode.write);
    final writer = CourseWriter(handle);
    final jpeg = img.encodeJpg(img.Image(width: 16, height: 24));
    try {
      await writer.start(80);
      await expectLater(writer.page(Uint8List(0), 16, 24), throwsFormatException);
      for (var i = 0; i < 80; i++) {
        await writer.page(jpeg, 16, 24);
      }
      await writer.finish();
    } finally {
      await handle.close();
    }
    final data = latin1.decode(await file.readAsBytes());
    expect(data, startsWith('%PDF-1.4'));
    expect(data, contains('/Count 80 '));
    expect('/Filter /DCTDecode'.allMatches(data).length, 80);
    final offset = int.parse(data.split('startxref\n').last.split('\n').first);
    expect(data.substring(offset), startsWith('xref\n0 243\n'));
    final lines = data.substring(offset).split('\n');
    for (var i = 1; i < 243; i++) {
      final pos = int.parse(lines[i + 2].split(' ').first);
      expect(data.substring(pos, pos + 12), startsWith('$i 0 obj\n'));
    }
    expect(data, endsWith('%%EOF\n'));
  });

  test('cancelling after one course page removes the incomplete PDF and never opens the picker', () async {
    final catalog = await Catalog.load();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(PlanPdf.documents, null));
    messenger.setMockMethodCallHandler(PlanPdf.documents, (call) async {
      if (call.method == 'cacheDir') return dir.path;
      expect(call.method, 'encodePage');
      final w = (call.arguments['width'] as int), h = (call.arguments['height'] as int);
      expect((call.arguments['rgba'] as Uint8List).length, w * h * 4);
      return img.encodeJpg(img.Image(width: 2, height: 2));
    });
    final settings = DailySettings(catalog, {'id': '6.1.3'});
    await expectLater(
      PlanPdf.dailyCollection(
        settings,
        catalog,
        'all.pdf',
        onProgress: (ready, total) {
          expect(total, greaterThanOrEqualTo(catalog.inGrade(6).length));
          if (ready == 1) throw const CourseCancelled();
        },
      ),
      throwsA(isA<CourseCancelled>()),
    );
    expect(await dir.list().isEmpty, isTrue);
  });

  final proof = Platform.environment['KHATTATI_COURSE_PROOF'];
  if (proof == null) return;
  // Optional end-to-end host proof with ImageMagick standing in for Android's JPEG encoder.
  test('generate every page of the grade six course', () async {
    final catalog = await Catalog.load();
    await (FontLoader('Alexandria')
          ..addFont(rootBundle.load('assets/Alexandria-400.ttf'))
          ..addFont(rootBundle.load('assets/Alexandria-700.ttf')))
        .load();
    await (FontLoader('NotoArabic')..addFont(rootBundle.load('assets/NotoSansArabic-Regular.ttf'))).load();
    await (FontLoader(
      'KhattatiSymbols',
    )..addFont(rootBundle.load('assets/KhattatiSymbols-Regular.ttf'))).load();
    await (FontLoader('KhattatiRoboto')..addFont(rootBundle.load('assets/KhattatiRoboto.ttf'))).load();
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    addTearDown(() => messenger.setMockMethodCallHandler(PlanPdf.documents, null));
    final raw = File('${dir.path}/page.rgba');
    final jpeg = File('${dir.path}/page.jpg');
    int finished = 0;
    messenger.setMockMethodCallHandler(PlanPdf.documents, (call) async {
      if (call.method == 'cacheDir') return dir.path;
      if (call.method == 'savePdf') {
        expect((call.arguments['pages'] as int), finished);
        await File((call.arguments['path'] as String)).copy(proof);
        return true;
      }
      expect(call.method, 'encodePage');
      final w = (call.arguments['width'] as int), h = (call.arguments['height'] as int);
      await raw.writeAsBytes((call.arguments['rgba'] as Uint8List));
      final result = await Process.run('magick', [
        '-size',
        '${w}x$h',
        '-depth',
        '8',
        'rgba:${raw.path}',
        '-quality',
        '90',
        jpeg.path,
      ]);
      expect(result.exitCode, 0, reason: result.stderr.toString());
      return jpeg.readAsBytes();
    });
    final settings = DailySettings(catalog, {'id': '6.1.3', 'date': '2026-12-10'});
    expect(
      await PlanPdf.dailyCollection(
        settings,
        catalog,
        'all.pdf',
        options: (print: false, dateFields: false),
        onProgress: (ready, total) {
          finished = ready;
          if (ready % 10 == 0) print('$ready/$total');
        },
      ),
      isTrue,
    );
    expect(finished, greaterThanOrEqualTo(catalog.inGrade(6).length));
  }, timeout: const Timeout(Duration(minutes: 6)));
}
