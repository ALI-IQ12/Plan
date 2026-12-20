import 'dart:io';

import 'package:image/image.dart' as img;

// The Pixel 6 emulator can return an empty Flutter accessibility tree during
// cold start. In that case, verify the actual two screens via the RTL tab bar.
// Return the other tab's tap position only for the expected selection.
void main(List<String> args) {
  if (args.length != 2 || !{'daily', 'annual'}.contains(args.last)) {
    throw ArgumentError('Expected a screenshot path and daily or annual');
  }
  final screen = img.decodePng(File(args.first).readAsBytesSync());
  if (screen == null || screen.width >= screen.height) exit(1);
  final w = screen.width, h = screen.height;
  final daily = args.last == 'daily';
  final left = daily ? w ~/ 2 : 0;
  final right = daily ? 0 : w ~/ 2;

  // Match the active gradient, white label and gold marker on the selected side.
  bool background(img.Pixel p) => daily
      ? p.r < 25 && p.g >= 96 && p.g <= 136 && p.b >= 88 && p.b <= 124
      : p.r >= 14 && p.r <= 42 && p.g >= 72 && p.g < 120 && p.b >= 115 && p.b < 174;
  bool foreground(img.Pixel p) => p.r > 225 && p.g > 225 && p.b > 225;
  bool marker(img.Pixel p) => p.r > 240 && p.g >= 195 && p.g <= 220 && p.b > 100 && p.b < 140;
  int rows = 0, white = 0, gold = 0;
  for (int y = (h * .23).floor(); y > h * .05; y--) {
    int selected = 0, opposite = 0, ink = 0, accent = 0;
    for (int x = w ~/ 16; x < w * 7 ~/ 16; x += 2) {
      final pixel = screen.getPixel(left + x, y);
      if (background(pixel)) selected++;
      if (foreground(pixel)) ink++;
      if (marker(pixel)) accent++;
      if (background(screen.getPixel(right + x, y))) opposite++;
    }
    if (selected > w * .016 && selected + ink > w * .075 && opposite < w * .025) {
      rows++;
      white += ink;
      gold += accent;
      if (rows >= w * .065 && white >= w * .08 && gold >= w * .025) {
        stdout.writeln('${right + w ~/ 4} ${y + rows ~/ 4}');
        return;
      }
    } else if (rows > 0) {
      rows = 0;
      white = 0;
      gold = 0;
    }
  }
  exit(1);
}
