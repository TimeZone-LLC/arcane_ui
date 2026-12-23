import 'dart:math' as math;

import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// The pie of a drive's property sheet, seen from slightly above. The slice of
/// [amount] starts at twelve and follows the clock.
final class PixelPie {
  static const int _depth = 6;

  final int width, ink, rest, line;
  final double amount;
  const PixelPie({
    required this.width,
    required this.amount,
    required this.ink,
    required this.rest,
    required this.line,
  });

  int get height => (width * .52).round() + _depth;
  double get _rx => width / 2;
  double get _ry => (height - _depth) / 2;

  bool _top(int x, int y) {
    final double dx = (x + .5 - _rx) / _rx, dy = (y + .5 - _ry) / _ry;
    return dx * dx + dy * dy <= 1;
  }

  bool _solid(int x, int y) {
    if (_top(x, y)) return true;
    if (y < _ry) return false;
    for (int drop = 1; drop <= _depth; drop++) {
      if (_top(x, y - drop)) return true;
    }
    return false;
  }

  int _slice(double dx, double dy) {
    final double turn = math.atan2(dx, -dy);
    return (turn < 0 ? turn + 2 * math.pi : turn) < amount * 2 * math.pi
        ? ink
        : rest;
  }

  int? _color(int x, int y) {
    if (!_solid(x, y)) return null;
    final bool top = _top(x, y);
    if (!_solid(x - 1, y) ||
        !_solid(x + 1, y) ||
        !_solid(x, y - 1) ||
        !_solid(x, y + 1) ||
        !top && _top(x, y - 1)) {
      return line;
    }
    final double dx = (x + .5 - _rx) / _rx;
    if (top) return _slice(dx, (y + .5 - _ry) / _ry);
    // The wall below the front rim continues the slice above it, in shadow.
    return PaletteGenerator.blendColors(
      0xff000000,
      _slice(dx, math.sqrt(math.max(0, 1 - dx * dx))),
      .4,
    );
  }

  List<PixelRun> get runs {
    final List<PixelRun> runs = <PixelRun>[];
    for (int y = 0; y < height; y++) {
      int start = 0;
      int? color = _color(0, y);
      for (int x = 1; x <= width; x++) {
        final int? next = x == width ? null : _color(x, y);
        if (next == color && x < width) continue;
        if (color != null) {
          runs.add((x: start, y: y, width: x - start, color: color));
        }
        start = x;
        color = next;
      }
    }
    return runs;
  }
}
