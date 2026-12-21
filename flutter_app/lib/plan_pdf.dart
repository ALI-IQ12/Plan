import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'course_writer.dart';
import 'daily_sheet.dart';
import 'native_engine.dart';
import 'paper_layout.dart';
import 'plans.dart';

typedef PaperProgress = void Function(int ready, int total);
typedef CollectionOptions = ({bool print, bool dateFields});

class CourseCancelled implements Exception {
  const CourseCancelled();
}

class PlanPdf {
  static const documents = MethodChannel('iq.school.khattati.plan/documents');
  static final fullA4 = PdfPageFormat(PdfPageFormat.a4.width, PdfPageFormat.a4.height);

  static Future<Uint8List> daily(List<DailySheet> sheets, {PaperMargins? margins}) => _make(
    'الخطة اليومية لمادة الرياضيات',
    [for (final sheet in sheets) ...PaperLayout.daily(sheet, margins: margins)],
  );

  static Future<Uint8List> annual(
    AnnualPlan plan,
    PaperStyle style, {
    PaperMargins margins = noPaperMargins,
  }) => _make('الخطة السنوية لمادة الرياضيات', PaperLayout.annual(plan, style, margins: margins));

  static Future<bool> dailyCollection(
    DailySettings settings,
    Catalog catalog,
    String filename, {
    PaperProgress? onProgress,
    CollectionOptions options = (print: false, dateFields: true),
  }) async {
    final sheets = DailySheet.build(settings, catalog, allTopics: true);
    final pages = [for (final sheet in sheets) ...PaperLayout.daily(sheet, dateFields: options.dateFields)];
    return _document(pages, 2.25, (file) async {
      // Android opens the file directly and replies once the print adapter is done.
      return await documents.invokeMethod<bool>(options.print ? 'printPdf' : 'savePdf', {
            'path': file.path,
            'pages': pages.length,
            'name': filename,
          }) ??
          false;
    }, onProgress: onProgress);
  }

  static Future<bool> choose(String filename) async =>
      await documents.invokeMethod<bool>('choosePdf', filename) ?? false;
  static Future<void> discard() => documents.invokeMethod<void>('discardPdf');
  static Future<bool> output(
    List<PlanPaper> pages,
    String filename, {
    required bool print,
    required bool batch,
    PaperProgress? onProgress,
  }) {
    return _document(
      pages,
      batch ? 2.25 : 3.0,
      (file) async =>
          await documents.invokeMethod<bool>(print ? 'printPdf' : 'writeSelected', {
            'path': file.path,
            'pages': pages.length,
            'name': filename,
          }) ??
          false,
      onProgress: onProgress,
    );
  }

  // Stream encoded sheets to an app-private job directory, then let Rust
  // assemble the PDF off the UI isolate. Never keep all bitmaps in memory.
  static Future<T> _document<T>(
    List<PlanPaper> pages,
    double scale,
    Future<T> Function(File) consume, {
    PaperProgress? onProgress,
  }) async {
    onProgress?.call(0, pages.length);
    final cache = await documents.invokeMethod<String>('cacheDir');
    if (cache == null) throw const FileSystemException('Missing cache');
    final dir = await Directory(cache).createTemp('khattati-');
    final file = File('${dir.path}/course.pdf');
    try {
      final handle = NativeEngine.enabled ? null : await file.open(mode: FileMode.write);
      int width = 0, height = 0;
      try {
        final writer = handle == null ? null : CourseWriter(handle);
        await writer?.start(pages.length);
        for (final (i, page) in pages.indexed) {
          final image = await page.rasterize(scale: scale);
          try {
            final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
            if (data == null) throw StateError('Could not render the paper');
            final rgba = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
            final jpeg = await documents.invokeMethod<Uint8List>('encodePage', {
              'rgba': rgba,
              'width': image.width,
              'height': image.height,
            });
            if (jpeg == null) throw StateError('No encoded artwork');
            width = image.width;
            height = image.height;
            if (writer != null) {
              await writer.page(jpeg, width, height);
            } else {
              await File('${dir.path}/$i.jpg').writeAsBytes(jpeg);
            }
          } finally {
            image.dispose();
          }
          onProgress?.call(i + 1, pages.length);
        }
        if (writer != null) {
          await writer.finish();
        } else {
          await NativeEngine.assemble(dir.path, width, height, pages.length);
        }
      } finally {
        await handle?.close();
      }
      return await consume(file);
    } finally {
      if (await dir.exists()) await dir.delete(recursive: true);
    }
  }

  static Future<bool> saveFile(Uint8List bytes, String name) async =>
      await documents.invokeMethod<bool>('savePdf', {'bytes': bytes, 'name': name}) ?? false;

  static Future<Uint8List> _make(String title, List<PlanPaper> pages) async {
    if (NativeEngine.enabled) {
      return _document(pages, 3.5, (file) => file.readAsBytes());
    }
    final document = pw.Document(title: title);
    for (final paper in pages) {
      final image = await paper.rasterize(scale: 3.5);
      late pw.MemoryImage artwork;
      try {
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        if (data == null) throw StateError('Could not encode the paper artwork');
        artwork = pw.MemoryImage(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
      } finally {
        image.dispose();
      }
      document.addPage(
        pw.Page(
          pageFormat: fullA4,
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Image(artwork, width: fullA4.width, height: fullA4.height, fit: pw.BoxFit.fill),
        ),
      );
    }
    return document.save();
  }
}
