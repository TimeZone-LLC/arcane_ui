import 'dart:async';

import 'package:arcane_ui/src/files.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';

/// Where a box is in the window, from its upper left corner.
class BoxArea {
  final double left, top, width, height;
  const BoxArea(this.left, this.top, this.width, this.height);
  double get right => left + width;
  double get bottom => top + height;
}

/// A page or a box that scrolls.
abstract interface class PageScroll {
  /// How far the content has moved out of sight at the left and at the top.
  double get x;
  double get y;

  /// The largest values that [x] and [y] can take.
  double get maxX;
  double get maxY;

  /// The part in sight.
  double get width;
  double get height;

  /// Where the part in sight is in the window.
  BoxArea get area;

  void moveTo({double? x, double? y, bool smooth = false});

  /// Reports every scroll, whoever causes it. The result ends that.
  VoidCallback follow(VoidCallback onScroll);
}

/// One box of a page over the whole screen, without the page and the browser
/// around it.
///
/// What lies outside of the box is out of sight, and so are the toasts there.
/// Dialogs, menus and hints still come up over it. The box needs a ground of
/// its own, or black shows through.
abstract interface class PageFullScreen {
  /// Whether the platform can do this at all.
  bool get isSupported;

  /// The box that fills the screen, or null.
  String? get box;

  /// Lets a box fill the screen. The platform allows it only in answer to a
  /// press, and false says that it has refused.
  Future<bool> enter(String id);
  Future<void> leave();

  /// Runs after each change, also when the reader leaves with a key of the
  /// platform. The result ends that.
  VoidCallback follow(VoidCallback onChange);
}

/// The full screen of a platform that has none for a box.
class NoFullScreen implements PageFullScreen {
  const NoFullScreen();
  @override
  bool get isSupported => false;
  @override
  String? get box => null;
  @override
  Future<bool> enter(String id) async => false;
  @override
  Future<void> leave() async {}
  @override
  VoidCallback follow(VoidCallback onChange) => () {};
}

/// The window around a [StyledPage].
///
/// Boxes are found by their id. A box that is not on the page, or that takes
/// no part in the layout for now, counts as missing. While a server draws the
/// page there is no window: calls do nothing and questions have empty answers,
/// so the layout of a page must not depend on them.
abstract interface class PageWindow {
  static PageWindow of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PageWindowScope>()!.window;

  /// The address of the page on screen.
  Uri get address;

  double get width;
  double get height;

  /// Whether the main pointer can rest over a box, as a mouse does.
  bool get hovers;

  /// Whether this is an Apple computer, whose shortcuts have Cmd where others
  /// have Ctrl.
  bool get isApple;

  /// The scroll of the page itself.
  PageScroll get scroll;
  PageScroll? scrollOf(String id);

  /// The nearest box around another one that scrolls up and down and has more
  /// than it shows, or the page.
  PageScroll scrollAround(String id);
  BoxArea? areaOf(String id);

  /// Scrolls until a box is at the top of the window, below the inset of the
  /// page. With [nearest] it moves everything around the box as little as
  /// needed, and not at all for a box in sight.
  void reveal(String id, {bool smooth = false, bool nearest = false});

  /// Follows whether any part of a box is in sight. A box that is not on the
  /// page yet is followed as soon as it comes. The result ends that.
  VoidCallback watch(String id, ValueChanged<bool> onSight);

  /// Whether anything on the page has the focus.
  bool get hasFocus;

  /// Whether a box has the focus, or anything in it.
  bool holdsFocus(String id);

  /// Whether the focus shows, as it does after a key and not after a click.
  bool get showsFocus;

  /// Gives a box the focus, also one that the Tab key passes over. The text of
  /// a field with one line is selected, as after that key. Without [selects]
  /// the caret stays where it was.
  void focus(String id, {bool scrolls = true, bool selects = true});

  /// Moves the focus by [step] places among the controls in the boxes [ids],
  /// in the order of the page. From outside it enters at the first one, or
  /// with a negative step at the last one. At an end it stays, or goes on at
  /// the other end if it [wraps].
  void moveFocus(List<String> ids, int step, {bool wraps = false});

