import 'dart:io';
import 'package:image/image.dart' as img;

/// Locate the bright selected tab between two teal neighbours on an
/// Android screenshot. Return the next target, including the status inset.
void main(List<String> args) {
  const order = ['calendar', 'annual', 'daily'];
  final screen = img.decodePng(File(args.first).readAsBytesSync())!;
  int w = screen.width, h = screen.height;
  final selected = order.indexOf(args[1]);
  final next = order.indexOf(args[2]);
  bool bright(img.Pixel p) => p.r > 220 && p.g > 227 && p.b > 229;
  bool teal(img.Pixel p) => p.r < 48 && p.g > 40 && p.g < 160 && p.b > 45;
  int band = 0;
  for (int y = 0; y < h * .30; y += 2) {
    bool found = true;
    for (int i = 0; i < 3; i++) {
      int n = 0;
      for (int j = 0; j < 20; j++) {
        final pixel = screen.getPixel(((i + .18 + j * .032) * w / 3).round(), y);
        if (i == selected ? bright(pixel) : teal(pixel)) n++;
      }
      if (n < 9) found = false;
    }
    if (found) {
      band += 2;
    } else {
      band = 0;
    }
    if (band > w * .026) {
      final center = y + (w * .048).round();
      final target = next < 0 ? w * 3 ~/ 4 : ((next + .5) * w / 3).round();
      stdout.writeln('$target ${next < 0 ? center + w * 17 ~/ 100 : center}');
      return;
    }
  }
  exit(1);
}
