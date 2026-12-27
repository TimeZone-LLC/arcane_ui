import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/overlay.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// A few settings behind a button. In a narrow window they come up as a sheet
/// from the lower edge.
class WorkPopover extends StatefulWidget {
  /// A [Button] or an `IconButton`. What it does on its own is left out.
  final Widget trigger;

  /// What the settings are about, such as `Grid`. It is the title of the
  /// sheet.
  final String label;

  /// Builds the settings while they show, most often a [WorkProperties].
  final Widget Function(VoidCallback close) builder;
  final double width;

  /// The button at the end of the sheet.
  final String closeLabel;

  /// Up to this width of the window the settings are a sheet.
  final double sheetBelow;
  final FloatingPosition position;
  const WorkPopover({
    required this.trigger,
    required this.label,
    required this.builder,
    this.width = 320,
    this.closeLabel = 'Close',
    this.sheetBelow = WorkSize.narrow,
    this.position = FloatingPosition.bottomEnd,
    super.key,
  });

  @override
  State<WorkPopover> createState() => _WorkPopoverState();
}

class _WorkPopoverState extends State<WorkPopover> {
  VoidCallback? _stop;
  bool _open = false;

  @override
  void dispose() => _stop?.call();

  void _show(bool open) {
    if (!mounted || open == _open) return;
    setState(() => _open = open);
    _stop?.call();
    _stop = open
        ? PageWindow.of(context).onResize(() {
            if (mounted) setState(() {});
          })
        : null;
  }

  static const BoxStyle _place = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
  );

  @override
  Widget build(BuildContext context) {
    final double width = PageWindow.of(context).width;
    final bool sheet = width > 0 && width <= widget.sheetBelow;
    final ArcaneTheme theme = context.theme;
    // The rows bring their own inset, and their stripes reach to the edge.
    final BoxStyle edge = BoxStyle(
      margin: Insets.all(Length.px(-Skin(theme).denseInset)),
    );
    Widget settings() =>
        FieldScope.end(child: widget.builder(() => _show(false)));
    return StyledBox(
      styles: const [_place],
      children: [
        ArcanePopover(
          trigger: widget.trigger,
          position: widget.position,
          showArrow: false,
          offset: 4,
          isOpen: _open && !sheet,
          expanded: _open,
          onOpenChange: _show,
          content: StyledBox(
            styles: [
              edge,
              BoxStyle(
                width: Length.px(widget.width),
                fontSize: Length.rem(theme.bodySize / 16),
                leading: 1.25,
              ),
            ],
            children: [if (_open && !sheet) settings()],
          ),
        ),
        if (_open && sheet)
          ArcaneSheet.bottom(
            isOpen: true,
            title: widget.label,
            closeLabel: widget.closeLabel,
            onClose: () => _show(false),
            child: StyledBox(styles: [edge], children: [settings()]),
          ),
      ],
    );
  }
}
