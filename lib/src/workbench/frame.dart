import 'dart:async';

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/page.dart';
import 'package:arcane_ui/src/workbench/slide.dart';
import 'package:arcane_ui/src/workbench/split.dart';

/// A column beside the work: the list on the left, or the details on the
/// right.
class WorkPane {
  /// What the column holds, such as `Files`.
  final String label;
  final Widget child;

  /// Its width, and what it may be. A drag changes it, until another [width]
  /// comes.
  final double width, min, max;

  /// Up to this width of the window the column lies over the work, and
  /// [drawer] says whether it shows.
  final double coversBelow;

  /// Whether the column shows where it stands beside the work. A change
  /// slides its edge, and what it holds stays in place under it.
  final bool open;

  /// Whether it shows where it lies over the work.
  final bool drawer;

  /// Runs with false when the reader leaves the drawer.
  final ValueChanged<bool>? onDrawer;

  /// The id of the button that shows the drawer. It has the focus again after
  /// the Escape key, and when the drawer closes with the focus in it. Without
  /// it the work gets the focus.
  final String? opener;

  /// Runs with the width that a drag has left.
  final ValueChanged<double>? onResized;

  /// Leaves the column out up to [tabBelow], so that the app can show what it
  /// holds as a tab of the content. See [WorkFrame.dockTabOf]. Only for the
  /// column after the work.
  final bool asTab;

  /// Up to this width of the window an [asTab] column is a tab, and from there
  /// to [coversBelow] it is a drawer. Without it, it is a tab all the way.
  final double? tabBelow;
  const WorkPane({
    required this.label,
    required this.child,
    this.width = 280,
    this.min = 200,
    this.max = 560,
    this.coversBelow = WorkSize.narrow,
    this.open = true,
    this.drawer = false,
    this.onDrawer,
    this.opener,
    this.onResized,
    this.asTab = false,
    this.tabBelow,
  }) : assert(
         tabBelow == null || tabBelow <= coversBelow,
         'A column is a tab where a drawer has no room.',
       );
}

/// Tells the parts of a frame that a column is a tab of the content.
class _DockTab extends InheritedWidget {
  final WorkPane? dock;
  const _DockTab({required this.dock, required super.child});

  @override
  bool updateShouldNotify(_DockTab oldWidget) => dock != oldWidget.dock;
}

/// The frame of a workbench: a bar over everything, a column on each side of
/// the work and a line of state under it. It fills the window, and only its
/// parts scroll.
class WorkFrame extends StatefulWidget {
  final Widget toolbar;

  /// A line on the lower edge of the bar while work runs, such as a
  /// [WorkProgress]. It takes no room of its own.
  final Widget? progress;

  /// What needs an answer, between the bar and the work.
  final Widget? notice;
  final WorkPane? side, dock;
  final Widget content;
  final Widget? footer;
  const WorkFrame({
    required this.toolbar,
    this.progress,
    this.notice,
    this.side,
    this.dock,
    required this.content,
    this.footer,
    super.key,
  });

  /// The ids of the columns, for a button that shows one.
  static const String sideId = 'work-side', dockId = 'work-dock';

  /// The id of the box around the content. It takes the focus from what goes
  /// away and has nowhere better to give it, such as a notice.
  static const String workId = 'work-main';

  /// The column after the work while the window is too narrow for it and it is
  /// a tab of the content, or null.
  ///
  /// Ask from a [Builder] in the frame. The frame does not draw the column
  /// then, so what it holds moves to another place on the page and starts
  /// anew. Keep the state that has to last outside of it.
  static WorkPane? dockTabOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_DockTab>()?.dock;

  @override
  State<WorkFrame> createState() => _WorkFrameState();
}

/// The width of a column. The one that a drag has left counts until the app
/// gives another.
class _Width {
  double? _given, _dragged;

  double of(WorkPane? pane) {
    if (pane == null) return 0;
    if (pane.width != _given) {
      _given = pane.width;
      _dragged = null;
    }
    return _dragged ?? pane.width;
  }
}

class _WorkFrameState extends State<WorkFrame> {
  final _Width _sideWidth = _Width(), _dockWidth = _Width();
  final List<VoidCallback> _stops = [];
  late final WorkSlide _sideSlide = WorkSlide(WorkFrame.sideId, _again);
  late final WorkSlide _dockSlide = WorkSlide(WorkFrame.dockId, _again);

