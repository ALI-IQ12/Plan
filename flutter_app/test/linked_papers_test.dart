import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter_test/flutter_test.dart';
import 'package:khattati/illustrations.dart';
import 'package:khattati/paper_art.dart';
import 'package:khattati/paper_layout.dart';
import 'package:khattati/plans.dart';

Future<String> ornament(PaperStyle style, double height, {bool footer = false}) async {
  const scale = 3.0;
  final size = ui.Size(a4.width, height);
  final recorder = ui.PictureRecorder();
  final canvas = ui.Canvas(recorder)..scale(scale);
  if (footer) {
    Illustration(style).footer(canvas, a4.width, height);
  } else {
    PaperArt(style).paint(canvas, size);
  }
  final picture = recorder.endRecording();
  final image = await picture.toImage((size.width * scale).round(), (height * scale).round());
  try {
    final data = (await image.toByteData(format: ui.ImageByteFormat.png))!;
    return 'data:image/png;base64,${base64Encode(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes))}';
  } finally {
    image.dispose();
    picture.dispose();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('linked planner uses the original gallery names, colors and ornaments', () async {
    final out = File('assets/linked/papers.json');
    final refresh = Platform.environment['KHATTATI_REFRESH_LINKED'] == '1';
    final existing = refresh ? [] : jsonDecode(await out.readAsString()) as List;
    final records = <Map<String, dynamic>>[];
    if (!refresh) expect(existing.length, paperStyles.length);
    for (final (i, style) in paperStyles.indexed) {
      final meta = <String, dynamic>{
        'name': style.name,
        'id': style.id,
        'full': style.fullWidth,
        'illustrated': style.motif.illustrated,
        'colors': [for (final c in style.colors) '#${(c & 0xffffff).toRadixString(16).padLeft(6, '0')}'],
      };
      if (refresh) {
        if (!style.fullWidth) {
          meta['top'] = await ornament(style, style.motif.illustrated ? 80 : 18);
          if (style.motif.illustrated) {
            meta['bottom'] = await ornament(style, 21, footer: true);
          } else {
            meta['cover'] = await ornament(style, 39);
          }
        }
        records.add(meta);
      } else {
        final record = readMap(existing[i]);
        for (final k in meta.keys) {
          expect(record[k], meta[k]);
        }
        if (!style.fullWidth) expect(record['top'], startsWith('data:image/png;base64,'));
        expect(await File(style.thumbnail(true)).exists(), isTrue);
        expect(await File(style.thumbnail(false)).exists(), isTrue);
      }
    }
    if (refresh) await out.writeAsString(jsonEncode(records));
  });
}
