import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/page.dart';

/// The line between two parts, which the pointer and the arrow keys move.
///
/// It is as thin as a line and takes hold a few pixels around it.
class WorkSplitter extends StatefulWidget {
  /// What it resizes, such as `Files`.
  final String label;

  /// The size of the part in pixels, and what it may be.
  final double size, min, max;

  /// Whether the line moves up and down, between two rows.
  final bool rows;

  /// Whether the part comes after the line, so it grows as the line moves
  /// back.
  final bool trailing;

  /// Follows the line while it moves.
  final ValueChanged<double> onChanged;

  /// Runs with the size that a drag or a key has left.
  final ValueChanged<double>? onSettled;

  /// Goes back to the size that the part had at first.
  final VoidCallback? onReset;
  final List<BoxStyle> styles;
  const WorkSplitter({
    required this.label,
    required this.size,
    required this.min,
    required this.max,
    this.rows = false,
    this.trailing = false,
    required this.onChanged,
    this.onSettled,
    this.onReset,
    this.styles = const [],
    super.key,
  });

  @override
  State<WorkSplitter> createState() => _WorkSplitterState();
}

class _WorkSplitterState extends State<WorkSplitter> {
  static const double _step = 16;
  double _pressedAt = 0, _pressedSize = 0;
  bool _drags = false;

  double _limit(double size) => size < widget.min || widget.max < widget.min
      ? widget.min
      : size > widget.max
      ? widget.max
      : size;

  double get _sign {
    final bool mirrored = !widget.rows && WorkReading.isRightToLeft(context);
    return widget.trailing != mirrored ? -1 : 1;
  }

  double _place(PointerSpot spot) => widget.rows ? spot.y : spot.x;

  double _sizeAt(PointerSpot spot) =>
      _limit(_pressedSize + (_place(spot) - _pressedAt) * _sign);

  void _to(double size) {
    final double next = _limit(size);
    if (next == widget.size) return;
    widget.onChanged(next);
    widget.onSettled?.call(next);
  }

  bool _onKey(KeyPress press) {
    final double step = (press.shift ? 4 : 1) * _step * _sign;
    switch (press.key) {
      case BoxKey.arrowLeft when !widget.rows:
      case BoxKey.arrowUp when widget.rows:
        _to(widget.size - step);
      case BoxKey.arrowRight when !widget.rows:
      case BoxKey.arrowDown when widget.rows:
        _to(widget.size + step);
      case BoxKey.home:
        _to(widget.min);
      case BoxKey.end:
        _to(widget.max);
      case BoxKey.enter when widget.onReset != null:
        widget.onReset!();
      default:
        return false;
    }
    return true;
  }

  static const BoxStyle _column = BoxStyle(
    width: Length.px(1),
    cursor: BoxCursor.resizeColumn,
    on: [
      BoxOn(
        BoxWhen.forcedColors,
        BoxStyle(border: BoxLines.only(left: BoxLine(1, Color(0xff000000)))),
      ),
    ],
  );
  static const BoxStyle _row = BoxStyle(
    height: Length.px(1),
    cursor: BoxCursor.resizeRow,
    on: [
      BoxOn(
        BoxWhen.forcedColors,
        BoxStyle(border: BoxLines.only(top: BoxLine(1, Color(0xff000000)))),
      ),
    ],
  );
  static const BoxStyle _line = BoxStyle(
    position: BoxPosition.relative,
    shrink: 0,
    layer: 2,
    touchPanning: TouchPanning.none,
  );

  /// What takes hold around the line.
  static const BoxStyle _hold = BoxStyle(position: BoxPosition.absolute);
  static const BoxStyle _holdColumn = BoxStyle(
    top: Length.zero,
    bottom: Length.zero,
    left: Length.px(-4),
    right: Length.px(-4),
  );
  static const BoxStyle _holdRow = BoxStyle(
    left: Length.zero,
    right: Length.zero,
    top: Length.px(-4),
    bottom: Length.px(-4),
  );

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    return StyledBox(
      styles: [
        _line,
        widget.rows ? _row : _column,
        BoxStyle(
          background: _drags ? c.ring : c.divider,
          on: [
            BoxOn(BoxWhen.hovered, BoxStyle(background: c.ring)),
            BoxOn(BoxWhen.focused, BoxStyle(background: c.ring)),
          ],
        ),
        ...widget.styles,
      ],
      semantics: BoxSemantics(
        role: BoxRole.separator,
        label: widget.label,
        axis: widget.rows ? Axis.horizontal : Axis.vertical,
        range: BoxRange(
          widget.size.roundToDouble(),
          min: widget.min,
          max: widget.max,
        ),
      ),
      tabIndex: 0,
      onKey: _onKey,
      drag: BoxDrag(
        slack: 0,
        onPress: (spot) {
          _pressedAt = _place(spot);
          _pressedSize = widget.size;
          setState(() => _drags = true);
        },
        onMove: (spot) {
          final double size = _sizeAt(spot);
          if (size != widget.size) widget.onChanged(size);
        },
        onRelease: (spot) {
          setState(() => _drags = false);
          if (widget.size != _pressedSize) widget.onSettled?.call(widget.size);
        },
      ),
      children: [
        StyledBox(styles: [_hold, widget.rows ? _holdRow : _holdColumn]),
      ],
    );
  }
}

