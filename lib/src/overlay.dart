import 'package:arcane_ui/calendar_face.dart' show CalendarPopup;
import 'package:arcane_ui/src/components.dart';
import 'package:arcane_ui/src/fields.dart'
    show ArcaneFieldError, ArcaneFieldScope;
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/panel_extent.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/selection.dart'
    show ChoiceTrigger, PickerControl, PickerFace, PickerKind;
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

export 'package:arcane_ui/src/panel_extent.dart';

enum PanelPlacement {
  center,
  bottom,
  right,
  top,
  left,
  start,
  end;

  bool get side => switch (this) {
    left || right || start || end => true,
    _ => false,
  };
}

/// Start and end follow text direction. Left and right stay on a fixed edge.
enum SheetPosition { bottom, top, end, start, left, right }

enum DrawerPosition { left, right, top, bottom }

enum SheetSize {
  auto(null, null),
  sm(320, .3),
  md(440, .5),
  lg(600, .7),
  xl(800, .9),
  full(double.infinity, 1);

  final double? sideWidth, heightFraction;
  const SheetSize(this.sideWidth, this.heightFraction);
}

enum DrawerSize {
  sm(320, .3),
  md(400, .5),
  lg(540, .7),
  xl(720, .9),
  full(double.infinity, 1);

  final double sideWidth, heightFraction;
  const DrawerSize(this.sideWidth, this.heightFraction);
}

class Panel extends Widget {
  final bool isOpen, barrierDismissible;
  final String? id;
  final bool escapeCloses, focusTrap, restoreFocus, alert;
  final Widget content;
  final bool showBackdrop, showDragHandle;
  final PanelExtent? width, height;
  final String label;
  final PanelPlacement placement;
  final VoidCallback? onClose;
  final double maxWidth;
  final bool? animate;

  /// See [ArcaneDialog.nearTop] and [ArcaneDialog.fillsPhone].
  final bool nearTop, fillsPhone;

  /// What closes it by a press beside it is called.
  final String closeLabel;
  MotionTiming entrance(ArcaneTheme theme) {
    if (!(animate ?? (theme.motion != null))) return MotionTiming.none;
    final timings = theme.transitions;
    return placement == PanelPlacement.center ? timings.slow : timings.slower;
  }

  const Panel({
    this.animate,
    required this.content,
    this.showBackdrop = true,
    this.showDragHandle = false,
    this.width,
    this.height,
    required this.placement,
    required this.label,
    required this.isOpen,
    required this.onClose,
    this.id,
    this.escapeCloses = true,
    this.focusTrap = true,
    this.restoreFocus = true,
    this.alert = false,
    this.barrierDismissible = true,
    this.maxWidth = 500,
    this.nearTop = false,
    this.fillsPhone = false,
    this.closeLabel = 'Close',
    super.key,
  });
}

class ArcaneDialog extends StatelessWidget {
  final bool isOpen, showCloseButton, barrierDismissible;

  /// Override dismissal in a window title bar independently of the fallback
  /// footer action. A prompt can already have a Cancel action in its footer.
  final bool? showTitleCloseButton;
  final String? title, id;

  /// The name of the button that closes the dialog.
  final String closeLabel;
  final bool escapeCloses, focusTrap, restoreFocus, alert;
  final Widget? child;
  final List<Widget>? children, actions;
  final VoidCallback? onClose;
  final double maxWidth;
  final bool? animate;

  /// Keeps the upper edge in one place near the top of the window, where the
  /// contents grow and shrink, such as the results of a search.
  final bool nearTop;

  /// Takes the whole window while that is no wider than [phoneWidth].
  final bool fillsPhone;
  static const double phoneWidth = 600;

  /// The room above a dialog that stands [nearTop]: this part of the window,
  /// and at most this many pixels.
  static const (double part, double most) topRoom = (.12, 96);
  const ArcaneDialog({
    this.animate,
    this.isOpen = false,
    this.title,
    this.child,
    this.children,
    this.actions,
    this.onClose,
    this.showCloseButton = true,
    this.showTitleCloseButton,
    this.closeLabel = 'Close',
    this.maxWidth = 500,
    this.nearTop = false,
    this.fillsPhone = false,
    this.id,
    this.escapeCloses = true,
    this.focusTrap = true,
    this.restoreFocus = true,
    this.alert = false,
    this.barrierDismissible = true,
    super.key,
  }) : assert(child == null || children == null);
  PanelPlacement get placement => PanelPlacement.center;
  String get defaultLabel => 'Dialog';
  bool get showBackdrop => true;
  bool get showDragHandle => false;
  PanelExtent? get panelWidth => null;
  PanelExtent? get panelHeight => null;

