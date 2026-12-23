import 'dart:math' as math;

import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/src/ascii_widgets.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/gestures.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Edit trigger mode for mutable text.
enum MutableTextTrigger { click, doubleClick, hover, always }

/// Input type for mutable text.
enum MutableTextInputType { text, multiline, number, email, url }

/// Display style when not editing.
enum MutableTextStyle { inline, subtle, underline, dashed, input }

class MutableText extends StatefulWidget {
  final String value;
  final void Function(String)? onChanged;
  final void Function()? onEditingComplete;
  final void Function()? onEditingStarted;
  final int maxLines;
  final int? minLines;
  final String? placeholder;
  final MutableTextTrigger trigger;
  final MutableTextInputType inputType;
  final MutableTextStyle variant;

  const MutableText(
    this.value, {
    this.onChanged,
    this.onEditingComplete,
    this.onEditingStarted,
    this.maxLines = 1,
    this.minLines,
    this.placeholder,
    this.trigger = MutableTextTrigger.click,
    this.inputType = MutableTextInputType.text,
    this.variant = MutableTextStyle.inline,
    super.key,
  });

  @override
  State<MutableText> createState() => _MutableTextState();
}

class _MutableTextState extends State<MutableText> {
  bool _editing = false;
  late String _value;

  @override
  void initState() {
    super.initState();
    _value = widget.value;
    _editing =
        widget.onChanged != null && widget.trigger == MutableTextTrigger.always;
  }

  @override
  void didUpdateWidget(covariant MutableText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onChanged == null) {
      _editing = false;
    } else if (widget.trigger == MutableTextTrigger.always &&
        (oldWidget.trigger != widget.trigger || oldWidget.onChanged == null)) {
      _editing = true;
    }
    if ((!_editing || widget.trigger == MutableTextTrigger.always) &&
        widget.value != oldWidget.value) {
      _value = widget.value;
    }
  }

  void _startEditing() {
    if (_editing || widget.onChanged == null) {
      return;
    }
    setState(() {
      _editing = true;
      _value = widget.value;
    });
    widget.onEditingStarted?.call();
  }

  void _finishEditing({bool save = false}) {
    if (!_editing) return;
    if (save) widget.onChanged?.call(_value);
    if (!mounted) return;
    setState(() {
      _editing = widget.trigger == MutableTextTrigger.always;
      if (!save) _value = widget.value;
    });
    widget.onEditingComplete?.call();
  }

  TextInputType get _textInputType => switch (widget.inputType) {
    MutableTextInputType.email => TextInputType.email,
    MutableTextInputType.number => TextInputType.number,
    MutableTextInputType.url => TextInputType.url,
    _ => TextInputType.text,
  };

  String get _hint => widget.placeholder ?? 'Edit text';

  Widget get _displayText => switch (widget.variant) {
    MutableTextStyle.subtle => Text.bodySmall(widget.value),
    MutableTextStyle.underline => Text(
      widget.value,
      decoration: TextDecoration.underline,
    ),
    MutableTextStyle.dashed => Text(
      widget.value,
      decoration: TextDecoration.underline,
      style: const TextStyle(decorationStyle: TextDecorationStyle.dashed),
    ),
    MutableTextStyle.input => _FieldText(widget.value, hint: _hint),
    _ => Text(widget.value),
  };

  @override
  Widget build(BuildContext context) {
    if (widget.onChanged == null) return _displayText;
    if (!_editing) {
      final display =
          widget.value.isEmpty && widget.variant != MutableTextStyle.input
          ? Text(_hint, muted: true)
          : _displayText;
      final trigger = OnGesture(
        type: widget.trigger == MutableTextTrigger.doubleClick
            ? GestureType.doublePress
            : GestureType.press,
        action: _startEditing,
        child: display,
      );
      return Row(
        spacing: 8,
        children: [
          Expanded(
            child: widget.trigger == MutableTextTrigger.hover
                ? OnHover(
                    action: (over) {
                      if (over) _startEditing();
                    },
                    child: trigger,
                  )
                : trigger,
          ),
          IconButton(
            icon: ArcaneIcon.pencil(),
            tooltip: 'Edit text',
            onPressed: _startEditing,
          ),
        ],
      );
    }
    final lines = widget.minLines != null && widget.minLines! > widget.maxLines
        ? widget.minLines!
        : widget.maxLines;
    final multiline =
        lines > 1 || widget.inputType == MutableTextInputType.multiline;
    return Row(
      spacing: 4,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: multiline
              ? TextArea(
                  value: _value,
                  rows: lines > 1 ? lines : 4,
                  label: 'Edit text',
                  autofocus: true,
                  placeholder: widget.placeholder,
                  onChanged: (text) => _value = text,
                )
              : TextInput(
                  value: _value,
                  label: 'Edit text',
                  type: _textInputType,
                  autofocus: true,
                  placeholder: widget.placeholder,
                  onChanged: (text) => _value = text,
                  onSubmitted: (value) {
                    _value = value;
                    _finishEditing(save: true);
                  },
                ),
        ),
        IconButton(
          icon: ArcaneIcon.check(),
          tooltip: 'Save text',
          onPressed: () => _finishEditing(save: true),
        ),
        IconButton(
          icon: ArcaneIcon.x(),
          tooltip: 'Cancel editing',
          onPressed: _finishEditing,
        ),
      ],
    );
  }
}