/// Two parts with a line between them. One of them has a size of its own, and
/// the other one takes the rest.
class WorkSplit extends StatefulWidget {
  /// What the sized part is, such as `Preview`.
  final String label;
  final Widget first, second;

  /// The size of the sized part at first, and what it may be.
  final double size, min, max;

  /// Puts the parts under each other.
  final bool rows;

  /// Whether [second] is the sized part.
  final bool sizesSecond;

  /// Up to this width of the window the parts stand under each other and scroll
  /// together, each as tall as its content. With [rows] the sized part stays at
  /// [size]. Null keeps the line between them.
  final double? stacksBelow;
  final ValueChanged<double>? onSettled;
  const WorkSplit({
    required this.label,
    required this.first,
    required this.second,
    required this.size,
    this.min = 200,
    this.max = 720,
    this.rows = false,
    this.sizesSecond = false,
    this.stacksBelow = WorkSize.narrow,
    this.onSettled,
    super.key,
  });

  @override
  State<WorkSplit> createState() => _WorkSplitState();
}

class _WorkSplitState extends State<WorkSplit> {
  late double _size = widget.size;

  static const BoxStyle _frame = BoxStyle(
    display: BoxDisplay.flex,
    grow: 1,
    minWidth: Length.zero,
    minHeight: Length.zero,
  );
  static const BoxStyle _part = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    minWidth: Length.zero,
    minHeight: Length.zero,
  );
  static const BoxStyle _rest = BoxStyle(
    grow: 1,
    shrink: 1,
    basis: Length.zero,
  );

  @override
  Widget build(BuildContext context) {
    final double? stacks = widget.stacksBelow;
    BoxStyle whenStacked(BoxStyle style) => BoxStyle(
      on: [if (stacks != null) BoxOn(BoxWhen.atMost(stacks), style)],
    );
    Widget part(Widget child, {required bool sized}) => StyledBox(
      styles: [
        _part,
        if (!sized)
          _rest
        else if (widget.rows)
          BoxStyle(
            height: Length.px(_size),
            shrink: 0,
            on: [
              if (stacks != null && _size != widget.size)
                BoxOn(
                  BoxWhen.atMost(stacks),
                  BoxStyle(height: Length.px(widget.size)),
                ),
            ],
          )
        else
          BoxStyle(
            width: Length.px(_size),
            maxWidth: const Length.percent(80),
            shrink: 0,
          ),
        // What scrolls by itself has no height in a flexible box without one.
        if (!sized || !widget.rows)
          whenStacked(
            const BoxStyle(
              display: BoxDisplay.block,
              width: Length.auto,
              maxWidth: Length.none,
              basis: Length.auto,
              grow: 0,
              shrink: 0,
            ),
          ),
      ],
      children: [child],
    );
    return StyledBox(
      styles: [
        _frame,
        if (widget.rows) const BoxStyle(direction: FlexDirection.column),
        whenStacked(
          const BoxStyle(
            direction: FlexDirection.column,
            overflowY: BoxOverflow.auto,
          ),
        ),
      ],
      children: [
        part(widget.first, sized: !widget.sizesSecond),
        WorkSplitter(
          label: widget.label,
          size: _size,
          min: widget.min,
          max: widget.max,
          rows: widget.rows,
          trailing: widget.sizesSecond,
          onChanged: (size) => setState(() => _size = size),
          onSettled: widget.onSettled,
          onReset: () {
            setState(() => _size = widget.size);
            widget.onSettled?.call(widget.size);
          },
          styles: [whenStacked(const BoxStyle(display: BoxDisplay.none))],
        ),
        part(widget.second, sized: widget.sizesSecond),
      ],
    );
  }
}
