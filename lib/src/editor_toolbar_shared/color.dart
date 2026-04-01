import 'package:flutter/material.dart';

Color hexToColor(String? hexString) {
  if (hexString == null) {
    return Colors.black;
  }
  final hexRegex = RegExp(r'([0-9A-Fa-f]{3}|[0-9A-Fa-f]{6})$');

  hexString = hexString.replaceAll('#', '');
  if (!hexRegex.hasMatch(hexString)) {
    return Colors.black;
  }

  final buffer = StringBuffer();
  if (hexString.length == 6 || hexString.length == 7) buffer.write('ff');
  buffer.write(hexString);
  return Color(int.tryParse(buffer.toString(), radix: 16) ?? 0xFF000000);
}

// Without the hash sign (`#`).
String colorToHex(Color color) {
  int floatToInt8(double x) => (x * 255.0).round() & 0xff;

  final alpha = floatToInt8(color.a);
  final red = floatToInt8(color.r);
  final green = floatToInt8(color.g);
  final blue = floatToInt8(color.b);

  return '${alpha.toRadixString(16).padLeft(2, '0')}'
          '${red.toRadixString(16).padLeft(2, '0')}'
          '${green.toRadixString(16).padLeft(2, '0')}'
          '${blue.toRadixString(16).padLeft(2, '0')}'
      .toUpperCase();
}

// 适配 3.22.0 后续删除此扩展
extension ColorExtension on Color {
  double get r => red / 255.0;
  double get g => green / 255.0;
  double get b => blue / 255.0;
  double get a => alpha / 255.0;

  /// 与新版 [Color.withValues] 对齐；仅 [alpha] 时走 [withOpacity]，否则按 0.0–1.0 分量重建颜色。
  Color withValues({double? alpha, double? red, double? green, double? blue}) {
    if (red == null && green == null && blue == null) {
      if (alpha != null) {
        return withOpacity(alpha);
      }
      return this;
    }
    final int a =
        alpha != null ? (alpha * 255.0).round().clamp(0, 255) : this.alpha;
    final int r = red != null ? (red * 255.0).round().clamp(0, 255) : this.red;
    final int g =
        green != null ? (green * 255.0).round().clamp(0, 255) : this.green;
    final int b =
        blue != null ? (blue * 255.0).round().clamp(0, 255) : this.blue;
    return Color.fromARGB(a, r, g, b);
  }
}
