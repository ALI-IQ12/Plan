import 'dart:convert';
import 'dart:ffi';
import 'dart:io';
import 'dart:isolate';
import 'package:ffi/ffi.dart';

/// Android always uses the packaged Rust core. Desktop tests can load the
/// same ABI from a local cargo build without installing an Android SDK.
abstract final class NativeEngine {
  static final enabled = Platform.isAndroid || Platform.environment.containsKey('KHATTATI_ENGINE');
  static final _lib = DynamicLibrary.open(
    Platform.isAndroid ? 'libkhattati.so' : Platform.environment['KHATTATI_ENGINE']!,
  );
  static final _schedule = _lib
      .lookupFunction<Pointer<Utf8> Function(Pointer<Utf8>), Pointer<Utf8> Function(Pointer<Utf8>)>(
        'kh_schedule',
      );
  static final _free = _lib.lookupFunction<Void Function(Pointer<Utf8>), void Function(Pointer<Utf8>)>(
    'kh_free',
  );
  static final _pdf = _lib
      .lookupFunction<
        Int32 Function(Pointer<Utf8>, Int32, Int32, Int32),
        int Function(Pointer<Utf8>, int, int, int)
      >('kh_pdf');

  static List<int> distribute(List<String> days, int count) {
    final slots = allocate(days, List.filled(count, ''), List.filled(count, ''));
    if (slots.any((i) => i < 0)) throw const FormatException('عدد أيام الدوام غير كافٍ.');
    return slots;
  }

  static List<int> allocate(
    List<String> days,
    List<String> locked,
    List<String> limits, {
    bool sequential = false,
  }) {
    final count = locked.length;
    if (!enabled) {
      var bound = days.length, cursor = 0;
      final latest = List.filled(count, 0);
      for (var i = count - 1; i >= 0; i--) {
        final pos = days.indexOf(locked[i]);
        bound--;
        if (pos >= 0 && pos < bound) bound = pos;
        latest[i] = bound;
      }
      return List.generate(count, (i) {
        final target = sequential || count <= 1 ? 0 : i * (days.length - 1) ~/ (count - 1);
        final slot = target < latest[i] ? target : latest[i];
        if (cursor < slot) cursor = slot;
        final min = locked[i].isEmpty ? limits[i] : locked[i];
        while (cursor < days.length && days[cursor].compareTo(min) < 0) {
          cursor++;
        }
        return cursor < days.length ? cursor++ : -1;
      });
    }
    final request = jsonEncode({
      'days': days,
      'count': count,
      'locked': locked,
      'limits': limits,
      'sequential': sequential,
    }).toNativeUtf8();
    try {
      final result = _schedule(request);
      if (result == nullptr) throw const FormatException('تعذّر توزيع مواعيد الخطة.');
      try {
        final slots = (jsonDecode(result.toDartString()) as List).cast<int>();
        if (slots.length != count || slots.any((i) => i < -1 || i >= days.length))
          throw const FormatException('عدد أيام الدوام غير كافٍ.');
        return slots;
      } finally {
        _free(result);
      }
    } finally {
      malloc.free(request);
    }
  }

  static Future<void> assemble(String directory, int width, int height, int pages) => Isolate.run(() {
    final path = directory.toNativeUtf8();
    try {
      if (_pdf(path, width, height, pages) != 1)
        throw const FileSystemException('Could not assemble A4 pages');
    } finally {
      malloc.free(path);
    }
  });
}
