import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';

/// Shows its child over the whole page beside a place in the window, such as
/// the caret of a text. It follows the place while the page scrolls, changes
/// sides where there is no room, and never leaves the window.
///
/// It keeps no focus of its own and closes nothing: whoever puts it on the
/// page takes it away again.
class AreaLayer extends Widget {
  /// Asked before each frame. While it is null the layer cannot be seen.
  final BoxArea? Function() area;
  final FloatingPosition position;

  /// Pixels between the place and the layer.
  final double offset;

  /// Is at least as wide as the place.
  final bool spans;

  /// Leaves the focus where it is when the pointer presses in the layer.
  final bool keepsFocus;

  /// Lets the pointer through, as a hint does.
  final bool passThrough;
  final Widget child;
  const AreaLayer({
    required this.area,
    required this.child,
    this.position = FloatingPosition.bottomStart,
    this.offset = 4,
    this.spans = false,
    this.keepsFocus = false,
    this.passThrough = false,
    super.key,
  });
}
