import 'dart:async';

import 'package:arcane_ui/src/area_layer.dart';
import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/caret_field.dart';
import 'package:arcane_ui/src/caret_text.dart';
import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';

/// Shows what is wrong with a part of a text, under a resting pointer and once
/// the caret was moved there. It goes away while the reader types.
mixin MarkReasons<W extends StatefulWidget> on State<W> {
  CaretControl get control;

  /// With places in the text on screen.
  List<CaretMark> get marks;

  int? _pointed, _reached;
  String? _text;
  Timer? _rest;

  /// Whether a letter is in [mark], or a caret at either end of it.
  static bool _holds(CaretMark mark, int offset, {required bool letter}) =>
      mark.holds(offset) &&
      (!letter || offset < mark.end || mark.start == mark.end);

  bool _any(int offset, {required bool letter}) =>
      marks.any((mark) => _holds(mark, offset, letter: letter));

  void pointAt(int? offset) {
    final int? at = offset != null && _any(offset, letter: true)
        ? offset
        : null;
    _rest?.cancel();
    if (at == null) {
      if (_pointed != null) setState(() => _pointed = null);
    } else if (_pointed != null) {
      setState(() => _pointed = at);
    } else {
      _rest = Timer(const Duration(milliseconds: 300), () {
        if (mounted) setState(() => _pointed = at);
      });
    }
  }

  void caretMoved(CaretText now) {
    final bool typed = _text != null && _text != now.text;
    _text = now.text;
    final int? at = typed || now.hasSelection || !_any(now.caret, letter: false)
        ? null
        : now.caret;
    if (at != _reached) setState(() => _reached = at);
  }

  /// Hides the reason at the caret, and returns whether there was one.
  bool hideReason() {
    if (_reached == null) return false;
    setState(() => _reached = null);
    return true;
  }

  void dropReasons() => _rest?.cancel();

  static const BoxStyle _box = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    rowGap: Length.px(4),
    maxWidth: Length.px(360),
    padding: Insets.symmetric(horizontal: Length.px(9), vertical: Length.px(6)),
    corners: BoxCorners.all(Length.px(4)),
    fontSize: Length.rem(12 / 16),
    leading: 1.35,
    wordBreaking: WordBreaking.anywhere,
  );
  static const BoxStyle _line = BoxStyle(
    display: BoxDisplay.flex,
    columnGap: Length.px(7),
  );
  static const BoxStyle _dot = BoxStyle(
    width: Length.px(7),
    height: Length.px(7),
    margin: Insets.only(top: Length.px(4.5)),
    corners: BoxCorners.round,
    shrink: 0,
  );

  Widget? reason(BuildContext context) {
    final bool letter = _pointed != null;
    final int? at = _pointed ?? _reached;
    if (at == null) return null;
    final Map<String, CaretMark> found = {
      for (final CaretMark mark in marks)
        if (_holds(mark, at, letter: letter)) mark.reason: mark,
    };
    if (found.isEmpty) return null;
    final int start = found.values.first.start;
    return AreaLayer(
      area: () => control.areaAt(start) ?? control.areaAt(at),
      position: FloatingPosition.topStart,
      passThrough: true,
      child: StyledBox(
        // The field itself reads it out.
        semantics: BoxSemantics.decoration,
        styles: [
          _box,
          FieldLook(WorkColors.of(context)).floating,
          FieldLook.appears,
        ],
        children: [
          for (final CaretMark mark in found.values)
            StyledBox(
              styles: const [_line],
              children: [
                StyledBox(
                  styles: [
                    _dot,
                    BoxStyle(background: mark.tone),
                  ],
                ),
                StyledBox.text(mark.reason),
              ],
            ),
        ],
      ),
    );
  }
}
