import 'dart:math' as math;

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_draft.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';

/// Why what stands in a [WorkNumber] is no value.
enum WorkNumberFault {
  /// Nothing, where the value may not be missing.
  empty,

  /// Something else than a number.
  unreadable,

  /// A fraction, where only whole numbers count.
  fraction,

  /// Below the smallest value or above the largest one.
  range,
}

/// Says a [WorkNumberFault]. The ends are as the field writes them. For
/// [WorkNumberFault.range] only the one that was missed is there.
typedef WorkNumberWords = String Function(
  WorkNumberFault fault,
  String? min,
  String? max,
);

/// A field for a number. The arrow keys take a [step], and ten with Shift.
/// The wheel of a mouse never changes it.
///
/// A comma counts as the decimal point, so `1,5` is one and a half.
class WorkNumber extends StatefulWidget {
  /// Null means that nothing is set.
  final double? value;
  final ValueChanged<double?> onChanged;

  /// What a screen reader calls the field, which is the name of the setting
  /// for one in a [WorkProperty].
  final String? label;
  final String? id;
  final double? min, max;
  final double step;

  /// Takes no fractions.
  final bool whole;

  /// Whether an empty field is a mistake.
  final bool required;

  /// Stands at the start of the field, such as `X` for one of three. A screen
  /// reader hears the [label] instead.
  final String? letter;

  /// Stands at the end of the field, such as `px`.
  final String? unit;

  /// Shows while nothing is set, such as the default. The arrow keys start
  /// from it if it is a number.
  final String? placeholder;

  /// Reports each value while it is typed. Without it a value counts once the
  /// reader presses Enter or leaves the field.
  final bool live;

  /// Hears what is wrong with the text in the field, and null once it is a
  /// value again. Such a text goes away when the reader leaves the field, and
  /// Escape puts the last value back.
  final ValueChanged<String?>? onProblem;
  final WorkNumberWords words;

  /// Such as for `12 64 -8`, which fills three fields beside each other.
  final PasteHandler? onPaste;
  final bool disabled, readOnly, autofocus;

  /// The field takes the room it gets up to this width, and shares it with
  /// others in a row.
  final double width;
  const WorkNumber({
    required this.value,
    required this.onChanged,
    this.label,
    this.id,
    this.min,
    this.max,
    this.step = 1,
    this.whole = false,
    this.required = false,
    this.letter,
    this.unit,
    this.placeholder,
    this.live = true,
    this.onProblem,
    this.words = say,
    this.onPaste,
    this.disabled = false,
    this.readOnly = false,
    this.autofocus = false,
    this.width = 150,
    super.key,
  });

  static String say(WorkNumberFault fault, String? min, String? max) =>
      switch (fault) {
        WorkNumberFault.empty => 'Needs a number',
        WorkNumberFault.unreadable => 'Not a number',
        WorkNumberFault.fraction => 'Needs a whole number',
        WorkNumberFault.range => switch ((min, max)) {
          (final String min, null) => 'At least $min',
          (null, final String max) => 'At most $max',
          _ => 'Between $min and $max',
        },
      };

  /// Writes a number without an end of zeros.
  static String write(double value) =>
      value == value.truncateToDouble() && value.abs() < 1e15
      ? '${value.toInt()}'
      : '$value';

  static final RegExp _form = RegExp(
    r'^([+-]?)(\d*)(?:\.(\d*))?(?:[eE]([+-]?\d+))?$',
  );

  /// Reads what a reader has typed, or returns null if it is no number.
  static double? read(String text) {
    final RegExpMatch? parts = _form.firstMatch(
      text.trim().replaceAll(',', '.').replaceAll('\u2212', '-'),
    );
    if (parts == null) return null;
    final String before = parts[2]!, after = parts[3] ?? '';
    if (before.isEmpty && after.isEmpty) return null;
    final double value = double.parse(
      '${parts[1]}0$before.${after}0e${parts[4] ?? 0}',
    );
    return value.isFinite ? value : null;
  }

  @override
  State<WorkNumber> createState() => _WorkNumberState();
}

