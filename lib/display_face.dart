import 'dart:math' as math;

import 'package:arcane_ui_theme/arcane_ui_theme.dart';

export 'package:arcane_ui/src/compact.dart';

const List<double> _steps = <double>[72, 56, 48, 40, 36, 32, 28, 24, 20];

/// Size of a heading in a column of [column] pixels. [word] is the width of
/// its longest word at [size].
///
/// Titles above 32 pixels need 600 pixels for their full size. A [fixed] size
/// only gives way to a word that would break, down to 20 pixels.
///
/// A bitmap [font] only has multiples of its strike. It takes the one nearest
/// to the size an outline would have.
double displaySize(
  double size, {
  required double column,
  required double word,
  bool fixed = false,
  String? font,
}) {
  final double limit = fixed || size <= 32
      ? size
      : math.max(32 + (size - 32) / 5, column * size / 600);
  bool holds(double step) => word * step / size <= column;
  if (font != null && isBitmapFace(font)) {
    final double strike = crispSize(font, 1);
    double step = size;
    while (step > strike && (step > limit + strike / 2 || !holds(step))) {
      step -= strike;
    }
    return step;
  }
  bool fits(double step) => step <= limit && holds(step);
  if (size <= _steps.last || fits(size)) return size;
  return _steps.firstWhere(
    (double step) => step < size && fits(step),
    orElse: () => _steps.last,
  );
}
