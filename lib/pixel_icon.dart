import 'dart:math' as math;

import 'package:arcane_ui/src/pixel_icon_art.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Neighboring pixels of one color.
typedef PixelRun = ({int x, int y, int width, int color});

const Map<String, int> _colors = <String, int>{
  'k': 0xff000000,
  'w': 0xffffffff,
  's': 0xffc0c0c0,
  'd': 0xff808080,
  'n': 0xff000080,
  'b': 0xff0000ff,
  'c': 0xff00ffff,
  't': 0xff008080,
  'y': 0xffffff00,
  'o': 0xff808000,
  'r': 0xffff0000,
  'm': 0xff800000,
  'g': 0xff008000,
  'l': 0xff00ff00,
  'p': 0xff800080,
};

/// Outlines of a drawing on a dark face, where black and navy disappear.
const Map<String, int> _nightEdges = <String, int>{
  'k': 0xffc3c6cc,
  'n': 0xff84a0ff,
};

/// Catalogue glyphs and the drawing each one takes.
const Map<int, String> _names = <int, String>{
  0xe06d: 'chevronDown',
  0xe070: 'chevronUp',
  0xe06e: 'chevronLeft',
  0xe06f: 'chevronRight',
  0xe072: 'chevronsLeft',
  0xe073: 'chevronsRight',
  0xe211: 'chevronsUpDown',
  0xe06c: 'check',
  0xe1b2: 'x',
  0xe13d: 'plus',
  0xe081: 'plus',
  0xe11c: 'minus',
  0xe0b6: 'ellipsis',
  0xe048: 'arrowLeft',
  0xe049: 'arrowRight',
  0xe04a: 'arrowUp',
  0xe042: 'arrowDown',
  0xe04d: 'arrowUpRight',
  0xe0eb: 'gripVertical',
  0xe3b1: 'grip',
  0xe0ea: 'grip',
  0xe44f: 'dot',
  0xe19b: 'undo',
  0xe2a1: 'undo',
  0xe143: 'redo',
  0xe2a0: 'redo',
  0xe05d: 'bold',
  0xe0fb: 'italic',
  0xe0d7: 'folder',
  0xe33f: 'folder',
  0xe247: 'folderOpen',
  0xe0c0: 'file',
  0xe0cc: 'fileText',
  0xe0c3: 'fileText',
  0xe14d: 'save',
  0xe18d: 'trash',
  0xe18e: 'trash',
  0xe09e: 'copy',
  0xe0cf: 'copy',
  0xe151: 'search',
  0xe1f9: 'pencil',
  0xe172: 'pencil',
  0xe154: 'settings',
  0xe245: 'settings',
  0xe063: 'calendar',
  0xe2b9: 'calendar',
  0xe087: 'clock',
  0xe0f5: 'house',
  0xe05e: 'book',
  0xe05f: 'bookOpen',
  0xe060: 'bookmark',
  0xe181: 'terminal',
  0xe20a: 'terminal',
  0xe11d: 'monitor',
  0xe0e8: 'globe',
  0xe1dd: 'palette',
  0xe0f9: 'info',
  0xe226: 'circleCheck',
  0xe07c: 'circleCheck',
  0xe077: 'circleAlert',
  0xe084: 'circleAlert',
  0xe127: 'circleAlert',
  0xe193: 'triangleAlert',
  0xe178: 'sun',
  0xe11e: 'moon',
  0xe529: 'layers',
  0xe129: 'package',
  0xe061: 'package',
  0xe10b: 'lock',
  0xe284: 'keyboard',
  0xe0f6: 'image',
  0xe0ad: 'database',
  0xe155: 'share',
  0xe156: 'share',
  0xe176: 'star',
  0xe0f2: 'heart',
  0xe059: 'bell',
  0xe19f: 'user',
  0xe1a4: 'users',
  0xe10f: 'mail',
  0xe163: 'smartphone',
  0xe0b2: 'download',
  0xe19e: 'upload',
  0xe102: 'link',
  0xe0b9: 'externalLink',
  0xe115: 'menu',
  0xe0ba: 'eye',
  0xe13c: 'play',
  0xe080: 'play',
  0xe12e: 'pause',
  0xe145: 'refreshCw',
  0xe1af: 'wifiOff',
  0xe082: 'circleQuestionMark',
  0xe093: 'code',
  0xe206: 'code',
  0xe0a2: 'cornerDownRight',
  0xe0ff: 'layoutGrid',
  0xe141: 'printer',
  0xe0dc: 'funnel',
};

