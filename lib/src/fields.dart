import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/indicators.dart';
import 'package:arcane_ui/src/otp.dart';
import 'package:arcane_ui/src/overlay.dart' show ArcaneDatePicker;
import 'package:arcane_ui/src/selection.dart';
import 'package:arcane_ui/src/structure.dart';
import 'package:arcane_ui/src/time.dart' show ArcaneTimePicker;
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

enum FieldLegendVariant { legend, label }

/// Place a legend first so the group has a name on both platforms.
class ArcaneFieldSet extends Widget {
  final List<Widget> children;
  final bool disabled;
  const ArcaneFieldSet({
    required this.children,
    this.disabled = false,
    super.key,
  });

  ArcaneFieldLegend? get legend =>
      children.whereType<ArcaneFieldLegend>().firstOrNull;
  Widget get content {
    final caption = legend;
    return ArcaneFieldGroup(
      children: [
        for (final child in children)
          if (!identical(child, caption)) child,
      ],
    );
  }
}

class ArcaneFieldLegend extends Widget {
  final String text;
  final FieldLegendVariant variant;
  const ArcaneFieldLegend(
    this.text, {
    this.variant = FieldLegendVariant.legend,
    super.key,
  });

  /// Studio names the group like a part of a form, the others like a label.
  ({double size, int weight}) lettering(ArcaneTheme theme) {
    final bool title = variant == FieldLegendVariant.legend;
    if (title && theme.controls.buttonStyle == ButtonStyleId.studio) {
      return (size: theme.headingSize, weight: 600);
    }
    return (
      size: title ? theme.bodySize * 1.125 : theme.bodySize,
      weight: theme.fieldFace(ButtonSize.md)?.formLabelWeight ?? 600,
    );
  }
}

class ArcaneFieldSeparator extends ArcaneSeparator {
  const ArcaneFieldSeparator({String? text, super.key}) : super(label: text);

  /// Neon sets the name of a group of fields like the text around it, and so
  /// does ShadCN in high contrast.
  @override
  TextStyle? labelStyle(ArcaneTheme theme) {
    final TextStyle? style = super.labelStyle(theme);
    return switch (theme.controls.buttonStyle) {
      ButtonStyleId.neon => style?.copyWith(
        fontSize: 16,
        color: Color(theme.colors.ink),
      ),
      ButtonStyleId.shadcn => style?.copyWith(
        fontSize:
            theme.bodySize *
            (theme.colors.roles == null ? 1 : FontSize.xs.scale),
      ),
      _ => style,
    };
  }

  /// Minimalism and Arcane set a line without a name in the muted ink.
  @override
  int ruleColor(ArcaneTheme theme) => switch (theme.controls.buttonStyle) {
    ButtonStyleId.minimalism ||
    ButtonStyleId.arcane when caption?.isEmpty ?? true => theme.colors.muted,
    _ => super.ruleColor(theme),
  };

  @override
  double labelGap(ArcaneTheme theme) =>
      theme.controls.buttonStyle == ButtonStyleId.shadcn
      ? 8
      : super.labelGap(theme);
}

enum FieldOrientation { vertical, horizontal, responsive }

class ArcaneFieldGroup extends StatelessWidget {
  final List<Widget> children;
  const ArcaneFieldGroup({required this.children, super.key});
  @override
  Widget build(BuildContext context) => Collection(children: children);
}

class ArcaneFieldContent extends StatelessWidget {
  final List<Widget> children;
  const ArcaneFieldContent({required this.children, super.key});
  @override
  Widget build(BuildContext context) => Collection(
    gap: 6,
    children: [
      for (final child in children)
        if (child is! ArcaneFieldError || child.hasContent) child,
    ],
  );
}

class ArcaneFieldLabel extends Widget {
  final String? text, forId;
  final Widget? child;
  final bool required;
  final List<Widget> trailing;
  const ArcaneFieldLabel(
    String this.text, {
    this.forId,
    this.required = false,
    this.trailing = const [],
    super.key,
  }) : child = null;
  const ArcaneFieldLabel.child(
    Widget this.child, {
    this.forId,
    this.required = false,
    this.trailing = const [],
    super.key,
  }) : text = null;
}

class ArcaneFieldDescription extends Widget {
  final String? text, id;
  final Widget? child;
  const ArcaneFieldDescription(String this.text, {this.id, super.key})
    : child = null;
  const ArcaneFieldDescription.child(Widget this.child, {this.id, super.key})
    : text = null;
}

class ArcaneFieldError extends Widget {
  final String? message, id;
  final List<String> errors;
  final Widget? child;
  const ArcaneFieldError(this.message, {this.id, super.key})
    : errors = const [],
      child = null;
  const ArcaneFieldError.list(this.errors, {this.id, super.key})
    : message = null,
      child = null;
  const ArcaneFieldError.child(Widget this.child, {this.id, super.key})
    : message = null,
      errors = const [];

