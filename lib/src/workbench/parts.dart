import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/row_look.dart';

/// Which bar of the frame a [WorkBar] is.
enum WorkBarKind { toolbar, header, footer }

/// A row of tools with one line at its edge.
///
/// [start] keeps its size, [middle] takes the room that is left and is the
/// first to be cut, and [end] stays at the far side. The [tools] come after
/// it and give way once the middle is down to [middleMin].
class WorkBar extends StatelessWidget {
  final WorkBarKind kind;
  final List<Widget> start, end;
  final Widget? middle;

  /// Tools that fold into a menu where they do not fit, such as [WorkTools].
  final Widget? tools;

  /// The width that the middle keeps, in pixels.
  final double middleMin;

  /// Space between the tools.
  final double gap;

  /// What the bar is for a screen reader.
  final String? label;
  const WorkBar({
    this.kind = WorkBarKind.toolbar,
    this.start = const [],
    this.middle,
    this.end = const [],
    this.tools,
    this.middleMin = 0,
    this.gap = 4,
    this.label,
    super.key,
  });
  const WorkBar.header({
    this.start = const [],
    this.middle,
    this.end = const [],
    this.tools,
    this.middleMin = 0,
    this.gap = 4,
    this.label,
    super.key,
  }) : kind = WorkBarKind.header;
  const WorkBar.footer({
    this.start = const [],
    this.middle,
    this.end = const [],
    this.tools,
    this.middleMin = 0,
    this.gap = 12,
    this.label,
    super.key,
  }) : kind = WorkBarKind.footer;

  static const BoxStyle _bar = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
    minWidth: Length.zero,
    padding: Insets.symmetric(horizontal: Length.px(8)),
  );
  static const BoxStyle _group = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
  );
  static const BoxStyle _middle = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    grow: 1,
    shrink: 1,
    basis: Length.zero,
    minWidth: Length.zero,
    overflowX: BoxOverflow.hidden,
  );

  static const BoxStyle _tools = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 1,
    minWidth: Length.zero,
  );

  /// Two bare texts beside each other would be one text.
  static List<Widget> _apart(List<Widget> tools) => [
    for (final Widget tool in tools)
      tool is TextRun ? StyledBox(tag: BoxTag.span, children: [tool]) : tool,
  ];

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    final bool footer = kind == WorkBarKind.footer;
    final Length height = WorkSize.grown(switch (kind) {
      WorkBarKind.toolbar => WorkSize.toolbar,
      WorkBarKind.header => WorkSize.header,
      WorkBarKind.footer => WorkSize.footer,
    });
    final BoxLine line = BoxLine(1, c.divider);
    final BoxStyle between = BoxStyle(columnGap: Length.px(gap));
    return StyledBox(
      semantics: BoxSemantics(
        role: label == null ? null : BoxRole.group,
        label: label,
      ),
      styles: [
        _bar,
        BoxStyle(
          height: height,
          on: [
            // The controls of a finger are higher than the bar of a mouse.
            BoxOn(
              BoxWhen.coarsePointer,
              BoxStyle(height: Length.auto, minHeight: height),
            ),
          ],
          background: c.panel,
          border: footer
              ? BoxLines.only(top: line)
              : BoxLines.only(bottom: line),
          color: footer ? c.muted : null,
          fontSize: footer ? const Length.rem(12 / 16) : null,
        ),
        between,
      ],
      children: [
        if (start.isNotEmpty)
          StyledBox(styles: [_group, between], children: _apart(start)),
        StyledBox(
          styles: [
            _middle,
            between,
            if (middleMin > 0) BoxStyle(minWidth: Length.px(middleMin)),
          ],
          children: [?middle],
        ),
        if (end.isNotEmpty)
          StyledBox(styles: [_group, between], children: _apart(end)),
        if (tools case final Widget tools)
          StyledBox(styles: const [_tools], children: [tools]),
      ],
    );
  }
}

/// A short upright line between two groups of tools, or one between two [rows].
class WorkDivider extends StatelessWidget {
  /// Draws a level line, as wide as the column that it is in.
  final bool rows;
  const WorkDivider({this.rows = false, super.key});

  static const BoxStyle _upright = BoxStyle(
    width: Length.px(1),
    height: Length.px(18),
    shrink: 0,
    margin: Insets.symmetric(horizontal: Length.px(4)),
  );
  static const BoxStyle _level = BoxStyle(
    height: Length.px(1),
    alignSelf: BoxAlign.stretch,
    shrink: 0,
  );

  @override
  Widget build(BuildContext context) {
    // A border, as forced colors take a ground away.
    final BoxLine line = BoxLine(1, WorkColors.of(context).divider);
    return StyledBox(
      semantics: BoxSemantics.decoration,
      styles: [
        rows ? _level : _upright,
        BoxStyle(
          border: rows ? BoxLines.only(top: line) : BoxLines.only(left: line),
        ),
      ],
    );
  }
}

/// The islands of a column under each other, with six pixels around each.
class WorkColumn extends StatelessWidget {
  final List<Widget> children;
  const WorkColumn({required this.children, super.key});

  @override
  Widget build(BuildContext context) => StyledBox(
    styles: const [
      BoxStyle(
        display: BoxDisplay.flex,
        direction: FlexDirection.column,
        rowGap: Length.px(WorkSize.gap),
        padding: Insets.all(Length.px(WorkSize.gap)),
        grow: 1,
        minWidth: Length.zero,
        minHeight: Length.zero,
      ),
    ],
    children: children,
  );
}