class _WorkNumberState extends State<WorkNumber>
    with FieldDraft<double, WorkNumber> {
  late final String _made = freshId('number');
  String get _id => widget.id ?? _made;

  @override
  double? get given => widget.value;
  @override
  String write(double value) => WorkNumber.write(value);
  @override
  ValueChanged<String?>? get onProblem => widget.onProblem;
  @override
  void send(double? value) => widget.onChanged(value);

  @override
  ({double? value, String? problem}) read(String text) {
    final double? value = WorkNumber.read(text);
    final double? min = widget.min, max = widget.max;
    final bool low = value != null && min != null && value < min;
    final bool high = value != null && max != null && value > max;
    final WorkNumberFault? fault = text.trim().isEmpty
        ? (widget.required ? .empty : null)
        : value == null
        ? .unreadable
        : low || high
        ? .range
        : widget.whole && value != value.truncateToDouble()
        ? .fraction
        : null;
    return (
      value: value,
      problem: fault == null
          ? null
          : widget.words(
              fault,
              min == null || high ? null : write(min),
              max == null || low ? null : write(max),
            ),
    );
  }

  @override
  void didUpdateWidget(WorkNumber oldWidget) => follow(oldWidget.value);

  static int _places(double value) {
    int places = 0;
    for (double rest = value.abs(); places < 9; places++, rest *= 10) {
      if ((rest - rest.roundToDouble()).abs() < 1e-7) break;
    }
    return places;
  }

  void _step(int steps) {
    final double from =
        WorkNumber.read(draft) ??
        WorkNumber.read(widget.placeholder ?? '') ??
        0;
    final double to =
        double.parse(
          (from + steps * widget.step).toStringAsFixed(
            widget.whole ? 0 : math.max(_places(from), _places(widget.step)),
          ),
        ).clamp(
          widget.min ?? double.negativeInfinity,
          widget.max ?? double.infinity,
        );
    type(write(to), live: widget.live);
  }

  bool _paste(String text) {
    if (!widget.onPaste!(text)) return false;
    restore();
    return true;
  }

  bool _onKey(KeyPress press) {
    if (press.control || press.alt || press.meta) return false;
    final int? steps = switch (press.key) {
      BoxKey.arrowUp => 1,
      BoxKey.arrowDown => -1,
      _ => null,
    };
    if (steps != null) {
      if (!widget.readOnly) _step(press.shift ? steps * 10 : steps);
      return true;
    }
    return switch (press.key) {
      BoxKey.enter => problem != null || finish(),
      BoxKey.escape => restore(),
      _ => false,
    };
  }

  static const BoxStyle _field = BoxStyle(
    padding: Insets.symmetric(horizontal: Length.px(7)),
    tabularFigures: true,
  );
  static const BoxStyle _frame = BoxStyle(
    width: Length.full,
    // Gives way beside other fields, and never in a column.
    shrink: 1,
    minHeight: Length.px(WorkSize.row),
    on: [
      BoxOn(
        FieldStyles.touch,
        BoxStyle(minHeight: Length.px(FieldStyles.touchHeight)),
      ),
    ],
  );
  static const BoxStyle _letter = BoxStyle(
    padding: Insets.only(start: Length.px(7), end: Length.zero),
  );
  static const BoxStyle _unit = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
    height: Length.full,
    padding: Insets.symmetric(horizontal: Length.px(7)),
    fontSize: Length.rem(12 / 16),
    cursor: BoxCursor.text,
    textPicking: TextPicking.none,
  );

  Widget _mark(FieldLook look, String text, {String? id, BoxStyle? place}) =>
      StyledBox(
        id: id,
        tag: BoxTag.span,
        semantics: id == null ? BoxSemantics.decoration : const BoxSemantics(),
        onTap: widget.disabled ? null : () => PageWindow.of(context).focus(_id),
        styles: [_unit, ?place, look.muted],
        children: [TextRun(text)],
      );

  @override
  Widget build(BuildContext context) {
    final FieldLook look = FieldLook(WorkColors.of(context));
    final String? unit = widget.unit;
    final double? value = WorkNumber.read(draft);
    final FieldScope? scope = FieldScope.of(context);
    final bool positive = (widget.min ?? -1) >= 0;
    final BoxRange? range = value == null
        ? null
        : BoxRange(
            value,
            min: widget.min,
            max: widget.max,
            text: unit == null ? null : '${write(value)} $unit',
          );
    final bool describes = unit != null && range == null;
    final bool wrong = problem != null || (scope?.wrong ?? false);
    return StyledBox(
      styles: [
        FieldStyles.frame,
        FieldStyles.row,
        _frame,
        BoxStyle(maxWidth: Length.px(widget.width)),
        look.frame(wrong: wrong),
        if (widget.disabled) FieldStyles.off,
      ],
      children: [
        if (widget.letter case final String letter)
          _mark(look, letter, place: _letter),
        StyledField(
          id: _id,
          value: draft,
          leftToRight: true,
          placeholder: widget.placeholder,
          keypad: !positive
              ? FieldKeypad.letters
              : widget.whole
              ? FieldKeypad.whole
              : FieldKeypad.decimal,
          autocomplete: 'off',
          spellcheck: false,
          autofocus: widget.autofocus,
          disabled: widget.disabled,
          readOnly: widget.readOnly,
          semantics: BoxSemantics(
            role: BoxRole.spinButton,
            label: widget.label ?? scope?.label,
            describedBy: idsOf([
              scope?.describedBy,
              if (describes) '$_id-unit',
            ]),
            invalid: wrong,
            range: range,
          ),
          onChanged: (text) => type(text, live: widget.live),
          onKey: _onKey,
          onPaste: widget.onPaste == null ? null : _paste,
          onFocus: focusChanged,
          styles: const [FieldStyles.line, _field],
          placeholderStyle: look.muted,
        ),
        if (unit != null) _mark(look, unit, id: describes ? '$_id-unit' : null),
      ],
    );
  }
}