  /// The width this theme gives the panel, and the most it may take.
  (PanelExtent?, double) span(ArcaneTheme theme) => (panelWidth, maxWidth);
  Widget? get heading => title == null ? null : Text(title!, heading: true);

  /// Whether one of the actions destroys something.
  bool get destructive =>
      actions?.whereType<Button>().any(
        (Button action) => action.variant == ButtonVariant.destructive,
      ) ??
      false;

  /// Whether the title bar closes the panel. Every window of Windows 95 has a
  /// close button when Escape closes it.
  bool closesFromTitle(ArcaneTheme theme) =>
      onClose != null &&
      (showTitleCloseButton ??
          (showCloseButton ||
              escapeCloses && Skin.covers(theme) && Skin(theme).classic));

  @override
  Widget build(BuildContext context) {
    // The web compiler refuses this record as a pattern in an app without
    // sheets.
    final (PanelExtent?, double) size = span(context.theme);
    return Panel(
      animate: animate,
      id: id,
      escapeCloses: escapeCloses,
      focusTrap: focusTrap,
      restoreFocus: restoreFocus,
      alert: alert,
      isOpen: isOpen,
      placement: placement,
      nearTop: nearTop,
      fillsPhone: fillsPhone,
      closeLabel: closeLabel,
      showBackdrop: showBackdrop,
      showDragHandle: showDragHandle && !placement.side,
      width: size.$1,
      height: panelHeight,
      label: title ?? defaultLabel,
      onClose: onClose,
      barrierDismissible: barrierDismissible,
      maxWidth: size.$2,
      content: buildContent(),
    );
  }

  Widget buildContent() => Collection(
    children: [
      ?heading,
      ?child,
      ...?children,
      if (actions != null || showCloseButton)
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ...?actions,
            if (showCloseButton)
              Button.outline(label: closeLabel, onPressed: onClose),
          ],
        ),
    ],
  );
}

abstract class _EdgePanel extends ArcaneDialog {
  final Widget? header, footer;
  @override
  final bool showBackdrop;
  const _EdgePanel({
    required super.isOpen,
    required Widget super.child,
    super.id,
    super.title,
    super.onClose,
    super.showCloseButton,
    super.closeLabel,
    super.maxWidth = double.infinity,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    this.header,
    this.footer,
    this.showBackdrop = true,
    bool closeOnBackdropClick = true,
    super.key,
  }) : super(barrierDismissible: closeOnBackdropClick);

  bool get closeOnBackdropClick => barrierDismissible;
  String? get description => null;

  /// Whether the app asked for a width or for the whole window.
  bool get sized;

  /// ShadCN keeps a strip of the page beside a side panel, and gives a sheet
  /// the width of a dialog.
  @override
  (PanelExtent?, double) span(ArcaneTheme theme) {
    final (PanelExtent?, double) size = super.span(theme);
    if (sized ||
        size.$2.isFinite ||
        theme.controls.buttonStyle != ButtonStyleId.shadcn) {
      return size;
    }
    return placement.side
        ? (
            PanelExtent.least([size.$1!, const PanelExtent.fraction(.8)]),
            size.$2,
          )
        : (size.$1, 512);
  }

  @override
  Widget buildContent() => Collection(
    children: [
      ?header,
      if (description != null) Text(description!),
      super.buildContent(),
      ?footer,
    ],
  );
}

class ArcaneSheet extends _EdgePanel {
  final SheetPosition position;
  final SheetSize size;
  final Widget? titleTrailing;
  @override
  final String? description;
  @override
  final bool showDragHandle;

  const ArcaneSheet({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.position = SheetPosition.bottom,
    this.size = SheetSize.auto,
    super.title,
    this.description,
    this.titleTrailing,
    super.maxWidth = double.infinity,
    this.showDragHandle = true,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.closeLabel,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  });