/// A box on the ground of a [WorkColumn].
class WorkIsland extends StatelessWidget {
  final List<Widget> children;

  /// Takes the height that is left in the column, and scrolls.
  final bool fills;

  /// Space between the edge and the content. Rows bring their own.
  final double padding;
  final String? id;

  /// What the box holds, where it scrolls or stands for a part of the page.
  final String? label;
  const WorkIsland({
    required this.children,
    this.fills = false,
    this.padding = 4,
    this.id,
    this.label,
    super.key,
  });

  static const BoxStyle _box = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    corners: BoxCorners.all(Length.px(4)),
    shrink: 0,
  );
  static const BoxStyle _fill = BoxStyle(
    grow: 1,
    shrink: 1,
    basis: Length.zero,
    minHeight: Length.zero,
    overflowY: BoxOverflow.auto,
    overflowX: BoxOverflow.hidden,
    holdsScrollY: true,
  );

  @override
  Widget build(BuildContext context) => StyledBox(
    id: id,
    semantics: BoxSemantics(
      role: label == null ? null : BoxRole.group,
      label: label,
    ),
    styles: [
      _box,
      if (fills) _fill,
      BoxStyle(
        background: WorkColors.of(context).panel,
        padding: Insets.all(Length.px(padding)),
      ),
    ],
    children: children,
  );
}

/// Content that scrolls in the room that is left.
class WorkScroll extends StatelessWidget {
  final Widget child;
  final String? id;
  final double padding;

  /// The widest that the content gets, in the middle of a wide window.
  final double? maxWidth;
  const WorkScroll({
    required this.child,
    this.id,
    this.padding = 0,
    this.maxWidth,
    super.key,
  });

  static const BoxStyle _scroll = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    grow: 1,
    shrink: 1,
    basis: Length.zero,
    minHeight: Length.zero,
    minWidth: Length.zero,
    overflowY: BoxOverflow.auto,
    overflowX: BoxOverflow.hidden,
  );
  static const BoxStyle _inner = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    grow: 1,
    shrink: 0,
    width: Length.full,
  );

  @override
  Widget build(BuildContext context) => StyledBox(
    id: id,
    styles: const [_scroll],
    children: [
      StyledBox(
        styles: [
          _inner,
          BoxStyle(
            padding: Insets.all(Length.px(padding)),
            maxWidth: switch (maxWidth) {
              final double width => Length.px(width),
              null => null,
            },
            alignSelf: maxWidth == null ? null : BoxAlign.center,
          ),
        ],
        children: [child],
      ),
    ],
  );
}

/// The name of a part of a column, in line with the rows under it.
class WorkHeading extends StatelessWidget {
  final String text;

  /// The level in the outline of the page.
  final BoxTag tag;
  final List<Widget> actions;
  const WorkHeading(
    this.text, {
    this.tag = BoxTag.h2,
    this.actions = const [],
    super.key,
  });

  static const BoxStyle _row = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(4),
    minHeight: Length.px(WorkSize.row),
    shrink: 0,
    padding: Insets.symmetric(horizontal: Length.px(8)),
  );
  static const BoxStyle _text = BoxStyle(
    weight: 600,
    grow: 1,
    minWidth: Length.zero,
    whiteSpace: WhiteSpace.nowrap,
    overflowX: BoxOverflow.hidden,
    ellipsis: true,
  );

  @override
  Widget build(BuildContext context) => StyledBox(
    styles: const [_row],
    children: [
      StyledBox.text(text, tag: tag, styles: const [_text]),
      ...actions,
    ],
  );
}

/// A number beside a name, such as how many files a folder holds.
class WorkCount extends StatelessWidget {
  final int value;
  final WorkTone tone;

  /// What is counted, for a screen reader.
  final String? label;
  const WorkCount(
    this.value, {
    this.tone = WorkTone.neutral,
    this.label,
    super.key,
  });

  @override
  Widget build(BuildContext context) => StyledBox(
    tag: BoxTag.span,
    semantics: BoxSemantics(
      role: label == null ? null : BoxRole.img,
      label: label,
    ),
    styles: [
      BoxStyle(
        fontSize: const Length.rem(11 / 16),
        tabularFigures: true,
        shrink: 0,
        color: WorkColors.of(context).inkOf(tone),
      ),
    ],
    children: [TextRun('$value')],
  );
}

/// A mark on something that is unsaved, wrong or live, with its reason in
/// words.
class WorkMark extends StatelessWidget {
  final WorkTone tone;

  /// What the mark says, such as `Not saved`.
  final String label;

  /// Null draws a dot.
  final IconData? icon;
  const WorkMark(this.label, {required this.tone, this.icon, super.key});

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    return StyledBox(
      tag: BoxTag.span,
      title: label,
      semantics: BoxSemantics(role: BoxRole.img, label: label),
      styles: const [
        BoxStyle(
          display: BoxDisplay.inlineFlex,
          align: BoxAlign.center,
          justify: BoxAlign.center,
          width: Length.px(16),
          height: Length.px(16),
          shrink: 0,
        ),
      ],
      children: [
        if (icon case final IconData icon)
          Icon.catalogue(icon, size: IconSize.xs, tint: c.inkOf(tone))
        else
          StyledBox(
            tag: BoxTag.span,
            styles: [RowLook.dot, RowLook(c).dots[tone]!],
          ),
      ],
    );
  }
}