/// A value in the frame of a text field, before it is edited.
class _FieldText extends StatelessWidget {
  const _FieldText(this.value, {required this.hint});
  final String value, hint;

  @override
  Widget build(BuildContext context) {
    final ArcaneTheme theme = context.theme;
    final FieldFace? face = theme.fieldFace(ButtonSize.md);
    Text shown([TextStyle? style]) =>
        Text(value.isEmpty ? hint : value, muted: value.isEmpty, style: style);
    if (face != null && face.shadcn) {
      return LayoutBuilder(
        builder: (_, BoxConstraints bounds) => Card(
          padding: EdgeInsets.symmetric(
            horizontal: face.paddingX,
            vertical: bounds.touch ? 11 : 7,
          ),
          borderRadius: face.radius,
          borderColor: Color(face.border),
          fillWidth: true,
          child: shown(TextStyle(fontSize: face.fontSize, height: 20 / 14)),
        ),
      );
    }
    final EdgeInsets padding = face != null && face.studio
        ? EdgeInsets.symmetric(
            vertical: (face.height - 2 - Skin(theme).denseLine) / 2,
            horizontal: face.paddingX,
          )
        : const EdgeInsets.symmetric(vertical: 6, horizontal: 8);
    if (face != null && face.ascii) {
      return AsciiFrame(
        style: AsciiFrameStyle.field,
        horizontalPadding: face.paddingX,
        verticalPadding: face.paddingY,
        cornerColor: Color(theme.colors.muted),
        child: shown(),
      );
    }
    if (face != null && face.classic) {
      return beveled(
        face.palette,
        Bevel.well,
        padding: padding,
        child: shown(),
      );
    }
    final Widget text = Padding(padding: padding, child: shown());
    if (face == null || !face.ruled) {
      // The foot of a book field and the slab under a brutal one.
      final double drop = face == null
          ? 0
          : math.max(face.shadowOffset, face.baseRule - face.borderWidth);
      return Container(
        decoration: face != null && face.comic
            ? ComicDecoration(
                fill: face.fill,
                line: face.border,
                weight: face.borderWidth,
              )
            : BoxDecoration(
                color: face != null && (drop > 0 || face.studio)
                    ? Color(face.fill)
                    : null,
                border: Border.all(
                  color: Color(face?.border ?? theme.colors.muted),
                  width: face?.borderWidth ?? 1,
                ),
                borderRadius: Radius.sm,
                boxShadow: <BoxShadow>[
                  if (drop > 0)
                    BoxShadow(
                      color: Color(face!.border),
                      offsetX: face.shadowOffset,
                      offsetY: drop,
                    ),
                ],
              ),
        child: text,
      );
    }
    final Widget tick = Container(
      width: 1,
      height: face.tick - 1,
      color: Color(face.border),
    );
    return Collection(
      gap: 0,
      children: <Widget>[
        text,
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[tick, tick],
        ),
        Container(height: 1, color: Color(face.border)),
      ],
    );
  }
}
