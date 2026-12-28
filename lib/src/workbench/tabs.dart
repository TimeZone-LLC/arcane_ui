import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/page.dart';

/// One tab of [WorkTabs].
class WorkTab<T> {
  final T value;
  final String label;
  final IconData? icon;

  /// A mark or a count behind the name.
  final Widget? mark;

  /// Shows a button that takes the tab away.
  final VoidCallback? onClose;

  /// Why the tab cannot be chosen for now. The keyboard still reaches it, and
  /// its hint says so.
  final String? disabledBecause;
  const WorkTab(
    this.value,
    this.label, {
    this.icon,
    this.mark,
    this.onClose,
    this.disabledBecause,
  });
}

/// Tabs in one line that scrolls when there is no room for all of them. The
/// chosen one has a line in the accent under it.
class WorkTabs<T> extends StatefulWidget {
  /// Names the tabs and their panels. A panel has the id `<id>-panel`.
  final String id;

  /// What the tabs choose, such as `Open files`.
  final String label;
  final List<WorkTab<T>> tabs;
  final T? selected;
  final ValueChanged<T> onSelected;

  /// As tall as the bar around them, so the line lies on that of the bar.
  final double height;

  /// Shares the whole width of the line between the tabs. Without room for all
  /// of them it scrolls as before.
  final bool fills;

  /// The button that closes the tab with that name.
  final String Function(String name) closeLabel;
  const WorkTabs({
    required this.id,
    required this.label,
    required this.tabs,
    required this.selected,
    required this.onSelected,
    this.height = WorkSize.header - 1,
    this.fills = false,
    this.closeLabel = _closes,
    super.key,
  });

  static String _closes(String name) => 'Close $name';

  /// The id of the panel that a line of tabs switches.
  static String panelOf(String id) => '$id-panel';

  @override
  State<WorkTabs<T>> createState() => _WorkTabsState<T>();
}

class _WorkTabsState<T> extends State<WorkTabs<T>> {
  VoidCallback? _stop;

  String _idOf(int index) => '${widget.id}-$index';

  int get _at => widget.tabs.indexWhere((tab) => tab.value == widget.selected);

  /// Moves the line and nothing around it. It may be in a drawer that is not
  /// open, and that has to stay where it is.
  void _reveal() {
    if (!mounted || _at < 0) return;
    final PageWindow window = PageWindow.of(context);
    final PageScroll? line = window.scrollOf(widget.id);
    final BoxArea? tab = window.areaOf('${_idOf(_at)}-tab');
    if (line == null || tab == null) return;
    final BoxArea room = line.area;
    final double off = tab.left < room.left
        ? tab.left - room.left
        : tab.right > room.right
        ? tab.right - room.right
        : 0;
    if (off != 0) line.moveTo(x: line.x + off);
  }

