import 'dart:math' as math;

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';

/// Groups of settings under each other, and in two columns once there is room
/// for both. They read down the first column and on down the second.
///
/// A group stays in its column while others open, close, come or go, so what
/// somebody works in keeps its place. Only many new groups at once divide the
/// columns again. A single child takes the whole width.
class WorkColumns extends StatefulWidget {
  final List<Widget> children;

  /// How tall each child is beside the others, such as its number of rows. The
  /// columns come out about equally tall. Without it all count the same.
  final List<int>? heights;

  /// Space between two groups in one column.
  final double gap;
  const WorkColumns({
    required this.children,
    this.heights,
    this.gap = 0,
    super.key,
  });

  /// From this width on there are two columns.
  static const double beside = 1080;

  /// Names the box for that width.
  static const String container = 'work-columns';

  @override
  State<WorkColumns> createState() => _WorkColumnsState();
}

class _WorkColumnsState extends State<WorkColumns> {
  /// The child that starts the second column, by its key or else its place.
  Object? _first;
  int _count = 0;

  /// This many more or fewer children divide the columns again.
  static const int _many = 3;

  static Object _nameOf(Widget child, int index) => child.key ?? index;

  /// The number of children in the first column.
  int _split() {
    final List<Widget> children = widget.children;
    if (children.length < 2) {
      _first = null;
      _count = children.length;
      return children.length;
    }
    if (_first != null && (children.length - _count).abs() < _many) {
      final int at =
          children.indexed
              .where(
                ((int, Widget) each) => _nameOf(each.$2, each.$1) == _first,
              )
              .map(((int, Widget) each) => each.$1)
              .firstOrNull ??
          -1;
      if (at > 0) return at;
    }
    final int at = _middle();
    _first = _nameOf(children[at], at);
    _count = children.length;
    return at;
  }

  /// Where the taller of both columns is the least tall. The first one is the
  /// taller one where two places are equally good.
  int _middle() {
    final int count = widget.children.length;
    final List<int> heights =
        widget.heights ?? List<int>.filled(count, 1, growable: false);
    assert(heights.length == count, 'One height for each child');
    final int all = heights.fold(0, (int sum, int each) => sum + each);
    int best = 1, tallest = all + 1, before = 0;
    for (int at = 1; at < count; at++) {
      before += heights[at - 1];
      final int taller = math.max(before, all - before);
      if (taller <= tallest) {
        tallest = taller;
        best = at;
      }
    }
    return best;
  }

  static const BoxWhen _wide = BoxWhen.boxAtLeast(
    Length.px(WorkColumns.beside),
    container: WorkColumns.container,
  );
  static const BoxStyle _box = BoxStyle(
    container: WorkColumns.container,
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    shrink: 0,
    minWidth: Length.zero,
  );
  static const BoxStyle _both = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    minWidth: Length.zero,
    on: [
      BoxOn(
        _wide,
        BoxStyle(
          direction: FlexDirection.row,
          align: BoxAlign.start,
          columnGap: Length.px(24),
        ),
      ),
    ],
  );
  static const BoxStyle _column = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    minWidth: Length.zero,
    on: [BoxOn(_wide, BoxStyle(grow: 1, basis: Length.zero))],
  );

  @override
  Widget build(BuildContext context) {
    final int split = _split();
    final BoxStyle gap = BoxStyle(rowGap: Length.px(widget.gap));
    return StyledBox(
      styles: const [_box],
      children: [
        StyledBox(
          styles: [_both, gap],
          children: [
            StyledBox(
              styles: [_column, gap],
              children: widget.children.sublist(0, split),
            ),
            if (split < widget.children.length)
              StyledBox(
                styles: [_column, gap],
                children: widget.children.sublist(split),
              ),
          ],
        ),
      ],
    );
  }
}
