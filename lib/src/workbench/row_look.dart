import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/row_shape.dart';

/// The space before a row with a mouse and with a finger.
typedef RowIndent = ({double mouse, double touch});

/// How dragged rows show on a row where they would land.
enum RowMark { none, before, after, onto }

/// The styles of rows in one set of colors. They are made once, since a host
/// writes a rule for every new style object.
class RowLook {
  final WorkColors c;
  RowLook._(this.c);

  static final Expando<RowLook> _known = Expando<RowLook>();
  factory RowLook(WorkColors c) => _known[c] ??= RowLook._(c);
  factory RowLook.of(BuildContext context) => RowLook(WorkColors.of(context));

  static const String group = 'work-row';
  static const BoxCorners _corners = BoxCorners.all(Length.px(4));
  static const BoxStyle _coarse = BoxStyle(minHeight: Length.px(touch));

  /// The height of a row for a finger.
  static const double touch = 44;

  static const BoxStyle frame = BoxStyle(
    position: BoxPosition.relative,
    layer: 0,
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
    minWidth: Length.zero,
    minHeight: Length.px(WorkSize.row),
    corners: _corners,
    on: [BoxOn(BoxWhen.coarsePointer, _coarse)],
  );
  static const BoxStyle press = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    alignSelf: BoxAlign.stretch,
    columnGap: Length.px(8),
    grow: 1,
    basis: Length.zero,
    minWidth: Length.zero,
    minHeight: Length.px(WorkSize.row),
    padding: Insets.symmetric(horizontal: Length.px(8)),
    corners: _corners,
    textAlign: TextAlign.start,
    textPicking: TextPicking.none,
    cursor: BoxCursor.pointer,
    on: [
      BoxOn(BoxWhen.coarsePointer, _coarse),
      BoxOn(BoxWhen.disabled, BoxStyle(cursor: BoxCursor.notAllowed)),
    ],
  );

  /// The room above and below two lines.
  static const BoxStyle noted = BoxStyle(
    padding: Insets.symmetric(vertical: Length.px(4)),
  );

  /// A row that nothing happens on, or that holds a field.
  static const BoxStyle still = BoxStyle(cursor: BoxCursor.normal);

  /// Beside a part that brings the space of its own.
  static const BoxStyle afterLeft = BoxStyle(
    padding: Insets.only(left: Length.px(2)),
  );
  static const BoxStyle afterRight = BoxStyle(
    padding: Insets.only(right: Length.px(2)),
  );
  static const BoxStyle grabbing = BoxStyle(cursor: BoxCursor.grabbing);
  static const BoxStyle dimmed = BoxStyle(opacity: .5);
  static const BoxStyle words = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    rowGap: Length.px(2),
    grow: 1,
    basis: Length.zero,
    minWidth: Length.zero,
  );
  static const BoxStyle line = BoxStyle(
    display: BoxDisplay.block,
    whiteSpace: WhiteSpace.nowrap,
    overflowX: BoxOverflow.hidden,
    ellipsis: true,
  );

  /// Hides the tools of a row that nobody points at. Only that is said, so in
  /// a drawer that is not seen they never show by themselves.
  static const BoxStyle waiting = BoxStyle(
    on: [
      BoxOn(
        BoxWhen.not(
          BoxWhen.any([
            BoxWhen.around(group, BoxState.hovered),
            BoxWhen.around(group, BoxState.focusWithin),
            BoxWhen.coarsePointer,
          ]),
        ),
        BoxStyle(visible: false),
      ),
    ],
  );

  /// What a tool takes at the end of a row.
  static const double _tool = 28;
  static const BoxStyle tool = BoxStyle(width: Length.px(_tool));

  /// Beside a field the tools have their room before they show, so that they
  /// neither cover nor move what somebody types.
  static const BoxStyle toolsBeside = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
    padding: Insets.symmetric(horizontal: Length.px(2)),
  );

  /// Elsewhere they lie over the end of the row, inside of the line that shows
  /// the focus. A finger cannot hover, so there both show.
  static const BoxStyle tools = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.px(2),
    bottom: Length.px(2),
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    padding: Insets.symmetric(horizontal: Length.px(2)),
    corners: _corners,
    on: [BoxOn(BoxWhen.coarsePointer, BoxStyle(position: BoxPosition.flow))],
  );
  static const BoxStyle keptTools = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
    padding: Insets.symmetric(horizontal: Length.px(2)),
  );
  static const BoxStyle atRight = BoxStyle(right: Length.px(2));
  static const BoxStyle atLeft = BoxStyle(left: Length.px(2));

  static final Map<(int, bool, bool), BoxStyle> _rooms = {};

  /// The room at the end of a row for [places] tools that only the rows beside
  /// it have, or for [all] of theirs where it has none itself.
  static BoxStyle room(int places, {required bool all, required bool atLeft}) {
    Insets wide(double tool) {
      final Length end = Length.px(8 + (all ? 4 : 0) + places * tool);
      return atLeft ? Insets.only(left: end) : Insets.only(right: end);
    }

    return _rooms[(places, all, atLeft)] ??= BoxStyle(
      padding: wide(_tool),
      on: [BoxOn(BoxWhen.coarsePointer, BoxStyle(padding: wide(touch)))],
    );
  }

  static const BoxStyle _side = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
    alignSelf: BoxAlign.stretch,
    shrink: 0,
  );
  static const BoxStyle grip = BoxStyle(
    width: Length.px(16),
    cursor: BoxCursor.grab,
    touchPanning: TouchPanning.none,
    textPicking: TextPicking.none,
    opacity: 0,
    on: [
      BoxOn(BoxWhen.around(group, BoxState.hovered), BoxStyle(opacity: 1)),
      BoxOn(BoxWhen.around(group, BoxState.focusWithin), BoxStyle(opacity: 1)),
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(width: Length.px(touch), opacity: 1),
      ),
    ],
  );
  static const BoxStyle gripRoom = BoxStyle(
    width: Length.px(16),
    shrink: 0,
    on: [BoxOn(BoxWhen.coarsePointer, BoxStyle(width: Length.px(touch)))],
  );
  static const BoxStyle check = BoxStyle(
    width: Length.px(28),
    corners: _corners,
    cursor: BoxCursor.pointer,
    on: [BoxOn(BoxWhen.coarsePointer, BoxStyle(width: Length.px(touch)))],
  );

  /// The names beside it count on its width, which the letters of the icons
  /// have only once they are loaded.
  static const BoxStyle arrow = BoxStyle(
    display: BoxDisplay.flex,
    justify: BoxAlign.center,
    width: Length.px(12),
    shrink: 0,
  );
  static const BoxStyle fold = BoxStyle(
    width: Length.px(26),
    corners: _corners,
    cursor: BoxCursor.pointer,
    on: [BoxOn(BoxWhen.coarsePointer, BoxStyle(width: Length.px(touch)))],
  );

  static const BoxStyle _tick = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
    width: Length.px(16),
    height: Length.px(16),
    corners: BoxCorners.all(Length.px(3)),
  );

  static final Map<RowIndent, BoxStyle> _indents = {};

  /// The space before what a row begins with.
  static BoxStyle indent(RowIndent space) => _indents[space] ??= BoxStyle(
    width: Length.px(space.mouse),
    shrink: 0,
    on: [
      if (space.touch != space.mouse)
        BoxOn(BoxWhen.coarsePointer, BoxStyle(width: Length.px(space.touch))),
    ],
  );

  /// How far a row that lies [depth] deep in a tree moves in, or null for not
  /// at all.
  ///
  /// An arrow that is a control of its own lies outside of the row that it
  /// moves. A row without an arrow starts [under] the names beside it that have
  /// one. With a grip or a check before all rows it is [apart] from the arrows.
  static RowIndent? indentAt(
    int depth, {
    required RowShape own,
    required RowShape all,
    required bool under,
    required bool apart,
  }) {
    final double in_ = depth * 14;
    if (own.splits) return depth == 0 ? null : (mouse: in_, touch: in_);
    // The gap after the space counts as well.
    if (!under) return depth == 0 ? null : (mouse: in_ - 8, touch: in_ - 8);
    final double more = all.splits && apart ? 6 : 0;
    return (mouse: in_ + 12 + more, touch: in_ + (all.splits ? 30 : 12) + more);
  }

  static const BoxStyle light = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.zero,
    right: Length.zero,
    bottom: Length.zero,
    left: Length.zero,
    layer: -1,
    corners: _corners,
    catchesPointer: false,
    opacity: 0,
    animation: BoxAnimation([
      BoxFrame(0, BoxStyle(opacity: .4)),
      BoxFrame(1, BoxStyle(opacity: 0)),
    ], duration: lightTime),
    on: [
      BoxOn(
        BoxWhen.reducedMotion,
        BoxStyle(
          animation: BoxAnimation(
            [
              BoxFrame(0, BoxStyle(opacity: .4)),
              BoxFrame(.99, BoxStyle(opacity: .4)),
              BoxFrame(1, BoxStyle(opacity: 0)),
            ],
            duration: lightTime,
            curve: BoxCurve.linear,
          ),
        ),
      ),
    ],
  );
  static const Duration lightTime = Duration(milliseconds: 800);

  /// The line at a landing place. A border, as the colors that a person forces
  /// take away every ground.
  static const BoxStyle _landing = BoxStyle(
    position: BoxPosition.absolute,
    left: Length.zero,
    right: Length.zero,
    height: Length.zero,
    layer: 2,
    catchesPointer: false,
  );

  // A person who forces colors sees no ground, so these rows get a frame.
  static const BoxOn _forced = BoxOn(
    BoxWhen.forcedColors,
    BoxStyle(outline: BoxLine(1, Color(0xff000000)), outlineGap: -1),
  );

  /// The ground of a row, first for the row and then for the tools, which lie
  /// over the marks unless a finger needs both.
  late final (BoxStyle, BoxStyle) chosen = _ground(c.selected);
  late final (BoxStyle, BoxStyle) open = _ground(c.toggle);
  static (BoxStyle, BoxStyle) _ground(Color color) => (
    BoxStyle(background: color, on: const [_forced]),
    BoxStyle(background: color),
  );
  late final (BoxStyle, BoxStyle) plain = (
    BoxStyle(on: [BoxOn(BoxWhen.hovered, BoxStyle(background: c.hover))]),
    BoxStyle(
      background: c.hover,
      on: const [
        BoxOn(BoxWhen.coarsePointer, BoxStyle(background: Color(0x00000000))),
      ],
    ),
  );

  late final BoxStyle muted = BoxStyle(color: c.muted);

  /// Under an item of settings.
  late final BoxStyle rule = BoxStyle(
    border: BoxLines.only(bottom: BoxLine(1, c.divider)),
  );

  /// The same over the end of what an open item shows, which may have such a
  /// line itself.
  late final BoxStyle ruleOver = BoxStyle(
    position: BoxPosition.absolute,
    left: Length.zero,
    right: Length.zero,
    bottom: Length.zero,
    height: Length.zero,
    layer: 1,
    catchesPointer: false,
    border: BoxLines.only(top: BoxLine(1, c.divider)),
  );
  late final BoxStyle note = BoxStyle(
    fontSize: const Length.rem(12 / 16),
    color: c.muted,
  );
  late final Map<WorkTone, BoxStyle> inks = {
    for (final WorkTone tone in WorkTone.values)
      if (tone != WorkTone.neutral) tone: BoxStyle(color: c.inkOf(tone)),
  };
  late final BoxStyle lit = BoxStyle(background: c.ring);

  /// A dot, as a border where a person forces the colors.
  static const BoxStyle dot = BoxStyle(
    display: BoxDisplay.block,
    width: Length.px(7),
    height: Length.px(7),
    corners: BoxCorners.round,
    on: [
      BoxOn(
        BoxWhen.forcedColors,
        BoxStyle(border: BoxLines.all(BoxLine(4, TextInk()))),
      ),
    ],
  );
  late final Map<WorkTone, BoxStyle> dots = {
    for (final WorkTone tone in WorkTone.values)
      tone: BoxStyle(background: c.inkOf(tone)),
  };

  final Map<(int, bool), BoxStyle> _stripes = {};

  /// The ground of a setting that lies [depth] deep in others.
  BoxStyle stripe(int depth, {required bool odd}) =>
      _stripes[(depth, odd)] ??= BoxStyle(background: c.row(depth, odd: odd));
  late final BoxStyle side = _side.under(muted);
  late final BoxStyle ticked = _tick.under(
    BoxStyle(
      background: c.accent,
      color: c.onAccent,
      border: BoxLines.all(BoxLine(1, c.accent)),
    ),
  );
  late final BoxStyle unticked = _tick.under(
    BoxStyle(border: BoxLines.all(BoxLine(1, c.muted))),
  );

  late final BoxStyle before = _landing.under(
    BoxStyle(
      top: const Length.px(-1),
      border: BoxLines.only(top: BoxLine(2, c.ring)),
    ),
  );
  late final BoxStyle after = _landing.under(
    BoxStyle(
      bottom: const Length.px(-1),
      border: BoxLines.only(top: BoxLine(2, c.ring)),
    ),
  );
  late final BoxStyle target = BoxStyle(
    outline: BoxLine(1, c.ring),
    outlineGap: -1,
  );

  late final BoxStyle field = BoxStyle(
    grow: 1,
    basis: Length.zero,
    minWidth: Length.zero,
    height: const Length.max([Length.px(22), Length.rem(22 / 16)]),
    margin: const Insets.symmetric(vertical: Length.px(3)),
    padding: const Insets.symmetric(horizontal: Length.px(5)),
    corners: const BoxCorners.all(Length.px(3)),
    background: c.editor,
    color: c.ink,
    border: BoxLines.all(BoxLine(1, c.ring)),
    outline: BoxLine.none,
    // Safari zooms into a field with smaller letters.
    on: const [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(
          height: Length.max([Length.px(36), Length.rem(26 / 16)]),
          fontSize: Length.rem(1),
        ),
      ),
    ],
  );
}