/// A toolbar drawing that stands in for a line glyph in the Win95 family. The
/// line set is too fine for that family's pixels at 16 and 20 pixels.
final class PixelIcon {
  /// Pixels along each side of a drawing.
  static const int side = 16;

  final String name;
  final List<PixelRun> runs;

  /// Drawn in the color of the text beside it. Its runs are all black.
  final bool inked;
  const PixelIcon._(this.name, this.runs, this.inked);

  static final Map<String, PixelIcon> _all = _read(false);
  static final Map<String, PixelIcon> _night = _read(true);

  static Iterable<PixelIcon> get all => _all.values;

  /// The drawing for a catalogue glyph, or null where the glyph itself is used.
  static PixelIcon? of(ArcaneTheme theme, int codepoint) =>
      Skin.covers(theme) && Skin(theme).classic
      ? (theme.colors.roles!.isDark ? _night : _all)[_names[codepoint]]
      : null;

  static PixelIcon? forCharacter(ArcaneTheme theme, String character) =>
      character.runes.length == 1 ? of(theme, character.runes.single) : null;

  /// How many times over each pixel is drawn in a box of [size].
  static int zoom(double size) => math.max(1, size ~/ side);

  /// Room for a glyph of [size]. Drawings do not shrink below their grid.
  static double box(double size) => math.max(size, side.toDouble());

  /// The dark strokes, which are all that a disabled toolbar button keeps.
  List<PixelRun> get strokes => <PixelRun>[
    for (final PixelRun run in runs)
      if (_nightEdges.containsValue(run.color) ||
          PaletteGenerator.relativeLuminance(run.color) < .25)
        run,
  ];

  static Map<String, PixelIcon> _read(bool night) {
    final List<String> lines = pixelIconArt.trimRight().split('\n');
    final Map<String, PixelIcon> icons = <String, PixelIcon>{};
    for (int top = 0; top < lines.length; top += side + 1) {
      final List<String> names = lines[top].trim().split(RegExp(r'\s+'));
      for (final (int column, String name) in names.indexed) {
        final int left = column * (side + 1);
        final List<String> rows = <String>[
          for (int y = 0; y < side; y++)
            lines[top + 1 + y].substring(left, left + side),
        ];
        icons[name] = PixelIcon._(
          name,
          _runs(rows, night),
          rows.join().contains('x'),
        );
      }
    }
    return icons;
  }

  static List<PixelRun> _runs(List<String> rows, bool night) {
    int? color(int x, int y) => switch (rows[y][x]) {
      '.' => null,
      'x' => 0xff000000,
      final String pixel =>
        (night && _outer(rows, x, y) ? _nightEdges[pixel] : null) ??
            _colors[pixel]!,
    };
    final List<PixelRun> runs = <PixelRun>[];
    for (int y = 0; y < side; y++) {
      for (int x = 0; x < side;) {
        final int? fill = color(x, y);
        int end = x + 1;
        while (end < side && color(end, y) == fill) {
          end++;
        }
        if (fill != null) {
          runs.add((x: x, y: y, width: end - x, color: fill));
        }
        x = end;
      }
    }
    return runs;
  }

  /// Whether the pixel at [x] and [y] touches the face behind the drawing.
  static bool _outer(List<String> rows, int x, int y) {
    for (int row = y - 1; row <= y + 1; row++) {
      for (int column = x - 1; column <= x + 1; column++) {
        if (row < 0 || column < 0 || row == side || column == side) return true;
        if (rows[row][column] == '.') return true;
      }
    }
    return false;
  }
}