  List<String> get messages => <String>{
    for (final value in [?message, ...errors])
      if (value.trim().isNotEmpty) value,
  }.toList(growable: false);
  bool get hasContent => child != null || messages.isNotEmpty;
}

/// One labelled control per field. Both adapters keep the same control mounted
/// as a responsive label moves between the top and the side.
class ArcaneFormField extends Widget {
  final List<Widget> children;
  final FieldOrientation orientation;
  final String? controlId;
  final bool invalid, disabled;
  final double? labelWidth;
  const ArcaneFormField({
    required this.children,
    this.orientation = FieldOrientation.vertical,
    this.controlId,
    this.invalid = false,
    this.disabled = false,
    this.labelWidth,
    super.key,
  }) : assert(labelWidth == null || labelWidth > 0);

  ArcaneFieldScope scope(String fallbackId) {
    // Only the field's own control can claim its ID and accessible name.
    // A group may contain many buttons or inputs with their own IDs.
    ({Widget widget, String? id})? findControl(List<Widget> items) {
      for (final item in items) {
        if (item is ArcaneFieldContent) {
          final nested = findControl(item.children);
          if (nested != null) return nested;
          continue;
        }
        if (item is Button) return (widget: item, id: item.id);
        if (ArcaneFieldScope._inputOf(item) case (:final String? id)) {
          return (widget: item, id: id);
        }
      }
      return null;
    }

    final control = findControl(children);
    final identifier = control?.id ?? controlId;
    final id = identifier ?? fallbackId;
    final ids = Map<Widget, String>.identity();
    final hints = <String>[];
    var descriptions = 0, errors = 0;
    void collect(List<Widget> items) {
      for (final item in items) {
        if (item is ArcaneFieldContent) {
          collect(item.children);
        } else if (item is ArcaneFieldDescription) {
          descriptions++;
          ids[item] =
              item.id ??
              (descriptions == 1
                  ? '$id-description'
                  : '$id-description-$descriptions');
          if (item.text != null) hints.add(item.text!);
        } else if (item is ArcaneFieldError && item.hasContent) {
          errors++;
          ids[item] =
              item.id ?? (errors == 1 ? '$id-error' : '$id-error-$errors');
          hints.addAll(item.messages);
        }
      }
    }

    collect(children);
    final label = children.whereType<ArcaneFieldLabel>().firstOrNull;
    // A mark without a label of its own stands beside its text.
    final Widget? mark =
        label == null && orientation == FieldOrientation.horizontal
        ? switch (control?.widget) {
            final Widget item
                when (item is ArcaneToggleSwitch ||
                        item is ArcaneCheckbox ||
                        item is Checkbox) &&
                    children.contains(item) =>
              item,
            _ => null,
          }
        : null;
    final Widget rest = ArcaneFieldContent(
      children: [
        for (final Widget item in children)
          if (!identical(item, label) && !identical(item, mark)) item,
      ],
    );
    final Widget content = mark != null && children.length > 1
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 12,
            children: identical(children.first, mark)
                ? [mark, Expanded(child: rest)]
                : [Expanded(child: rest), mark],
          )
        : mark ?? rest;
    return ArcaneFieldScope._(
      control: control?.widget,
      identifier: identifier,
      controlId: id,
      invalid: invalid || errors > 0,
      disabled: disabled,
      label: label,
      hint: hints.isEmpty ? null : hints.join('\n'),
      leads:
          mark != null &&
          children.length > 1 &&
          identical(children.first, mark),
      ids: ids,
      describedByIds: ids.values.toList(growable: false),
      child: FieldLayout(
        orientation,
        labelWidth,
        label,
        content,
        baseline: switch (control?.widget) {
          ArcaneToggleSwitch(:final String? label) ||
          ArcaneCheckbox(:final String? label) ||
          Checkbox(:final String? label) => label?.isNotEmpty ?? false,
          ArcaneCalendar() || ArcaneSlider() => false,
          _ => true,
        },
      ),
    );
  }
}

class ArcaneFieldScope extends InheritedWidget {
  final String controlId;
  final Widget? control;

  /// Only caller-supplied IDs are stable across native rebuilds.
  final String? identifier;

  bool get grouped =>
      control is ArcaneRadioGroup ||
      control is ArcaneToggleGroup ||
      control is ArcaneCalendar ||
      control is ArcaneSlider && (control as ArcaneSlider).isRange;

  String? get groupLabelId => grouped && label != null && label!.forId == null
      ? '$controlId-label'
      : null;

