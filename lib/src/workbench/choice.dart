import 'dart:async';

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';
import 'package:arcane_ui/src/workbench/page.dart';

/// One of the values in a [WorkChoice].
class WorkOption<T> {
  final T value;
  final String label;
  final IconData? icon;
  final bool disabled;

  /// Turns the option off and says why, in a hint that the pointer, the arrow
  /// keys and a screen reader reach.
  final String? disabledBecause;
  const WorkOption(
    this.value,
    this.label, {
    this.icon,
    this.disabled = false,
    this.disabledBecause,
  });

  bool get _isOff => disabled || disabledBecause != null;
}

enum _Form { wide, tight, select }

/// A few values side by side, one of which is chosen. The arrow keys choose
/// the next one.
///
/// Where the words do not fit it becomes a select. A few missing pixels come
/// out of the space around the words.
class WorkChoice<T> extends StatefulWidget {
  /// What a screen reader calls the choice, which is the name of the setting
  /// for one in a [WorkProperty].
  final String? label;
  final List<WorkOption<T>> options;

  /// Null while nothing is chosen.
  final T? value;
  final ValueChanged<T> onChanged;

  /// Shows only the icons, which every option needs then. Each has its label
  /// in a hint.
  final bool iconsOnly;
  final bool disabled;
  final String? id;
  const WorkChoice({
    this.label,
    required this.options,
    required this.value,
    required this.onChanged,
    this.iconsOnly = false,
    this.disabled = false,
    this.id,
    super.key,
  });

  @override
  State<WorkChoice<T>> createState() => _WorkChoiceState<T>();
}

class _WorkChoiceState<T> extends State<WorkChoice<T>> {
  late final String _made = freshId('choice');
  String get _id => widget.id ?? _made;
  String get _words => '$_id-words';
  final List<VoidCallback> _stops = [];
  Timer? _soon;

  _Form _form = _Form.wide;
  bool _looks = false;

  @override
  void dispose() => _stop();

  void _stop() {
    _soon?.cancel();
    _soon = null;
    for (final VoidCallback stop in _stops) {
      stop();
    }
    _stops.clear();
  }

  void _look(PageWindow window) {
    if (_looks || widget.iconsOnly) return;
    _looks = true;
    window.afterBuild(() {
      if (!mounted) return;
      _stop();
      _fit();
      _stops
        ..add(window.onSize(_id, _resized))
        ..add(window.onSize(_words, _resized));
    });
  }

  /// A browser complains about a box that changes while it reports the sizes.
  void _resized() => _soon ??= Timer(Duration.zero, () {
    _soon = null;
    _fit();
  });

  /// Both widths come from one moment, since a dialog may still be growing.
  void _fit() {
    if (!mounted) return;
    final PageWindow window = PageWindow.of(context);
    final double words = window.areaOf(_words)?.width ?? 0;
    final double room = window.areaOf(_id)?.width ?? 0;
    if (words == 0 || room == 0) return;
    // A finger needs the space around a short word.
    final double spare = window.hovers ? _spare * widget.options.length : 0;
    final double missing = words - room;
    final _Form form = missing <= .5
        ? _Form.wide
        : missing <= spare
        ? _Form.tight
        : _Form.select;
    if (form != _form) setState(() => _form = form);
  }

  void _choose(WorkOption<T> option) {
    if (option.value != widget.value) widget.onChanged(option.value);
  }

  bool _onKey(KeyPress press, int from) {
    if (press.control || press.alt || press.meta) return false;
    final bool mirrored = WorkReading.isRightToLeft(context);
    final int by = switch (press.key) {
      BoxKey.arrowDown => 1,
      BoxKey.arrowUp => -1,
      BoxKey.arrowRight => mirrored ? -1 : 1,
      BoxKey.arrowLeft => mirrored ? 1 : -1,
      _ => 0,
    };
    if (by == 0) return false;
    final int count = widget.options.length;
    for (int step = 1; step <= count; step++) {
      final int at = (from + by * step) % count;
      final WorkOption<T> option = widget.options[at];
      if (option.disabled) continue;
      if (!option._isOff) _choose(option);
      PageWindow.of(context).focus('$_id-$at');
      break;
    }
    return true;
  }

  static const double _air = 9;

  /// What an option can do without, on both sides.
  static const double _spare = (_air - 4) * 2;

