import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/files.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';

/// Marks what a page shows under its overlays.
class DropView extends InheritedWidget {
  const DropView({required super.child, super.key});

  static bool isAround(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<DropView>() != null;

  @override
  bool updateShouldNotify(DropView oldWidget) => false;
}

/// Takes files that the reader drags over the page, and shades the page while
/// they are over it. One of these goes into [WorkPage.overlays]. A view that
/// takes files itself holds another, which has them for as long as it shows.
///
/// A keyboard or a finger cannot drag a file, so the page needs a button that
/// does the same with [Files.pick].
class WorkDrop extends StatefulWidget {
  /// What happens to the files, such as `Open here`.
  final String label;

  /// Gets the files with everything in the folders among them. Null takes none
  /// for now, and the browser still does not leave the page for one.
  final ValueChanged<List<PageFile>>? onFiles;
  const WorkDrop({required this.label, required this.onFiles, super.key});

  @override
  State<WorkDrop> createState() => _WorkDropState();
}

class _WorkDropState extends State<WorkDrop> {
  VoidCallback? _stop;
  bool _over = false, _asked = false;

  @override
  void dispose() => _stop?.call();

  void _follow() {
    if (_asked) return;
    _asked = true;
    final PageWindow window = PageWindow.of(context);
    void start() {
      if (mounted) _stop = window.onFiles(onHover: _onHover, onDrop: _onDrop);
    }

    // The last one that asks has the files. A page builds its view before its
    // overlays, so a view that comes with the page has to wait for them.
    DropView.isAround(context) ? window.afterBuild(start) : start();
  }

  void _onHover(bool over) {
    if (mounted && over != _over) setState(() => _over = over);
  }

  void _onDrop(List<PageFile> files) {
    if (mounted && files.isNotEmpty) widget.onFiles?.call(files);
  }

  static const BoxStyle _shade = BoxStyle(
    position: BoxPosition.fixed,
    top: Length.zero,
    right: Length.zero,
    bottom: Length.zero,
    left: Length.zero,
    layer: 60,
    catchesPointer: false,
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
    padding: Insets.all(Length.px(24)),
    animation: BoxAnimation(
      [BoxFrame(0, BoxStyle(opacity: 0)), BoxFrame(1, BoxStyle(opacity: 1))],
      duration: WorkMotion.quick,
      curve: WorkMotion.curve,
    ),
    on: [BoxOn(BoxWhen.reducedMotion, BoxStyle(animation: BoxAnimation.none))],
  );
  static const BoxStyle _edge = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.zero,
    right: Length.zero,
    bottom: Length.zero,
    left: Length.zero,
  );
  static const BoxStyle _words = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(8),
    maxWidth: Length.full,
    padding: Insets.symmetric(
      horizontal: Length.px(14),
      vertical: Length.px(10),
    ),
    corners: BoxCorners.all(Length.px(6)),
    fontSize: Length.rem(14 / 16),
    weight: 600,
  );

  @override
  Widget build(BuildContext context) {
    _follow();
    if (!_over || widget.onFiles == null) return const SizedBox.shrink();
    final WorkColors c = WorkColors.of(context);
    return StyledBox(
      semantics: const BoxSemantics(role: BoxRole.status),
      styles: [
        _shade,
        BoxStyle(background: c.shade),
      ],
      children: [
        StyledBox(
          styles: [
            _edge,
            BoxStyle(border: BoxLines.all(BoxLine(2, c.ring))),
          ],
        ),
        StyledBox(
          styles: [
            _words,
            BoxStyle(
              background: c.panel,
              border: BoxLines.all(BoxLine(1, c.border)),
            ),
          ],
          children: [
            Icon.catalogue(ArcaneIcon.upload, size: IconSize.sm, tint: c.link),
            StyledBox.text(widget.label),
          ],
        ),
      ],
    );
  }
}
