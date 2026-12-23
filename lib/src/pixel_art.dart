/// The pixel marks of the Arcane family. Both renderers draw the same cells,
/// so the marks keep the grain of the landscape in its artwork.
final class PixelArt {
  final int columns;

  /// Filled cells of each row, from top to bottom.
  final List<List<int>> cells;
  const PixelArt._(this.columns, this.cells);

  /// The end of a filled bar, a square as tall as the bar whose pixels thin
  /// out from left to right.
  static const PixelArt edge = PixelArt._(4, <List<int>>[
    <int>[0, 2],
    <int>[1],
    <int>[0, 3],
    <int>[0, 1],
  ]);

  static const PixelArt tick = PixelArt._(7, <List<int>>[
    <int>[6],
    <int>[5, 6],
    <int>[0, 4, 5],
    <int>[0, 1, 3, 4],
    <int>[1, 2, 3],
    <int>[2],
  ]);

  static const PixelArt dot = PixelArt._(4, <List<int>>[
    <int>[1, 2],
    <int>[0, 1, 2, 3],
    <int>[0, 1, 2, 3],
    <int>[1, 2],
  ]);

  /// The grip on the thumb of a slider.
  static const PixelArt grip = PixelArt._(3, <List<int>>[
    <int>[0, 2],
    <int>[],
    <int>[0, 2],
    <int>[],
    <int>[0, 2],
  ]);

  /// The blocks of the spinner, clockwise from the top. Each is two cells
  /// wide on a grid of [orbitSide] cells and lights up in turn.
  static const List<(int column, int row)> orbit = <(int, int)>[
    (3, 0),
    (6, 0),
    (6, 3),
    (6, 6),
    (3, 6),
    (0, 6),
    (0, 3),
    (0, 0),
  ];
  static const int orbitSide = 8;

  /// Opacity of [block] while the block at [lit] leads.
  static double orbitOpacity(int block, int lit) =>
      const <double>[1, .75, .55, .4, .3, .2, .2, .2][(lit - block) % 8];

  int get rows => cells.length;

  /// The cells as an SVG path in a view box of [columns] by [rows].
  String get path => <String>[
    for (int row = 0; row < rows; row++)
      for (final int column in cells[row]) 'M$column ${row}h1v1h-1z',
  ].join();
}
