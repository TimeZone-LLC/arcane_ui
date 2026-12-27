import 'dart:math' as math;

import 'package:arcane_ui/src/area_layer.dart';
import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/color_picker.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_draft.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';
import 'package:meta/meta.dart';

/// A color to choose with one press.
class WorkSwatch {
  final Color color;

  /// What the reader knows it as, such as `Gold`.
  final String? name;
  const WorkSwatch(this.color, [this.name]);
}

/// The words of a [WorkColor].
class WorkColorWords {
  /// The button that opens the picker, and what the picker is.
  final String pick;
  final String area, hue, alpha, code, swatches;

  /// How the area and its two values are read out.
  final String Function(int saturation, int brightness) place;

  /// What is wrong with a text in the field. Colors with an [alpha] can have
  /// eight digits.
  final String Function({required bool alpha}) problem;
  const WorkColorWords({
    this.pick = 'Choose a color',
    this.area = 'Saturation and brightness',
    this.hue = 'Hue',
    this.alpha = 'Opacity',
    this.code = 'Color code',
    this.swatches = 'Colors',
    this.place = _place,
    this.problem = _problem,
  });
  static String _place(int saturation, int brightness) =>
      'Saturation $saturation%, brightness $brightness%';
  static String _problem({required bool alpha}) =>
      alpha ? 'Needs #RRGGBB or #AARRGGBB' : 'Needs #RRGGBB';
}

/// A field for a color as `#RRGGBB`, with a swatch that opens a picker.
///
/// With [alpha] it also takes `#AARRGGBB`, the order that Minecraft and
/// Android use. An opaque color is always written with six digits.
class WorkColor extends StatefulWidget {
  /// Null means that nothing is set.
  final Color? value;
  final ValueChanged<Color?> onChanged;

  /// Runs once a color stays, such as at the end of a drag. This is the moment
  /// for a step that the reader can undo.
  final VoidCallback? onSettled;

  /// What the color is of, such as `Glow`. One in a [WorkProperty] takes the
  /// name of the setting.
  final String? label;

  /// Of the field, so the name of a [WorkProperty] can lead to it.
  final String? id;

  /// Whether the color may let through what is behind it.
  final bool alpha;

  /// Whether an empty field is a mistake.
  final bool required;
  final List<WorkSwatch> swatches;

  /// Shows while nothing is set, such as the default. The picker starts at it
  /// if it is a color.
  final String? placeholder;

  /// Hears what is wrong with the text in the field, and null once it is a
  /// color again. Such a text goes away when the reader leaves the field.
  final ValueChanged<String?>? onProblem;
  final WorkColorWords words;
  final bool disabled;
  final double width;
  const WorkColor({
    required this.value,
    required this.onChanged,
    this.label,
    this.onSettled,
    this.id,
    this.alpha = false,
    this.required = false,
    this.swatches = const [],
    this.placeholder,
    this.onProblem,
    this.words = const WorkColorWords(),
    this.disabled = false,
    this.width = 150,
    super.key,
  });

  static final RegExp _form = RegExp(
    r'^#?([0-9a-f]{3}|[0-9a-f]{6}|[0-9a-f]{8})$',
    caseSensitive: false,
  );

  /// Reads `#RRGGBB`, `#AARRGGBB` and the short `#RGB`, also without the sign.
  static Color? read(String text) {
    String? digits = _form.firstMatch(text.trim())?[1];
    if (digits == null) return null;
    if (digits.length == 3) {
      digits = [for (final String one in digits.split('')) '$one$one'].join();
    }
    final int value = int.parse(digits, radix: 16);
    return Color(digits.length == 8 ? value : 0xff000000 | value);
  }

  /// Writes a color so that [read] knows it.
  static String write(Color color) {
    final String digits = color.value
        .toRadixString(16)
        .padLeft(8, '0')
        .toUpperCase();
    return '#${color.alpha == 0xff ? digits.substring(2) : digits}';
  }

  @override
  State<WorkColor> createState() => _WorkColorState();
}

class _WorkColorState extends State<WorkColor> {
  late final String _made = freshId('color');
  String get _swatch => '$_made-swatch';
  String get _picker => '$_made-picker';
  bool _open = false;
  VoidCallback? _stop;

  @override
  void dispose() => _stop?.call();

