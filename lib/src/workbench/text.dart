import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/caret_field.dart';
import 'package:arcane_ui/src/caret_text.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';
import 'package:arcane_ui/src/workbench/reason.dart';

/// A field for text with places, tags or ids in it, which it can color, mark
/// and complete. It is as high as a row and grows with its lines.
///
/// Put it into a [WorkSuggest] for a list of what fits at the caret.
class WorkText extends StatefulWidget {
  final String value;
  final ValueChanged<String> onChanged;

  /// Reaches the caret from outside, such as for a button that inserts a tag.
  final CaretControl? control;

  /// What a screen reader calls the field, which is the name of the setting
  /// for one in a [WorkProperty].
  final String? label;
  final String? id, placeholder;

  /// With more than one the text can have line breaks, and the field grows to
  /// this many lines before it scrolls.
  final int maxLines;

  /// See [CaretField.inks], [CaretField.lineInks] and [CaretField.marks].
  final List<CaretInk> inks;
  final List<CaretInk> Function(int line, String text)? lineInks;
  final List<CaretMark> marks;

  /// For ids and other code, in the letters of code and always from the left.
  final bool code;

  /// The side from which a text that is no [code] is read, such as
  /// [BoxReading.ofText] for a name of any language. Null follows the page.
  final BoxReading? reading;

  /// Has no frame until somebody points at it or writes in it, for a text that
  /// is a line of the page.
  final bool flat;
  final bool disabled, readOnly, autofocus;
  final void Function(CaretText value, BoxArea? area)? onCaret;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<bool>? onFocus;

  /// Comes before the field, such as from a [WorkSuggest].
  final KeyHandler? onKey;
  final BoxSemantics semantics;
  const WorkText({
    required this.value,
    required this.onChanged,
    this.control,
    this.label,
    this.id,
    this.placeholder,
    this.maxLines = 1,
    this.inks = const [],
    this.lineInks,
    this.marks = const [],
    this.code = false,
    this.reading,
    this.flat = false,
    this.disabled = false,
    this.readOnly = false,
    this.autofocus = false,
    this.onCaret,
    this.onSubmitted,
    this.onFocus,
    this.onKey,
    this.semantics = const BoxSemantics(),
    super.key,
  });

  @override
  State<WorkText> createState() => _WorkTextState();
}

class _WorkTextState extends State<WorkText> with MarkReasons<WorkText> {
  final CaretControl _own = CaretControl();
  @override
  CaretControl get control => widget.control ?? _own;
  @override
  List<CaretMark> get marks => widget.marks;

  @override
  void dispose() => dropReasons();

  bool _onKey(KeyPress press) {
    if (widget.onKey?.call(press) ?? false) return true;
    return press.key == BoxKey.escape && hideReason();
  }

  static const BoxStyle _box = BoxStyle(
    minWidth: Length.zero,
    minHeight: Length.px(WorkSize.row),
    leading: 18 / 13,
    padding: Insets.symmetric(horizontal: Length.px(7), vertical: Length.px(4)),
    on: [
      BoxOn(
        FieldStyles.touch,
        BoxStyle(
          minHeight: Length.px(FieldStyles.touchHeight),
          fontSize: FieldStyles.touchText,
          padding: Insets.symmetric(vertical: Length.px(10)),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final FieldLook look = FieldLook(WorkColors.of(context));
    final FieldScope? scope = FieldScope.of(context);
    final bool several = widget.maxLines > 1;
    final bool wrong = scope?.wrong ?? false;
    return StyledBox(
      styles: const [_place],
      children: [
        CaretField(
          control: control,
          text: widget.value,
          multiline: several,
          maxLines: several ? widget.maxLines : null,
          reading: widget.code ? BoxReading.leftToRight : widget.reading,
          placeholder: widget.placeholder,
          placeholderStyle: look.muted,
          id: widget.id,
          semantics: saying(
            widget.semantics,
            label: widget.label ?? scope?.label,
            describedBy: scope?.describedBy,
            invalid:
                wrong ||
                widget.marks.any((mark) => mark.tone == look.c.problem),
          ),
          inks: widget.inks,
          lineInks: widget.lineInks,
          marks: widget.marks,
          disabled: widget.disabled,
          readOnly: widget.readOnly,
          autofocus: widget.autofocus,
          onChanged: (now) => widget.onChanged(now.text),
          onCaret: (now, area) {
            caretMoved(now);
            widget.onCaret?.call(now, area);
          },
          onPoint: widget.marks.isEmpty ? null : (at, _) => pointAt(at),
          onSubmitted: widget.onSubmitted,
          onFocus: (on) {
            if (!on) hideReason();
            widget.onFocus?.call(on);
          },
          onKey: _onKey,
          styles: [
            FieldStyles.frame,
            _box,
            if (widget.code) look.code,
            widget.flat && !wrong ? look.flat : look.frame(wrong: wrong),
            if (widget.disabled) FieldStyles.off,
          ],
        ),
        ?reason(context),
      ],
    );
  }

  static const BoxStyle _place = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    minWidth: Length.zero,
  );
}