  /// As wide as the options, so that the box sees when there is room.
  static const BoxStyle _box = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    width: Length.maxContent,
    minWidth: Length.zero,
    maxWidth: Length.full,
    overflowX: BoxOverflow.clip,
  );
  static const BoxStyle _row = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.stretch,
    width: Length.maxContent,
    shrink: 0,
    height: WorkSize.rowHeight,
    padding: Insets.all(Length.px(1)),
    columnGap: Length.px(1),
    corners: BoxCorners.all(Length.px(4)),
    on: [BoxOn(FieldStyles.touch, BoxStyle(height: FieldStyles.touchRow))],
  );
  static const BoxStyle _filling = BoxStyle(width: Length.full);

  /// Keeps the width of the options while they are not side by side.
  static const BoxStyle _measure = BoxStyle(
    display: BoxDisplay.flex,
    width: Length.maxContent,
    shrink: 0,
    height: Length.zero,
    padding: Insets.symmetric(horizontal: Length.px(2)),
    columnGap: Length.px(1),
    overflowX: BoxOverflow.clip,
    overflowY: BoxOverflow.clip,
    visible: false,
  );

  /// Reaches over the frame of the row for a finger.
  static const BoxStyle _option = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.stretch,
    height: Length.max([
      Length.px(WorkSize.row - 4),
      Length.rem((WorkSize.row - 4) / 16),
    ]),
    corners: BoxCorners.all(Length.px(3)),
    cursor: BoxCursor.pointer,
    outlineGap: -1,
    on: [
      BoxOn(
        FieldStyles.touch,
        BoxStyle(
          height: FieldStyles.touchRow,
          margin: Insets.symmetric(vertical: Length.px(-2)),
        ),
      ),
      BoxOn(BoxWhen.disabled, BoxStyle(opacity: .55, cursor: BoxCursor.normal)),
    ],
  );
  static const BoxStyle _face = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
    columnGap: Length.px(6),
    grow: 1,
    minWidth: Length.px(26),
    padding: Insets.symmetric(horizontal: Length.px(_air)),
    corners: BoxCorners.all(Length.px(3)),
    whiteSpace: WhiteSpace.nowrap,
    on: [
      BoxOn(
        FieldStyles.touch,
        BoxStyle(
          minWidth: Length.px(FieldStyles.touchHeight),
          margin: Insets.symmetric(vertical: Length.px(2)),
          fontSize: FieldStyles.touchText,
        ),
      ),
    ],
  );
  static const BoxStyle _airless = BoxStyle(padding: Insets.zero);
  static const BoxStyle _sharing = BoxStyle(grow: 1);

  /// The ground is gone there.
  static const BoxStyle _marked = BoxStyle(
    on: [BoxOn(BoxWhen.forcedColors, BoxStyle(outline: BoxLine(2, TextInk())))],
  );

  bool _iconOnly(WorkOption<T> option) =>
      widget.iconsOnly && option.icon != null;

  StyledBox _faceOf(
    WorkOption<T> option,
    List<BoxStyle> look, {
    bool tight = false,
  }) {
    final bool iconOnly = _iconOnly(option);
    return StyledBox(
      tag: BoxTag.span,
      styles: [_face, if (iconOnly || tight) _airless, ...look],
      children: [
        if (option.icon case final IconData icon)
          Icon.catalogue(icon, size: IconSize.sm),
        if (!iconOnly) TextRun(option.label),
      ],
    );
  }

  Widget _optionBox(FieldLook look, int index, int stop) {
    final WorkOption<T> option = widget.options[index];
    final bool chosen = option.value == widget.value;
    final bool iconOnly = _iconOnly(option);
    final String? reason = option.disabledBecause;
    final bool off = widget.disabled || option._isOff;
    final StyledBox box = StyledBox(
      id: '$_id-$index',
      tag: BoxTag.button,
      onTap: reason == null ? () => _choose(option) : null,
      onKey: (press) => _onKey(press, index),
      disabled: widget.disabled || option.disabled,
      tabIndex: index == stop ? 0 : -1,
      semantics: BoxSemantics(
        role: BoxRole.radio,
        checked: chosen,
        disabled: reason != null,
        label: iconOnly ? option.label : null,
      ),
      styles: [
        _option,
        if (_form == _Form.tight) _sharing,
        if (chosen) ...[look.optionRing, _marked],
      ],
      children: [
        _faceOf(option, [
          if (chosen) look.option else ...[look.muted, if (!off) look.hovered],
        ], tight: _form == _Form.tight),
      ],
    );
    final String? hint = switch ((iconOnly, reason)) {
      (true, final String reason) => '${option.label}: $reason',
      (true, null) => option.label,
      (false, _) => reason,
    };
    return hint == null ? box : ArcaneTooltip(text: hint, child: box);
  }

  Widget _select(String? label, FieldScope? scope, int chosen) {
    final List<WorkOption<T>> options = widget.options;
    return ArcaneSelect(
      ariaLabel: label,
      describedBy: scope?.describedBy,
      invalid: scope?.wrong ?? false,
      fullWidth: true,
      disabled: widget.disabled,
      value: chosen < 0 ? null : '$chosen',
      options: [
        for (final (int i, WorkOption<T> option) in options.indexed)
          ArcaneSelectOption(
            label: switch (option.disabledBecause) {
              null => option.label,
              final String reason => '${option.label}: $reason',
            },
            value: '$i',
            disabled: option._isOff,
          ),
      ],
      onChanged: (value) => _choose(options[int.parse(value)]),
    );
  }

  @override
  Widget build(BuildContext context) {
    _look(PageWindow.of(context));
    final FieldLook look = FieldLook(WorkColors.of(context));
    final FieldScope? scope = FieldScope.of(context);
    final String? label = widget.label ?? scope?.label;
    final List<WorkOption<T>> options = widget.options;
    final int chosen = options.indexWhere((one) => one.value == widget.value);
    final int stop = chosen >= 0 && !options[chosen]._isOff
        ? chosen
        : options.indexWhere((one) => !one._isOff);
    final bool wide = _form == _Form.wide;
    return StyledBox(
      id: _id,
      styles: const [_box],
      children: [
        if (!wide)
          StyledBox(
            id: _words,
            semantics: BoxSemantics.decoration,
            styles: const [_measure],
            children: [
              for (final WorkOption<T> option in options)
                _faceOf(option, const []),
            ],
          ),
        if (_form == _Form.select)
          _select(label, scope, chosen)
        else
          StyledBox(
            key: const ValueKey<String>('options'),
            id: wide ? _words : null,
            semantics: BoxSemantics(
              role: BoxRole.radioGroup,
              label: label,
              describedBy: scope?.describedBy,
              invalid: scope?.wrong ?? false,
            ),
            styles: [
              _row,
              if (!wide) _filling,
              look.frame(wrong: scope?.wrong ?? false),
            ],
            children: [
              for (int i = 0; i < options.length; i++)
                _optionBox(look, i, stop),
            ],
          ),
      ],
    );
  }
}