  /// Whether the columns lie over the work, or would as a drawer.
  bool _sideOver = false, _dockOver = false;

  /// Whether the column after the work is a tab of the content.
  bool _dockTab = false;

  void _again() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _sideSlide.stop();
    _dockSlide.stop();
    for (final VoidCallback stop in _stops) {
      stop();
    }
  }

  void _follow(PageWindow window) {
    if (_stops.isNotEmpty) return;
    _stops
      ..add(window.onResize(_onResize))
      ..add(window.onKey(_onKey));
  }

  bool _onKey(KeyPress press) {
    if (press.key != BoxKey.escape || press.covered) return false;
    final PageWindow window = PageWindow.of(context);
    final WorkPane? pane = _dockOver && _shows(widget.dock, window.width)
        ? widget.dock
        : _sideOver && _shows(widget.side, window.width)
        ? widget.side
        : null;
    if (pane == null) return false;
    pane.onDrawer?.call(false);
    if (pane.opener case final String opener) {
      window.afterBuild(() => window.focus(opener));
    }
    return true;
  }

  /// A drawer has no meaning in a window with room for the column.
  void _onResize() {
    if (!mounted) return;
    final double width = PageWindow.of(context).width;
    if (_liesOver(widget.side, width) != _sideOver ||
        _liesOver(widget.dock, width) != _dockOver ||
        _isTab(widget.dock, width) != _dockTab) {
      setState(() {});
    }
    for (final WorkPane? pane in [widget.side, widget.dock]) {
      if (pane != null && pane.drawer && width > pane.coversBelow) {
        pane.onDrawer?.call(false);
      }
    }
  }

  static bool _shows(WorkPane? pane, double width) =>
      pane != null && pane.drawer && !_isTab(pane, width);

  static bool _inSight(WorkPane? pane, double width) =>
      pane != null &&
      (_liesOver(pane, width) ? _shows(pane, width) : pane.open);

  /// A server knows no width, and draws the columns beside the work.
  static bool _liesOver(WorkPane? pane, double width) =>
      pane != null && width > 0 && width <= pane.coversBelow;

  static bool _isTab(WorkPane? pane, double width) =>
      pane != null &&
      pane.asTab &&
      width > 0 &&
      width <= (pane.tabBelow ?? pane.coversBelow);

  @override
  void didUpdateWidget(WorkFrame oldWidget) {
    final PageWindow window = PageWindow.of(context);
    // One drawer at a time, and the keyboard goes along with it.
    void follow(WorkPane? before, WorkPane? now, WorkPane? other, String id) {
      if (_shows(before, window.width) || !_shows(now, window.width)) return;
      window.afterBuild(() {
        if (!mounted) return;
        if (_shows(other, window.width)) other!.onDrawer?.call(false);
        // On a phone the first field would bring up its keyboard.
        window.hovers ? window.moveFocus([id], 1) : window.focus(id);
      });
    }

    follow(oldWidget.side, widget.side, widget.dock, WorkFrame.sideId);
    follow(oldWidget.dock, widget.dock, widget.side, WorkFrame.dockId);
    // What goes out of sight cannot keep the focus.
    void leave(WorkPane? before, WorkPane? now, String id) {
      if (!_inSight(before, window.width) || _inSight(now, window.width)) {
        return;
      }
      // A press beside a drawer has already taken the focus out of it.
      if (window.hasFocus && !window.holdsFocus(id)) return;
      // The button of the drawer may be out of sight in a wide window.
      final String next = _liesOver(now, window.width)
          ? now?.opener ?? WorkFrame.workId
          : WorkFrame.workId;
      // The app may give the focus to something else.
      window.afterBuild(
        () => scheduleMicrotask(() {
          if (mounted && (!window.hasFocus || window.holdsFocus(id))) {
            window.focus(next);
          }
        }),
      );
    }

    leave(oldWidget.side, widget.side, WorkFrame.sideId);
    leave(oldWidget.dock, widget.dock, WorkFrame.dockId);
    void slide(WorkPane? before, WorkPane? now, WorkSlide slide) {
      if (now == null || before == null) {
        slide.stop();
      } else if (before.open != now.open) {
        slide.start(window);
      }
    }

    slide(oldWidget.side, widget.side, _sideSlide);
    slide(oldWidget.dock, widget.dock, _dockSlide);
  }

  /// A hidden overflow could still scroll, and does when a control in a drawer
  /// gets the focus before the drawer has slid in.
  static const BoxStyle _frame = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    height: Length.dvh(100),
    overflowX: BoxOverflow.clip,
    overflowY: BoxOverflow.clip,
  );
  static const BoxStyle _body = BoxStyle(
    position: BoxPosition.relative,
    display: BoxDisplay.flex,
    grow: 1,
    minHeight: Length.zero,
  );
  static const BoxStyle _column = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    minHeight: Length.zero,
  );
  static const BoxStyle _work = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    grow: 1,
    basis: Length.zero,
    minWidth: Length.zero,
    minHeight: Length.zero,
    on: [BoxOn(BoxWhen.focused, BoxStyle(outline: BoxLine.none))],
  );
  static const BoxStyle _cover = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.zero,
    right: Length.zero,
    bottom: Length.zero,
    left: Length.zero,
  );
  static const BoxStyle _gone = BoxStyle(display: BoxDisplay.none);
  static const BoxStyle _bar = BoxStyle(
    position: BoxPosition.relative,
    shrink: 0,
  );
  static const BoxStyle _progress = BoxStyle(
    position: BoxPosition.absolute,
    right: Length.zero,
    bottom: Length.zero,
    left: Length.zero,
    layer: 1,
  );

  /// What a column holds. It keeps its width while the edge slides over it.
  static const BoxStyle _held = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    grow: 1,
    shrink: 1,
    basis: Length.zero,
    minHeight: Length.zero,
    minWidth: Length.zero,
  );

  /// The column itself. Beside the work it is as wide as its line was moved,
  /// and over the work it slides in from its side.
  Widget _pane(
    WorkPane pane,
    WorkColors c, {
    required WorkSlide slide,
    required double width,
    required bool over,
    required bool trailing,
    required bool mirrored,
  }) {
    final bool atRight = trailing != mirrored;
    // Before a slide the edge is where the last change has left it.
    final bool wide = !slide.moves || pane.open != slide.starts;
    return StyledBox(
      id: slide.id,
      tag: trailing ? BoxTag.aside : BoxTag.nav,
      semantics: BoxSemantics(label: pane.label),
      tabIndex: -1,
      styles: [
        _column,
        if (slide.moves) WorkSlide.wide,
        BoxStyle(
          width: Length.px(wide ? width : 0),
          shrink: 0,
          background: trailing ? c.editor : c.navigation,
          on: [
            if (!pane.open && !slide.moves)
              BoxOn(BoxWhen.atLeast(pane.coversBelow + .02), _gone),
            BoxOn(
              BoxWhen.atMost(pane.coversBelow),
              BoxStyle(
                position: BoxPosition.absolute,
                top: Length.zero,
                bottom: Length.zero,
                left: atRight ? Length.auto : Length.zero,
                right: atRight ? Length.zero : Length.auto,
                layer: 40,
                width: Length.min([
                  Length.px(width > 340 ? width : 340),
                  const Length.percent(88),
                ]),
                visible: pane.drawer,
                shift: Shift(
                  x: pane.drawer
                      ? Length.zero
                      : Length.percent(atRight ? 100 : -100),
                ),
                shadows: [
                  if (pane.drawer) const Shade(Color(0x55000000), blur: 24),
                ],
                transitions: [
                  BoxTransition(
                    [
                      BoxChange.shift,
                      // Seen at once, so the focus can go there.
                      if (!pane.drawer) BoxChange.visibility,
                    ],
                    duration: WorkMotion.calm,
                    curve: WorkMotion.curve,
                  ),
                ],
              ),
            ),
            WorkSlide.still,
          ],
        ),
      ],
      children: [
        StyledBox(
          inert: over ? !pane.drawer : !pane.open,
          styles: [
            _held,
            if (slide.moves)
              BoxStyle(
                width: Length.px(width),
                alignSelf: trailing ? BoxAlign.start : BoxAlign.end,
                on: [
                  BoxOn(
                    BoxWhen.atMost(pane.coversBelow),
                    const BoxStyle(width: Length.full),
                  ),
                ],
              ),
          ],
          children: [pane.child],
        ),
      ],
    );
  }

  Widget _edge(
    WorkPane pane, {
    required WorkSlide slide,
    required double width,
    required bool trailing,
    required void Function(double? width) resize,
  }) => WorkSplitter(
    label: pane.label,
    size: width,
    min: pane.min,
    max: pane.max,
    trailing: trailing,
    onChanged: (value) => setState(() {
      slide.stop();
      resize(value);
    }),
    onSettled: pane.onResized,
    onReset: () {
      setState(() => resize(null));
      pane.onResized?.call(pane.width);
    },
    styles: [
      if (!pane.open && !slide.moves)
        _gone
      else
        BoxStyle(on: [BoxOn(BoxWhen.atMost(pane.coversBelow), _gone)]),
    ],
  );

  Widget _shade(WorkPane pane, WorkColors c) => StyledBox(
    onTap: () => pane.onDrawer?.call(false),
    semantics: BoxSemantics.decoration,
    styles: [
      _gone,
      BoxStyle(
        on: [
          if (pane.drawer)
            BoxOn(
              BoxWhen.atMost(pane.coversBelow),
              const BoxStyle(display: BoxDisplay.block)
                  .under(_cover)
                  .under(BoxStyle(background: c.shade, layer: 39)),
            ),
        ],
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final PageWindow window = PageWindow.of(context);
    _follow(window);
    final WorkColors c = WorkColors.of(context);
    final bool mirrored = WorkReading.isRightToLeft(context);
    assert(widget.side?.asTab != true, 'Only the dock can be a tab.');
    _sideOver = _liesOver(widget.side, window.width);
    _dockOver = _liesOver(widget.dock, window.width);
    _dockTab = _isTab(widget.dock, window.width);
    final WorkPane? side = widget.side;
    final WorkPane? dock = _dockTab ? null : widget.dock;
    final double sideWidth = _sideWidth.of(side);
    final double dockWidth = _dockWidth.of(widget.dock);
    final Widget frame = StyledBox(
      styles: const [_frame],
      children: [
        StyledBox(
          tag: BoxTag.header,
          styles: const [_bar],
          children: [
            widget.toolbar,
            if (widget.progress case final Widget progress)
              StyledBox(styles: const [_progress], children: [progress]),
          ],
        ),
        ?widget.notice,
        StyledBox(
          styles: const [_body],
          children: [
            if (side != null) ...[
              _pane(
                side,
                c,
                slide: _sideSlide,
                width: sideWidth,
                over: _sideOver,
                trailing: false,
                mirrored: mirrored,
              ),
              _edge(
                side,
                slide: _sideSlide,
                width: sideWidth,
                trailing: false,
                resize: (width) => _sideWidth._dragged = width,
              ),
            ],
            StyledBox(
              id: WorkFrame.workId,
              tag: BoxTag.main,
              inert:
                  _sideOver && _shows(side, window.width) ||
                  _dockOver && _shows(dock, window.width),
              styles: [
                _work,
                BoxStyle(background: c.editor),
              ],
              children: [widget.content],
            ),
            if (dock != null) ...[
              _edge(
                dock,
                slide: _dockSlide,
                width: dockWidth,
                trailing: true,
                resize: (width) => _dockWidth._dragged = width,
              ),
              _pane(
                dock,
                c,
                slide: _dockSlide,
                width: dockWidth,
                over: _dockOver,
                trailing: true,
                mirrored: mirrored,
              ),
            ],
            if (side != null) _shade(side, c),
            if (dock != null) _shade(dock, c),
          ],
        ),
        if (widget.footer case final Widget footer)
          StyledBox(
            tag: BoxTag.footer,
            styles: const [BoxStyle(shrink: 0)],
            children: [footer],
          ),
      ],
    );
    return _DockTab(dock: _dockTab ? widget.dock : null, child: frame);
  }
}

/// Shows its content only up to a width of the window, or only from there on.
class WorkOnly extends StatelessWidget {
  final Widget child;
  final double width;
  final bool narrow;
  const WorkOnly.narrow({
    this.width = WorkSize.narrow,
    required this.child,
    super.key,
  }) : narrow = true;
  const WorkOnly.wide({
    this.width = WorkSize.narrow,
    required this.child,
    super.key,
  }) : narrow = false;

  @override
  Widget build(BuildContext context) => StyledBox(
    styles: [
      BoxStyle(
        display: BoxDisplay.flex,
        align: BoxAlign.center,
        shrink: 0,
        on: [
          BoxOn(
            narrow ? BoxWhen.atLeast(width + .02) : BoxWhen.atMost(width),
            const BoxStyle(display: BoxDisplay.none),
          ),
        ],
      ),
    ],
    children: [child],
  );
}