  void _show(bool open, {bool returns = false}) {
    if (!mounted || open == _open) return;
    setState(() => _open = open);
    final PageWindow window = PageWindow.of(context);
    _stop?.call();
    _stop = open
        ? window.onResize(() {
            if (mounted) setState(() {});
          })
        : null;
    if (open) {
      window.afterBuild(() => window.focus('$_picker-area', scrolls: false));
    } else if (returns) {
      window.focus(_swatch);
    }
  }

  static const BoxStyle _place = BoxStyle(
    minWidth: Length.zero,
    width: Length.full,
  );
  static const BoxStyle _button = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
    shrink: 0,
    width: Length.px(26),
    height: Length.full,
    corners: BoxCorners.all(Length.px(3)),
    cursor: BoxCursor.pointer,
    outlineGap: -1,
    on: [BoxOn(FieldStyles.touch, BoxStyle(width: Length.px(44)))],
  );
  static const BoxStyle _float = BoxStyle(
    corners: BoxCorners.all(Length.px(4)),
    padding: Insets.all(Length.px(10)),
    width: Length.px(240),
  );

  Widget _panel() => ColorPicker(
    id: _picker,
    value: widget.value,
    start: WorkColor.read(widget.placeholder ?? '') ?? const Color(0xffffffff),
    alpha: widget.alpha,
    swatches: widget.swatches,
    words: widget.words,
    onChanged: widget.onChanged,
    onSettled: widget.onSettled,
  );

  @override
  Widget build(BuildContext context) {
    final FieldLook look = FieldLook(WorkColors.of(context));
    final PageWindow window = PageWindow.of(context);
    final double wide = window.width;
    final bool sheet = wide > 0 && wide <= WorkSize.narrow;
    final FieldScope? scope = FieldScope.of(context);
    final String? label = widget.label ?? scope?.label;
    final String title = [?label, widget.words.pick].join(': ');
    return StyledBox(
      onTapOutside: _open && !sheet ? () => _show(false) : null,
      onFocus: _open && !sheet
          ? (inside) => inside ? null : _show(false)
          : null,
      onKey: _open && !sheet
          ? (press) {
              if (press.key != BoxKey.escape) return false;
              _show(false, returns: true);
              return true;
            }
          : null,
      styles: [
        _place,
        // The larger swatch and letters for a finger take more room.
        BoxStyle(
          maxWidth: Length.px(widget.width),
          on: [
            BoxOn(
              FieldStyles.touch,
              BoxStyle(maxWidth: Length.px(widget.width + 30)),
            ),
          ],
        ),
      ],
      children: [
        ColorField(
          id: widget.id,
          label: label ?? widget.words.code,
          describedBy: scope?.describedBy,
          wrong: scope?.wrong ?? false,
          value: widget.value,
          alpha: widget.alpha,
          required: widget.required,
          placeholder: widget.placeholder,
          words: widget.words,
          disabled: widget.disabled,
          onProblem: widget.onProblem,
          onChanged: widget.onChanged,
          onSettled: widget.onSettled,
          leading: StyledBox(
            id: _swatch,
            tag: BoxTag.button,
            onTap: () => _show(!_open, returns: true),
            disabled: widget.disabled,
            title: widget.words.pick,
            semantics: BoxSemantics(
              label: title,
              popup: BoxPopup.dialog,
              expanded: _open,
            ),
            styles: [_button, look.hovered],
            children: [ColorChip(widget.value)],
          ),
        ),
        if (_open && sheet)
          ArcaneSheet.bottom(
            isOpen: true,
            title: label ?? widget.words.pick,
            onClose: () => _show(false),
            child: StyledBox(styles: [look.letters], children: [_panel()]),
          )
        else if (_open)
          AreaLayer(
            area: () => window.areaOf(_swatch),
            child: StyledBox(
              semantics: BoxSemantics(role: BoxRole.dialog, label: title),
              styles: [_float, look.floating, FieldLook.appears],
              children: [_panel()],
            ),
          ),
      ],
    );
  }
}

/// The code of a color in a frame of its own.
class ColorField extends StatefulWidget {
  final Color? value;
  final ValueChanged<Color?> onChanged;
  final VoidCallback? onSettled;
  final String label;
  final String? id, describedBy;
  final bool alpha, required, disabled, wrong;
  final String? placeholder;
  final ValueChanged<String?>? onProblem;
  final WorkColorWords words;
  final Widget? leading;
  const ColorField({
    required this.value,
    required this.onChanged,
    required this.label,
    required this.alpha,
    required this.words,
    this.onSettled,
    this.id,
    this.describedBy,
    this.required = false,
    this.disabled = false,
    this.wrong = false,
    this.placeholder,
    this.onProblem,
    this.leading,
    super.key,
  });