  const ArcaneSheet.bottom({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = SheetSize.auto,
    super.title,
    this.description,
    this.titleTrailing,
    super.maxWidth = double.infinity,
    this.showDragHandle = true,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = false,
    super.closeLabel,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = SheetPosition.bottom;

  const ArcaneSheet.top({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = SheetSize.auto,
    super.title,
    this.description,
    this.titleTrailing,
    super.maxWidth = double.infinity,
    this.showDragHandle = false,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.closeLabel,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = SheetPosition.top;

  const ArcaneSheet.end({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = SheetSize.md,
    super.title,
    this.description,
    this.titleTrailing,
    super.maxWidth = double.infinity,
    this.showDragHandle = false,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.closeLabel,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = SheetPosition.end;

  @override
  PanelPlacement get placement => PanelPlacement.values.byName(position.name);
  @override
  String get defaultLabel => 'Sheet';
  @override
  bool get sized => size == SheetSize.full;
  @override
  PanelExtent? get panelWidth =>
      placement.side ? PanelExtent.pixels(size.sideWidth ?? 500) : null;
  @override
  PanelExtent? get panelHeight => placement.side
      ? const PanelExtent.fraction(1)
      : size.heightFraction == null
      ? null
      : PanelExtent.fraction(size.heightFraction!);
  @override
  Widget? get heading {
    final label = super.heading;
    if (titleTrailing == null) return label;
    if (label == null) return titleTrailing;
    return Row(
      spacing: 8,
      children: [
        Expanded(child: label),
        titleTrailing!,
      ],
    );
  }
}

class ArcaneDrawer extends _EdgePanel {
  final DrawerPosition position;
  final DrawerSize size;
  final String? width, height;

  const ArcaneDrawer({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.position = DrawerPosition.right,
    this.size = DrawerSize.md,
    this.width,
    this.height,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.closeLabel,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  });

  const ArcaneDrawer.right({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = DrawerSize.md,
    this.width,
    this.height,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.closeLabel,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = DrawerPosition.right;

  const ArcaneDrawer.left({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = DrawerSize.md,
    this.width,
    this.height,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = true,
    super.closeLabel,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = DrawerPosition.left;

  const ArcaneDrawer.bottom({
    required super.isOpen,
    required super.child,
    super.id,
    super.onClose,
    this.size = DrawerSize.md,
    this.width,
    this.height,
    super.header,
    super.footer,
    super.showBackdrop,
    super.closeOnBackdropClick,
    super.showCloseButton = false,
    super.closeLabel,
    super.escapeCloses,
    super.focusTrap,
    super.restoreFocus,
    super.key,
  }) : position = DrawerPosition.bottom;

  @override
  PanelPlacement get placement => PanelPlacement.values.byName(position.name);
  @override
  String get defaultLabel => 'Drawer';
  @override
  bool get sized => width != null || size == DrawerSize.full;
  @override
  PanelExtent get panelWidth =>
      PanelExtent.parse(width) ??
      (placement.side
          ? PanelExtent.pixels(size.sideWidth)
          : const PanelExtent.fraction(1));
  @override
  PanelExtent get panelHeight =>
      PanelExtent.parse(height) ??
      PanelExtent.fraction(placement.side ? 1 : size.heightFraction);
}

enum DatePickerSize { sm, md, lg }

class ArcaneDatePicker extends StatefulWidget {
  final CalendarMode mode;
  final DatePickerSize size;
  final DateRange? rangeValue;
  final ValueChanged<DateRange?>? onRangeChanged;
  final DateTime? value, minDate, maxDate;
  final String? label, placeholder, error;
  final String Function(DateTime)? formatDate;
  final bool Function(DateTime)? disabledDates;
  final bool disabled, clearable;
  final ValueChanged<DateTime?>? onChanged;
  final String? id, displayText;
  final bool? isOpen;
  final VoidCallback? onToggle, onClear;
  final ValueChanged<DateTime>? onSelect;
  final ValueChanged<DateRange>? onRangeSelect;
  final ArcaneCalendar? calendar;

  /// The parent owns the panel and visible text. An explicit calendar owns
  /// its own navigation and selection callbacks.
  const ArcaneDatePicker.controlled({
    this.id,
    this.value,
    this.label,
    this.placeholder,
    this.minDate,
    this.maxDate,
    this.disabled = false,
    this.error,
    this.clearable = true,
    this.size = DatePickerSize.md,
    this.mode = CalendarMode.single,
    this.rangeValue,
    bool this.isOpen = false,
    String this.displayText = 'Select date...',
    this.onToggle,
    this.onSelect,
    this.onRangeSelect,
    this.onClear,
    this.calendar,
    super.key,
  }) : onChanged = null,
       onRangeChanged = null,
       formatDate = null,
       disabledDates = null;

  const ArcaneDatePicker({
    this.id,
    this.mode = CalendarMode.single,
    this.rangeValue,
    this.onRangeChanged,
    this.size = DatePickerSize.md,
    this.value,
    this.minDate,
    this.maxDate,
    this.label,
    this.placeholder,
    this.error,
    this.formatDate,
    this.disabledDates,
    this.disabled = false,
    this.clearable = true,
    this.onChanged,
    super.key,
  }) : displayText = null,
       isOpen = null,
       onToggle = null,
       onClear = null,
       onSelect = null,
       onRangeSelect = null,
       calendar = null;
  const ArcaneDatePicker.range({
    this.id,
    this.rangeValue,
    this.onRangeChanged,
    this.label,
    this.placeholder,
    this.formatDate,
    this.minDate,
    this.maxDate,
    this.disabledDates,
    this.disabled = false,
    this.error,
    this.clearable = true,
    this.size = DatePickerSize.md,
    super.key,
  }) : displayText = null,
       isOpen = null,
       onToggle = null,
       onClear = null,
       onSelect = null,
       onRangeSelect = null,
       calendar = null,
       mode = CalendarMode.range,
       value = null,
       onChanged = null;

  @override
  State<ArcaneDatePicker> createState() => _DatePickerState();
}

/// The web adapter anchors the calendar to this trigger. Other hosts can
/// render the collection unchanged, including the modal dialog.
class DatePickerControl extends PickerControl {
  const DatePickerControl._({required super.children, required super.gap});
}

class _DatePickerState extends State<ArcaneDatePicker> {
  bool open = false;
  bool get range => widget.mode == CalendarMode.range;
  bool get enabled =>
      !widget.disabled &&
      (widget.isOpen != null
          ? widget.onToggle != null
          : range
          ? widget.onRangeChanged != null
          : widget.onChanged != null);

  @override
  void didUpdateWidget(ArcaneDatePicker previous) {
    if (!enabled || previous.mode != widget.mode || previous.isOpen != null) {
      open = false;
    }
  }

  void close() => setState(() => open = false);

  void select({DateTime? date, DateRange? span}) {
    close();
    if (range) {
      widget.onRangeChanged?.call(span);
    } else {
      widget.onChanged?.call(date);
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget;
    final format = w.formatDate ?? calendarDateLabel;
    final date = w.value;
    final span = w.rangeValue;
    final chosen = range ? span != null : date != null;
    final controlled = w.isOpen != null;
    final ArcaneFieldScope? form = ArcaneFieldScope.forControl(context, w);
    final String? name = w.label ?? form?.label?.text;
    final bool disabled = w.disabled || form?.disabled == true;
    final visible = !disabled && (w.isOpen ?? open);
    bool current() =>
        mounted &&
        identical(widget, w) &&
        !disabled &&
        (w.isOpen ?? open) == visible;
    void toggle() {
      if (!current() || !enabled) return;
      if (controlled) {
        w.onToggle!();
      } else {
        setState(() => open = !open);
      }
    }

    final text =
        w.displayText ??
        (range
            ? (span == null
                  ? w.placeholder ?? 'Select date range...'
                  : '${format(span.start)} - ${format(span.end)}')
            : (date == null
                  ? w.placeholder ?? 'Select date...'
                  : format(date)));
    void clear() {
      if (!current()) return;
      if (controlled) {
        w.onClear?.call();
      } else {
        select();
      }
    }

    final canClear =
        w.clearable && chosen && (!controlled || w.onClear != null);
    final size = ButtonSize.values.byName(w.size.name);
    final face = PickerFace.resolve(
      context.theme,
      size,
      w.label,
      kind: PickerKind.date,
      clear: enabled && !disabled && canClear ? clear : null,
    );
    final ChoiceTrigger trigger = ChoiceTrigger(
      face: face,
      dialogId: w.id,
      expanded: visible,
      empty: w.displayText == null && !chosen,
      invalid: w.error != null || form?.invalid == true,
      note: w.error,
      label: text,
      semanticLabel: name == null ? text : '$name, $text',
      size: size,
      disabled: disabled || !enabled,
      onPressed: toggle,
    );
    final DatePickerControl control = DatePickerControl._(
      gap: PickerFace.spacing(face, note: w.error != null),
      children: [
        if (face == null && w.label != null) Text(w.label!),
        trigger,
        if (face?.clear == null && controlled && canClear)
          ClearButton(
            label: 'Clear date',
            disabled: disabled,
            onPressed: clear,
          ),
        if (w.error != null) ArcaneFieldError(w.error),
        ArcaneDialog(
          id: w.id,
          isOpen: visible,
          title: name ?? (range ? 'Choose date range' : 'Choose date'),
          onClose: enabled ? toggle : null,
          actions: [
            if (!controlled && w.clearable && chosen)
              Button.ghost(
                label: 'Clear',
                onPressed: () {
                  if (visible && current()) select();
                },
              ),
          ],
          child: CalendarPopup(
            child:
                w.calendar ??
                ArcaneCalendar(
                  mode: w.mode,
                  selected: date,
                  selectedRange: span,
                  minDate: w.minDate,
                  maxDate: w.maxDate,
                  disabledDates: w.disabledDates,
                  onSelect: controlled && w.onSelect == null
                      ? null
                      : (day) {
                          if (!visible || !current()) return;
                          if (controlled) {
                            w.onSelect!(day);
                          } else {
                            select(date: day);
                          }
                        },
                  onRangeSelect: controlled && w.onRangeSelect == null
                      ? null
                      : (dates) {
                          if (!visible || !current()) return;
                          if (controlled) {
                            w.onRangeSelect!(dates);
                          } else {
                            select(span: dates);
                          }
                        },
                ),
          ),
        ),
      ],
    );
    return ArcaneFieldScope.bind(context, w, control, primitive: trigger);
  }
}

class ActionSheetItem {
  final String label;
  final String? icon;
  final bool destructive, disabled, closeOnTap;
  final VoidCallback? onTap;
  final Widget? trailing;
  const ActionSheetItem({
    required this.label,
    this.icon,
    this.destructive = false,
    this.disabled = false,
    this.onTap,
    this.closeOnTap = true,
    this.trailing,
  });
}

class ArcaneActionSheet extends StatelessWidget {
  final bool isOpen, showCancel;
  final List<ActionSheetItem> actions;
  final VoidCallback? onClose;
  final String? title, message;
  final String cancelLabel;
  const ArcaneActionSheet({
    required this.isOpen,
    required this.actions,
    this.onClose,
    this.title,
    this.message,
    this.showCancel = true,
    this.cancelLabel = 'Cancel',
    super.key,
  });

  /// Terminal rows are framed and start with their icon. The bracketed button
  /// is a short label, so it closes the list.
  bool _framed(BuildContext context) =>
      context.theme.controls.buttonStyle == ButtonStyleId.ascii;

  Button _button(ActionSheetItem action, {required bool framed}) => Button(
    label: [if (action.icon != null) action.icon!, action.label].join(' '),
    icon: switch (action.trailing) {
      final ArcaneGlyph mark => mark,
      _ => null,
    },
    iconPosition: framed
        ? ButtonIconPosition.leading
        : ButtonIconPosition.trailing,
    variant: action.destructive
        ? ButtonVariant.destructive
        : framed
        ? ButtonVariant.outline
        : ButtonVariant.secondary,
    disabled: action.disabled,
    onPressed: () {
      action.onTap?.call();
      if (action.closeOnTap) onClose?.call();
    },
  );
  @override
  Widget build(BuildContext context) => ArcaneSheet(
    title: title,
    description: message,
    isOpen: isOpen,
    onClose: onClose,
    showCloseButton: false,
    child: Collection(
      gap: 8,
      children: [
        for (final action in actions)
          if (action.trailing case final Widget trailing
              when trailing is! ArcaneGlyph)
            Row(
              spacing: 8,
              children: [
                Expanded(child: _button(action, framed: _framed(context))),
                trailing,
              ],
            )
          else
            _button(action, framed: _framed(context)),
        if (showCancel)
          Button(
            label: cancelLabel,
            variant: _framed(context)
                ? ButtonVariant.secondary
                : ButtonVariant.outline,
            onPressed: onClose,
          ),
      ],
    ),
  );
}