  /// Follows the keys that no box on the page has used, ahead of the page
  /// itself. The last one to follow comes first. The result ends that.
  VoidCallback onKey(KeyHandler handler);

  /// Keeps the page from scrolling. Its content stays in place where a
  /// scrollbar goes away.
  void holdScroll(bool held);

  /// Follows an address like a link does.
  void open(String href);

  /// Gives the page on screen another address without a step in the history.
  void rename(String href);

  /// Runs once the changes made so far are on screen.
  void afterBuild(VoidCallback callback);

  /// Runs before each frame with the time since a fixed moment. The result
  /// ends that.
  VoidCallback everyFrame(ValueChanged<Duration> onFrame);

  /// Follows the size of the window. The result ends that.
  VoidCallback onResize(VoidCallback callback);

  /// Follows the size of a box, also of one that is hidden for now or that is
  /// still to come. In a browser it runs before the new size is on screen, so
  /// what is built then never shows the old one. The result ends that.
  VoidCallback onSize(String id, VoidCallback callback);

  PageFullScreen get fullScreen;

  /// Whether the reader can drag files onto the page.
  bool get takesFiles;

  /// Follows files that the reader drags over the page: [onHover] tells
  /// whether any are over it, and [onDrop] has those that were let go, with
  /// everything in the folders among them. The platform does not open them
  /// then. Of several who follow them the last one that came has the files. The
  /// result ends that.
  VoidCallback onFiles({
    required ValueChanged<bool> onHover,
    required ValueChanged<List<PageFile>> onDrop,
  });

  /// Puts a text on the clipboard. False where the platform does not allow it.
  Future<bool> copy(String text);

  /// Keeps a value for later visits, where the platform allows it. Null
  /// removes it.
  void remember(String name, String? value);
  String? recall(String name);
}

/// Moves between the pages of an app without loading each one anew.
///
/// It handles the links in a [StyledPage], the way back and forward and a
/// reload: every step of the history keeps its place on the page, and a link
/// with a `#name` leads to the box with that id.
class PageRoutes {
  /// Draws the page at an address. The answer may take a while to come; the
  /// page on screen and its address stay until then, and a step to a place on
  /// that page does not call the new one off. Of several addresses the last
  /// one counts. False leaves the address to the platform.
  final FutureOr<bool> Function(Uri address) open;

  /// The id of the box that takes the focus after a change of page.
  final String? focus;

  /// Whether a link to a place on the same page scrolls there smoothly.
  final bool smooth;
  const PageRoutes({required this.open, this.focus, this.smooth = false});
}

/// Hands the window of a page to the widgets on it.
class PageWindowScope extends InheritedWidget {
  final PageWindow window;
  const PageWindowScope({
    required this.window,
    required super.child,
    super.key,
  });
  @override
  bool updateShouldNotify(PageWindowScope oldWidget) =>
      window != oldWidget.window;
}

/// Where a pressed pointer is.
class PointerSpot {
  /// From the upper left corner of the window.
  final double x, y;

  /// The time since a fixed moment.
  final Duration at;

  /// Whether it has moved far enough to be a drag and no longer a tap.
  final bool drags;

  /// Whether it is a finger, which also scrolls the page.
  final bool touch;
  const PointerSpot(
    this.x,
    this.y, {
    required this.at,
    this.drags = false,
    this.touch = false,
  });
}

/// Follows a pointer from its press on a box to the release.
///
/// A press goes on beside the box, so a drag can begin there. Once it drags,
/// the box keeps the pointer, and the release taps nothing.
class BoxDrag {
  /// How many pixels the pointer moves before it drags.
  final double slack;

  /// The only direction that counts for the [slack], or null for both.
  final Axis? along;
  final ValueChanged<PointerSpot>? onPress, onMove;

  /// Null where the drag was broken off, or where the pointer was let go beside
  /// the box before it began.
  final ValueChanged<PointerSpot?>? onRelease;
  const BoxDrag({
    this.slack = 6,
    this.along,
    this.onPress,
    this.onMove,
    this.onRelease,
  });
}