  void _follow() {
    _stop?.call();
    // Comes with the first build as well, and when a closed column opens.
    _stop = PageWindow.of(context).onSize(widget.id, _reveal);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_stop == null) _follow();
  }

  @override
  void didUpdateWidget(WorkTabs<T> oldWidget) {
    if (oldWidget.id != widget.id) {
      _follow();
    } else if (oldWidget.selected != widget.selected) {
      PageWindow.of(context).afterBuild(_reveal);
    }
  }

  @override
  void dispose() {
    _stop?.call();
    super.dispose();
  }

  bool _onKey(KeyPress press, int at) {
    final int last = widget.tabs.length - 1;
    final int step = WorkReading.isRightToLeft(context) ? -1 : 1;
    final int? to = switch (press.key) {
      BoxKey.arrowRight => (at + step) % widget.tabs.length,
      BoxKey.arrowLeft => (at - step) % widget.tabs.length,
      BoxKey.home => 0,
      BoxKey.end => last,
      _ => null,
    };
    if (to == null) return false;
    if (widget.tabs[to].disabledBecause == null) {
      widget.onSelected(widget.tabs[to].value);
    }
    final PageWindow window = PageWindow.of(context);
    window.afterBuild(() {
      if (mounted) window.focus(_idOf(to));
    });
    return true;
  }

  static const String _group = 'work-tab';
  static const BoxStyle _whole = BoxStyle(grow: 1);
  static const BoxStyle _line = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.end,
    alignSelf: BoxAlign.stretch,
    minWidth: Length.zero,
    overflowX: BoxOverflow.auto,
    overflowY: BoxOverflow.hidden,
    scrollbars: false,
  );
  static const BoxStyle _tab = BoxStyle(
    position: BoxPosition.relative,
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
    minWidth: Length.zero,
    on: [BoxOn(BoxWhen.coarsePointer, BoxStyle(minHeight: Length.px(44)))],
  );
  static const BoxStyle _shared = BoxStyle(grow: 1);
  static const BoxStyle _press = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(6),
    height: Length.full,
    padding: Insets.symmetric(horizontal: Length.px(10)),
    whiteSpace: WhiteSpace.nowrap,
    cursor: BoxCursor.pointer,
    on: [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(minWidth: Length.px(44), minHeight: Length.px(44)),
      ),
    ],
  );
  static const BoxStyle _middle = BoxStyle(grow: 1, justify: BoxAlign.center);
  static const BoxStyle _closesRight = BoxStyle(
    padding: Insets.only(right: Length.px(2)),
  );
  static const BoxStyle _closesLeft = BoxStyle(
    padding: Insets.only(left: Length.px(2)),
  );
  static const BoxStyle _off = BoxStyle(
    cursor: BoxCursor.notAllowed,
    on: [BoxOn(BoxWhen.forcedColors, BoxStyle(opacity: .5))],
  );
  static const BoxStyle _name = BoxStyle(
    display: BoxDisplay.block,
    maxWidth: Length.px(200),
    overflowX: BoxOverflow.hidden,
    ellipsis: true,
  );
  static const BoxStyle _under = BoxStyle(
    position: BoxPosition.absolute,
    left: Length.zero,
    right: Length.zero,
    bottom: Length.zero,
    catchesPointer: false,
  );
  static const BoxStyle _close = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
    width: Length.px(18),
    height: Length.px(18),
    margin: Insets.symmetric(horizontal: Length.px(4)),
    corners: BoxCorners.all(Length.px(4)),
    cursor: BoxCursor.pointer,
    on: [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(
          width: Length.px(44),
          height: Length.px(44),
          margin: Insets.zero,
        ),
      ),
    ],
  );

  Widget _button(WorkTab<T> tab, int index, int at, {required bool mirrored}) {
    final String? reason = tab.disabledBecause;
    final StyledBox button = StyledBox(
      id: _idOf(index),
      tag: BoxTag.button,
      tabIndex: index == at || (at < 0 && index == 0) ? 0 : -1,
      onTap: reason == null ? () => widget.onSelected(tab.value) : null,
      onKey: (press) => _onKey(press, index),
      semantics: BoxSemantics(
        role: BoxRole.tab,
        selected: index == at,
        disabled: reason != null,
        controls: index == at ? WorkTabs.panelOf(widget.id) : null,
      ),
      styles: [
        _press,
        if (widget.fills) _middle,
        if (tab.onClose != null) mirrored ? _closesLeft : _closesRight,
        if (reason != null) _off,
      ],
      children: [
        if (tab.icon case final IconData icon)
          Icon.catalogue(icon, size: IconSize.sm),
        StyledBox.text(tab.label, styles: const [_name]),
        ?tab.mark,
      ],
    );
    if (reason == null) return button;
    return ArcaneHoverCard(
      textContent: reason,
      maxWidth: 250,
      showArrow: false,
      position: FloatingPosition.bottom,
      closeOnPress: true,
      trigger: button,
    );
  }

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    final bool mirrored = WorkReading.isRightToLeft(context);
    final int at = _at;
    return StyledBox(
      id: widget.id,
      semantics: BoxSemantics(role: BoxRole.tabList, label: widget.label),
      styles: [
        _line,
        if (widget.fills) _whole,
        // A box that scrolls gives way to nothing in a full column.
        BoxStyle(
          minHeight: Length.px(widget.height),
          on: [
            if (widget.height < 44)
              const BoxOn(
                BoxWhen.coarsePointer,
                BoxStyle(minHeight: Length.px(44)),
              ),
          ],
        ),
      ],
      children: [
        for (final (int index, WorkTab<T> tab) in widget.tabs.indexed)
          StyledBox(
            key: ValueKey<T>(tab.value),
            id: '${_idOf(index)}-tab',
            semantics: const BoxSemantics(role: BoxRole.none),
            groups: const [_group],
            styles: [
              _tab,
              if (widget.fills) _shared,
              BoxStyle(
                height: WorkSize.grown(widget.height),
                color: tab.disabledBecause != null
                    ? Color(c.muted.value & 0x80ffffff)
                    : index == at
                    ? c.ink
                    : c.muted,
                on: [
                  if (index != at && tab.disabledBecause == null)
                    BoxOn(
                      BoxWhen.hovered,
                      BoxStyle(color: c.ink, background: c.hover),
                    ),
                ],
              ),
            ],
            children: [
              _button(tab, index, at, mirrored: mirrored),
              if (tab.onClose case final VoidCallback close)
                StyledBox(
                  tag: BoxTag.button,
                  onTap: close,
                  tabIndex: index == at ? 0 : -1,
                  semantics: BoxSemantics(label: widget.closeLabel(tab.label)),
                  styles: [
                    _close,
                    BoxStyle(
                      color: c.muted,
                      on: [
                        BoxOn(
                          BoxWhen.hovered,
                          BoxStyle(background: c.toggle, color: c.ink),
                        ),
                      ],
                    ),
                  ],
                  children: [ArcaneIcon.x(size: IconSize.xs)],
                ),
              if (index == at)
                StyledBox(
                  semantics: BoxSemantics.decoration,
                  styles: [
                    _under,
                    // Forced colors leave out a ground, and keep a line.
                    BoxStyle(border: BoxLines.only(top: BoxLine(2, c.ring))),
                  ],
                ),
            ],
          ),
      ],
    );
  }
}

/// The part that a line of tabs switches.
class WorkTabPanel extends StatelessWidget {
  /// The id of the [WorkTabs].
  final String tabs;
  final String label;
  final Widget child;
  const WorkTabPanel({
    required this.tabs,
    required this.label,
    required this.child,
    super.key,
  });

  @override
  Widget build(BuildContext context) => StyledBox(
    id: WorkTabs.panelOf(tabs),
    semantics: BoxSemantics(role: BoxRole.tabPanel, label: label),
    styles: const [
      BoxStyle(
        display: BoxDisplay.flex,
        direction: FlexDirection.column,
        grow: 1,
        minWidth: Length.zero,
        minHeight: Length.zero,
      ),
    ],
    children: [child],
  );
}
