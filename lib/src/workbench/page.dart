import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/layout.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/drop.dart' show DropView;
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Tells the parts of a workbench on which side a line of text begins.
class WorkReading extends InheritedWidget {
  final bool rightToLeft;
  const WorkReading({
    required this.rightToLeft,
    required super.child,
    super.key,
  });

  static bool isRightToLeft(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WorkReading>()?.rightToLeft ??
      false;

  @override
  bool updateShouldNotify(WorkReading oldWidget) =>
      rightToLeft != oldWidget.rightToLeft;
}

/// The root of a workbench. It brings the theme for the themed widgets and
/// the same type, ground, focus ring and scroll bars for styled boxes.
class WorkPage extends StatelessWidget {
  final ArcaneTheme theme;
  final bool rightToLeft;

  /// Follows the keys that nothing on the page has used.
  final KeyHandler? onKey;
  final PageRoutes? routes;
  final Widget child;

  /// What lies over the page, such as its toasts and its open dialog.
  final List<Widget> overlays;
  const WorkPage({
    required this.theme,
    this.rightToLeft = false,
    this.onKey,
    this.routes,
    required this.child,
    this.overlays = const [],
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors(theme);
    return StyledPage(
      style: BoxStyle(
        background: c.navigation,
        color: c.ink,
        fonts: [theme.typefaces.sans, 'system-ui', 'sans-serif'],
        fontSize: Length.rem(theme.bodySize / 16),
        leading: 1.25,
      ),
      selection: BoxStyle(background: c.selected, color: c.ink),
      focus: BoxStyle(outline: BoxLine(2, c.ring), outlineGap: -2),
      scrollbar: const PageScrollbar(thumb: Color(0xff777b86)),
      dark: c.dark,
      onKey: onKey,
      routes: routes,
      child: Theme(
        data: theme,
        child: WorkReading(
          rightToLeft: rightToLeft,
          child: ArcaneDirection(
            value: rightToLeft
                ? ArcaneDirectionValue.rtl
                : ArcaneDirectionValue.ltr,
            children: [
              DropView(child: child),
              ...overlays,
            ],
          ),
        ),
      ),
    );
  }
}