  @override
  State<ColorField> createState() => _ColorFieldState();
}

class _ColorFieldState extends State<ColorField>
    with FieldDraft<Color, ColorField> {
  @override
  Color? get given => widget.value;
  @override
  String write(Color value) => WorkColor.write(value);
  @override
  ValueChanged<String?>? get onProblem => widget.onProblem;
  @override
  void send(Color? value) => widget.onChanged(value);

  @override
  ({Color? value, String? problem}) read(String text) {
    final Color? value = WorkColor.read(text);
    final bool right = text.trim().isEmpty
        ? !widget.required
        : value != null && (widget.alpha || value.alpha == 0xff);
    return (
      value: value,
      problem: right ? null : widget.words.problem(alpha: widget.alpha),
    );
  }

  @override
  void didUpdateWidget(ColorField oldWidget) => follow(oldWidget.value);

  /// A short code counts at the end only. Until then it may become a long one,
  /// and the color would jump with each digit.
  static bool _whole(String text) =>
      text.trim().isEmpty || text.trim().replaceFirst('#', '').length >= 6;

  void _settle() {
    if (finish()) widget.onSettled?.call();
  }

  bool _onKey(KeyPress press) {
    if (press.key == BoxKey.escape) return restore();
    if (press.key != BoxKey.enter) return false;
    if (problem == null) _settle();
    return true;
  }

  static const BoxStyle _code = BoxStyle(
    padding: Insets.symmetric(horizontal: Length.px(6)),
    tabularFigures: true,
  );

  @override
  Widget build(BuildContext context) {
    final FieldLook look = FieldLook(WorkColors.of(context));
    final bool wrong = problem != null || widget.wrong;
    return StyledBox(
      styles: [
        FieldStyles.frame,
        FieldStyles.row,
        look.frame(wrong: wrong),
        if (widget.disabled) FieldStyles.off,
      ],
      children: [
        ?widget.leading,
        StyledField(
          id: widget.id,
          value: draft,
          leftToRight: true,
          placeholder: widget.placeholder,
          autocomplete: 'off',
          spellcheck: false,
          disabled: widget.disabled,
          semantics: BoxSemantics(
            label: widget.label,
            describedBy: widget.describedBy,
            invalid: wrong,
          ),
          onChanged: (text) => type(text, live: _whole(text)),
          onKey: _onKey,
          onFocus: (focused) {
            if (focused) {
              focusChanged(true);
            } else {
              _settle();
            }
          },
          styles: const [FieldStyles.line, _code],
          placeholderStyle: look.muted,
        ),
      ],
    );
  }
}

/// A color as a hue, how much of it there is and how bright it is, which stay
/// where they are for a grey and for black.
@immutable
class HueColor {
  /// In degrees, and three shares of one.
  final double hue, saturation, brightness, alpha;
  const HueColor(this.hue, this.saturation, this.brightness, this.alpha);

  factory HueColor.of(Color color) {
    final int most = math.max(color.red, math.max(color.green, color.blue));
    final int least = math.min(color.red, math.min(color.green, color.blue));
    final int span = most - least;
    final double sixth = span == 0
        ? 0
        : most == color.red
        ? (color.green - color.blue) / span % 6
        : most == color.green
        ? (color.blue - color.red) / span + 2
        : (color.red - color.green) / span + 4;
    return HueColor(
      sixth * 60,
      most == 0 ? 0 : span / most,
      most / 255,
      color.alpha / 255,
    );
  }

  Color get color {
    int channel(int offset) {
      final double at = (offset + hue / 60) % 6;
      final double share = math.max(0, math.min(1, math.min(at, 4 - at)));
      return (255 * brightness * (1 - saturation * share)).round();
    }

    return Color.fromARGB(
      (alpha * 255).round(),
      channel(5),
      channel(3),
      channel(1),
    );
  }

  /// The [other] color, with what a grey or black does not say of itself
  /// taken from here.
  HueColor becomes(Color other) {
    final HueColor next = HueColor.of(other);
    final bool black = next.brightness == 0;
    return HueColor(
      black || next.saturation == 0 ? hue : next.hue,
      black ? saturation : next.saturation,
      next.brightness,
      next.alpha,
    );
  }

  HueColor copyWith({
    double? hue,
    double? saturation,
    double? brightness,
    double? alpha,
  }) => HueColor(
    hue ?? this.hue,
    saturation ?? this.saturation,
    brightness ?? this.brightness,
    alpha ?? this.alpha,
  );
}