  /// Associate just the generated [primitive], or else all of [child], with
  /// its field. A trailing action or a button inside a group must keep its
  /// own identity.
  static Widget bind(
    BuildContext context,
    Widget owner,
    Widget child, {
    Widget? primitive,
  }) {
    final ArcaneFieldScope? scope = forControl(context, owner);
    return scope == null
        ? child
        : _FieldPrimitive(scope, primitive ?? child, child);
  }

  /// The id that a label leads to in an input, whose field has one if the
  /// record is there.
  static ({String? id})? _inputOf(Widget widget) => switch (widget) {
    ArcaneOtpInput() || DatePicker() => (id: null),
    ArcaneCombobox(triggerId: final String id) => (id: id),
    ArcaneCombobox(:final String? id) ||
    Selector(:final String? id) ||
    ArcaneSelectDialog(:final String? id) ||
    ArcaneDatePicker(:final String? id) ||
    ArcaneTimePicker(:final String? id) => (id: ChoiceTrigger.idFor(id)),
    ArcaneToggleSwitch(inputId: final String? id) ||
    ArcaneCheckbox(:final String? id) ||
    Checkbox(:final String? id) ||
    TextInput(:final String? id) ||
    ArcaneSelect(:final String? id) ||
    ArcaneRadioGroup(:final String? id) ||
    ArcaneCycleButton(:final String? id) ||
    ArcaneToggleButton(:final String? id) ||
    ArcaneToggleGroup(:final String? id) ||
    ArcaneCalendar(:final String? id) ||
    ArcaneSlider(:final String? id) => (id: id),
    _ => null,
  };

  static ArcaneFieldScope? forControl(BuildContext context, Widget widget) {
    final scope = maybeOf(context);
    if (scope == null) return null;
    if (identical(scope.control, widget)) return scope;
    if (scope._inRow) {
      final String? id = _inputOf(widget)?.id;
      if (id != null && id == scope.identifier) return scope;
    }
    if (widget is SliderTrack && identical(scope.control, widget.slider)) {
      return scope;
    }
    final target = context
        .dependOnInheritedWidgetOfExactType<_FieldPrimitive>();
    return identical(target?.scope, scope) &&
            identical(target?.primitive, widget)
        ? scope
        : null;
  }

  final bool invalid, disabled;
  final ArcaneFieldLabel? label;
  final String? hint;

  /// Whether the control is a bare mark with its title and note after it.
  final bool leads;
  final Map<Widget, String> _ids;
  final List<String> describedByIds;
  final bool _inRow;
  const ArcaneFieldScope._({
    required this.control,
    required this.identifier,
    required this.controlId,
    required this.invalid,
    required this.disabled,
    required this.label,
    required this.hint,
    required this.leads,
    required this._ids,
    required this.describedByIds,
    this._inRow = false,
    required super.child,
  });

  /// The scope of a row of settings. The input in [control] with the
  /// [controlId], which has its name from the row, belongs to it as to a form.
  /// The sentences that it has [said] stand below, by their ids.
  factory ArcaneFieldScope.row({
    required Widget control,
    required String? controlId,
    required String fallbackId,
    required Map<String, String> said,
    required bool invalid,
    required bool disabled,
  }) {
    final ({String? id})? input = _inputOf(control);
    final String? identifier = input?.id ?? controlId;
    return ArcaneFieldScope._(
      control: input == null ? null : control,
      identifier: identifier,
      controlId: identifier ?? fallbackId,
      invalid: invalid,
      disabled: disabled,
      label: null,
      hint: said.isEmpty ? null : said.values.join('\n'),
      leads: false,
      ids: const {},
      describedByIds: said.keys.toList(growable: false),
      inRow: true,
      child: control,
    );
  }
  static ArcaneFieldScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ArcaneFieldScope>();
  String? idOf(Widget message) => _ids[message];
  String? get describedBy =>
      describedByIds.isEmpty ? null : describedByIds.join(' ');
  @override
  bool updateShouldNotify(ArcaneFieldScope oldWidget) => oldWidget != this;
}

class _FieldPrimitive extends InheritedWidget {
  final ArcaneFieldScope scope;
  final Widget primitive;
  const _FieldPrimitive(this.scope, this.primitive, Widget child)
    : super(child: child);

  @override
  bool updateShouldNotify(_FieldPrimitive oldWidget) =>
      scope != oldWidget.scope || primitive != oldWidget.primitive;
}

class FieldLayout extends Widget {
  final FieldOrientation orientation;
  final double? labelWidth;
  final ArcaneFieldLabel? label;
  final Widget content;

  /// The label beside a control shares its first line of text. A mark, a
  /// month and a rail have no such line.
  final bool baseline;
  const FieldLayout(
    this.orientation,
    this.labelWidth,
    this.label,
    this.content, {
    required this.baseline,
  });
}
