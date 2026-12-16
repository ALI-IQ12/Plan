import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

/// Writes one full-bleed A4 JPEG at a time. Only offsets and the current
/// page need to stay in memory, even for the longest course.
class CourseWriter {
  CourseWriter(this.output);
  final RandomAccessFile output;
  final List<int> _offsets = [0];
  int _length = 0;
  int _count = 0;

  Future<void> _write(List<int> bytes) async {
    await output.writeFrom(bytes);
    _length += bytes.length;
  }

  Future<void> _text(String value) => _write(ascii.encode(value));

  Future<void> _object(String body, [Uint8List? stream]) async {
    final id = _offsets.length;
    _offsets.add(_length);
    if (stream == null) {
      await _text('$id 0 obj\n<< $body >>\nendobj\n');
    } else {
      await _text('$id 0 obj\n<< $body /Length ${stream.length} >>\nstream\n');
      await _write(stream);
      await _text('\nendstream\nendobj\n');
    }
  }

  Future<void> start(int pages) async {
    if (pages < 1 || _length != 0) throw StateError('Invalid course length');
    _count = pages;
    await _text('%PDF-1.4\n');
    await _write(const [37, 226, 227, 207, 211, 10]);
    await _object('/Type /Catalog /Pages 2 0 R');
    final kids = [for (var i = 0; i < pages; i++) '${3 + 3 * i} 0 R'].join(' ');
    await _object('/Type /Pages /Count $pages /Kids [$kids]');
  }

  Future<void> page(Uint8List jpeg, int width, int height) async {
    if (jpeg.length < 4 ||
        jpeg[0] != 255 ||
        jpeg[1] != 216 ||
        jpeg[jpeg.length - 2] != 255 ||
        jpeg.last != 217 ||
        width <= 0 ||
        height <= 0) {
      throw const FormatException('تعذّر تجهيز صورة الصفحة. لم يتم حفظ الملف.');
    }
    final id = _offsets.length;
    await _object(
      '/Type /Page /Parent 2 0 R /MediaBox [0 0 595.28 841.89] '
      '/Resources << /XObject << /Paper ${id + 1} 0 R >> >> /Contents ${id + 2} 0 R',
    );
    await _object(
      '/Type /XObject /Subtype /Image /Width $width /Height $height '
      '/BitsPerComponent 8 /ColorSpace /DeviceRGB /Filter /DCTDecode',
      jpeg,
    );
    await _object('', ascii.encode('q\n595.28 0 0 841.89 0 0 cm\n/Paper Do\nQ\n'));
  }

  Future<void> finish() async {
    if (_count < 1 || _offsets.length != 3 + 3 * _count) throw StateError('Incomplete PDF');
    final xref = _length;
    final n = _offsets.length;
    final index = StringBuffer('xref\n0 $n\n0000000000 65535 f \n');
    for (final offset in _offsets.skip(1)) {
      index.writeln("${offset.toString().padLeft(10, '0')} 00000 n ");
    }
    index.write('trailer\n<< /Size $n /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n');
    await _text(index.toString());
    await output.flush();
    if (await output.length() != _length) throw const FileSystemException('Incomplete write');
  }
}
