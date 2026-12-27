import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';

int _made = 0;

/// A name on the page for a field that got none.
String freshId(String kind) => 'work-$kind-${_made++}';

/// The box that the fields of a workbench share.
abstract final class FieldStyles {
  /// Fingers need more room, and Safari zooms into a field with letters of
  /// less than 16 pixels.
  static const BoxWhen touch = BoxWhen.coarsePointer;
  static const double touchHeight = 44;
  static const Length touchRow = Length.max([
    Length.px(touchHeight),
    Length.rem(WorkSize.row / 16),
  ]);

  /// Buttons and choices take it as well, as they stand beside fields.
  static const Length touchText = Length.rem(1);
  static const BoxStyle touchLetters = BoxStyle(
    on: [BoxOn(touch, BoxStyle(fontSize: touchText))],
  );

  static const BoxStyle frame = BoxStyle(
    corners: BoxCorners.all(Length.px(4)),
    minWidth: Length.zero,
    outline: BoxLine.none,
  );
  static const BoxStyle row = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    height: WorkSize.rowHeight,
    shrink: 0,
    on: [BoxOn(touch, BoxStyle(height: touchRow))],
  );

  /// A field for a line of text in a [row], whose [frame] shows the focus. For
  /// a finger it reaches over the frame.
  static const BoxStyle line = BoxStyle(
    grow: 1,
    basis: Length.zero,
    minWidth: Length.zero,
    height: Length.full,
    outline: BoxLine.none,
    on: [
      BoxOn(BoxWhen.focused, BoxStyle(outline: BoxLine.none)),
      BoxOn(
        touch,
        BoxStyle(
          height: touchRow,
          margin: Insets.symmetric(vertical: Length.px(-1)),
          fontSize: touchText,
        ),
      ),
    ],
  );
  static const BoxStyle off = BoxStyle(opacity: .55);
}

/// The styles of fields in one set of colors. They are made once, since a host
/// writes a rule for every new style object.
class FieldLook {
  final WorkColors c;
  FieldLook._(this.c);

  static final Expando<FieldLook> _known = Expando<FieldLook>();
  factory FieldLook(WorkColors c) => _known[c] ??= FieldLook._(c);

  /// The colors of a [FieldStyles.frame], whose line shows the focus or a
  /// mistake in it.
  BoxStyle frame({bool wrong = false}) => wrong ? _wrong : _right;
  late final BoxStyle _right = _frame(
    Color(c.theme.colors.roles!.input),
    c.ring,
  );
  late final BoxStyle _wrong = _frame(c.problem, c.problem);
  BoxStyle _frame(Color resting, Color focused) => BoxStyle(
    background: c.editor,
    border: BoxLines.all(BoxLine(1, resting)),
    on: [
      BoxOn(
        BoxWhen.focusWithin,
        BoxStyle(border: BoxLines.all(BoxLine(1, focused))),
      ),
      // Forced colors make both lines the same.
      BoxOn(
        const BoxWhen.all([BoxWhen.focusWithin, BoxWhen.forcedColors]),
        BoxStyle(outline: BoxLine(1, c.ring)),
      ),
    ],
  );

  /// A field without a frame until it is used.
  late final BoxStyle flat = BoxStyle(
    border: const BoxLines.all(BoxLine(1, Color(0x00000000))),
    on: [
      BoxOn(BoxWhen.hovered, BoxStyle(background: c.hover)),
      BoxOn(
        BoxWhen.focusWithin,
        BoxStyle(
          background: c.editor,
          border: BoxLines.all(BoxLine(1, c.ring)),
        ),
      ),
      // Forced colors draw the line at all times.
      BoxOn(
        const BoxWhen.all([BoxWhen.focusWithin, BoxWhen.forcedColors]),
        BoxStyle(outline: BoxLine(1, c.ring)),
      ),
    ],
  );

  /// The letters of a page. A sheet of a phone app lies outside of the page and
  /// takes nothing from it.
  late final BoxStyle letters = BoxStyle(
    color: c.ink,
    fonts: [c.theme.typefaces.sans, 'system-ui', 'sans-serif'],
    fontSize: Length.rem(c.theme.bodySize / 16),
    leading: 1.25,
  );

  late final BoxStyle muted = BoxStyle(color: c.muted);

  /// The letters of code.
  late final BoxStyle code = BoxStyle(
    fonts: [c.theme.typefaces.mono, 'ui-monospace', 'Menlo', 'monospace'],
    fontSize: const Length.rem(12.5 / 16),
    on: FieldStyles.touchLetters.on,
  );

  late final BoxStyle codeGround = BoxStyle(background: c.inset);

  /// The focus in a field that fills a part of the page to its edges.
  late final BoxStyle edge = BoxStyle(border: BoxLines.all(BoxLine(1, c.ring)));

  /// A tool or an option under the pointer.
  late final BoxStyle hovered = BoxStyle(
    on: [BoxOn(BoxWhen.hovered, BoxStyle(background: c.hover, color: c.ink))],
  );

  late final BoxStyle chosen = BoxStyle(background: c.selected, color: c.ink);

  /// The chosen one of a few options side by side, filled as in a
  /// [ToggleSwitch] of the theme.
  late final BoxStyle option = BoxStyle(
    background: c.accent,
    color: c.onAccent,
  );

  /// The focus on it. The ring of the page would vanish on that fill.
  late final BoxStyle optionRing = BoxStyle(
    on: [
      BoxOn(
        BoxWhen.focused,
        BoxStyle(outline: BoxLine(2, c.onAccent), outlineGap: -4),
      ),
    ],
  );

  late final BoxStyle picked = BoxStyle(
    border: BoxLines.all(BoxLine(1, c.ink)),
  );

  /// How a box at a field appears. A host does the same with a menu.
  static const BoxStyle appears = BoxStyle(
    animation: BoxAnimation(
      [BoxFrame(0, BoxStyle(opacity: 0)), BoxFrame(1, BoxStyle(opacity: 1))],
      duration: WorkMotion.quick,
      curve: WorkMotion.curve,
    ),
    on: [BoxOn(BoxWhen.reducedMotion, BoxStyle(animation: BoxAnimation.none))],
  );

  /// A box that floats over the page.
  late final BoxStyle floating = BoxStyle(
    background: c.panel,
    color: c.ink,
    border: BoxLines.all(BoxLine(1, c.border)),
  );
}

/// What a field says of itself, with what a list at the field adds.
BoxSemantics saying(
  BoxSemantics base, {
  String? label,
  String? describedBy,
  bool invalid = false,
}) => BoxSemantics(
  role: base.role,
  label: base.label ?? label,
  labelledBy: base.labelledBy,
  describedBy: idsOf([base.describedBy, describedBy]),
  controls: base.controls,
  activeChild: base.activeChild,
  roleDescription: base.roleDescription,
  expanded: base.expanded,
  popup: base.popup,
  range: base.range,
  axis: base.axis,
  busy: base.busy,
  invalid: base.invalid || invalid,
  disabled: base.disabled,
);
