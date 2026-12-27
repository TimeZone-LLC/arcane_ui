import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/menu.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';
import 'package:arcane_ui/src/workbench/parts.dart';
import 'package:arcane_ui/src/workbench/shortcuts.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';
import 'package:meta/meta.dart';

/// One tool of [WorkTools], or of a [WorkToolButton].
class WorkTool {
  /// What the tool is called: beside its icon, in its hint and in the menu.
  final String label;

  /// What a screen reader says where the [label] is too short for it, such as
  /// `Apply 3 changes`. Null for the label with the [count].
  final String? semanticLabel;

  /// Of the button in the bar, for what gives the focus back to it.
  final String? id;
  final IconData? icon;

  /// Stands behind the icon or the name, such as how many problems there are.
  /// Null and 0 show nothing.
  final int? count;

  /// Null leaves it to [shortcut].
  final VoidCallback? onPressed;

  /// A tool with a higher number stays in the bar longer. Of two with the same
  /// one the last goes first. Below zero a tool is always in the menu.
  final int priority;

  /// Whether a tool that switches something is on. Null for any other tool.
  final bool? pressed;

  /// Why the tool has no effect for now, such as `Nothing to undo`. The
  /// keyboard still reaches it, and its hint says so.
  final String? disabledBecause;

  /// Opens these instead of doing something. In the menu of the bar they are a
  /// group of their own.
  final List<ArcaneMenuItem> menu;

  /// The key that does the same.
  final WorkShortcut? shortcut;

  /// Whether the name stands beside the icon. It always does without an icon.
  final bool words;

  /// Whether this is the one that the page is about, such as Save. It stays in
  /// the bar until nothing else is left there.
  final bool main;

  /// Puts a line between this tool and the ones before it.
  final bool startsGroup;
  const WorkTool(
    this.label, {
    this.semanticLabel,
    this.id,
    this.icon,
    this.count,
    this.onPressed,
    int? priority,
    this.pressed,
    this.disabledBecause,
    this.menu = const [],
    this.shortcut,
    bool words = false,
    this.main = false,
    this.startsGroup = false,
  }) : priority = priority ?? (main ? 100 : 0),
       words = words || main || icon == null;

  VoidCallback? get _action =>
      disabledBecause != null ? null : onPressed ?? shortcut?.action;

  /// What its width depends on.
  Object get _shape =>
      (words ? label : '', icon, main, menu.isEmpty, startsGroup, priority);

  ArcaneGlyph? get _glyph => icon?.call(size: IconSize.sm);

  String get _number => switch (count) {
    final int count when count > 0 => '$count',
    _ => '',
  };
  String get _name =>
      semanticLabel ?? (_number.isEmpty ? label : '$label, $_number');

  /// A phone has no keys to name.
  String? _keys(BuildContext context) =>
      PageWindow.of(context).hovers ? shortcut?.text(context) : null;

  String _hint(BuildContext context) {
    final String? keys = _keys(context);
    if (disabledBecause case final String reason) {
      return words ? reason : '$label: $reason';
    }
    if (words) return keys ?? '';
    return keys == null ? label : '$label ($keys)';
  }

  ArcaneMenuItem _item() {
    final bool disabled = _action == null;
    final String label = _number.isEmpty
        ? this.label
        : '${this.label} ($count)';
    if (pressed case final bool pressed) {
      return MenuItemCheckbox(
        label: label,
        description: disabledBecause,
        checked: pressed,
        disabled: disabled,
        shortcut: shortcut?.keys,
        onChanged: (_) => _action?.call(),
      );
    }
    if (menu.isNotEmpty && disabledBecause == null) {
      return MenuItemSubmenu(label: label, icon: _glyph, children: menu);
    }
    return MenuItemAction(
      label: label,
      icon: _glyph,
      description: disabledBecause,
      disabled: disabled,
      shortcut: shortcut?.keys,
      onSelect: _action,
    );
  }
}

/// Tools in a row. Those that do not fit wait in a menu behind them.
///
/// Meant for [WorkBar.tools], which gives the row the width that is left.
class WorkTools extends StatefulWidget {
  final List<WorkTool> tools;

  /// The name of the menu.
  final String more;
  const WorkTools(this.tools, {this.more = 'More', super.key});

  static const double _gap = 4, _divider = 9;

  /// Which of the tools go into the menu, so that the others fit into [room].
  @visibleForTesting
  static Set<int> tucked(
    List<WorkTool> tools, {
    required List<double> widths,
    required double menu,
    required double room,
  }) {
    final Set<int> out = _always(tools);
    final List<int> order = [
      for (int i = tools.length - 1; i >= 0; i--)
        if (!out.contains(i)) i,
    ];
    // The sort of Dart may swap equal ones, so the place counts as well.
    order.sort((int a, int b) {
      final int by = tools[a].priority.compareTo(tools[b].priority);
      return by == 0 ? b.compareTo(a) : by;
    });
    for (final int next in order) {
      if (_width(tools, out, widths, menu) <= room + .5) break;
      out.add(next);
    }
    return out;
  }

  static Set<int> _always(List<WorkTool> tools) => {
    for (final (int i, WorkTool tool) in tools.indexed)
      if (tool.priority < 0) i,
  };

  static double _width(
    List<WorkTool> tools,
    Set<int> out,
    List<double> widths,
    double menu,
  ) {
    final Set<int> lines = _lines(tools, out);
    double width = out.isEmpty ? 0 : menu;
    int parts = out.isEmpty ? 0 : 1;
    for (int i = 0; i < tools.length; i++) {
      if (out.contains(i)) continue;
      width += widths[i] + (lines.contains(i) ? _divider + _gap : 0);
      parts++;
    }
    return parts == 0 ? 0 : width + _gap * (parts - 1);
  }

  /// The tools with a line before them. A group whose first tool is [out]
  /// has it before the next one.
  static Set<int> _lines(List<WorkTool> tools, Set<int> out) {
    final Set<int> lines = {};
    bool any = false, due = false;
    for (final (int i, WorkTool tool) in tools.indexed) {
      due |= tool.startsGroup && any;
      if (out.contains(i)) continue;
      if (due) lines.add(i);
      due = false;
      any = true;
    }
    return lines;
  }

  @override
  State<WorkTools> createState() => _WorkToolsState();
}

int _rows = 0;

class _WorkToolsState extends State<WorkTools> {
  final String _id = 'work-tools-${_rows++}';
  final List<VoidCallback> _stops = [];
  List<double> _widths = const [];
  double _menu = 0;
  late Set<int> _out = WorkTools._always(widget.tools);
  bool _looks = false;

  @override
  void dispose() => _stop();

  void _stop() {
    for (final VoidCallback stop in _stops) {
      stop();
    }
    _stops.clear();
  }

  @override
  void didUpdateWidget(WorkTools oldWidget) {
    final List<WorkTool> before = oldWidget.tools, now = widget.tools;
    bool same = before.length == now.length;
    for (int i = 0; same && i < now.length; i++) {
      same = before[i]._shape == now[i]._shape;
    }
    if (same) return;
    _widths = const [];
    _out = WorkTools._always(now);
    _looks = false;
  }

  /// Follows the sizes, once the tools are on the page.
  void _look(PageWindow window) {
    if (_looks) return;
    _looks = true;
    window.afterBuild(() {
      if (!mounted) return;
      _stop();
      _measure();
      _stops.add(window.onSize(_id, _fit));
      for (int i = 0; i < widget.tools.length; i++) {
        _stops.add(window.onSize('$_id-$i', _measure));
      }
    });
  }

  /// The letters of a tool may come late, and a finger needs larger ones.
  void _measure() {
    if (!mounted) return;
    final PageWindow window = PageWindow.of(context);
    double widthOf(String id) => window.areaOf(id)?.width ?? 0;
    final List<double> widths = [
      for (int i = 0; i < widget.tools.length; i++) widthOf('$_id-$i'),
    ];
    final double menu = widthOf('$_id-menu');
    // A bar that is not on screen has no sizes.
    if (menu == 0) return;
    if (_menu != menu || !_same(_widths, widths)) {
      setState(() {
        _widths = widths;
        _menu = menu;
      });
    }
    _fit();
  }

  static bool _same(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _fit() {
    if (!mounted || _widths.length != widget.tools.length) return;
    final double? room = PageWindow.of(context).areaOf(_id)?.width;
    if (room == null) return;
    final Set<int> out = WorkTools.tucked(
      widget.tools,
      widths: _widths,
      menu: _menu,
      room: room,
    );
    if (out.length != _out.length || !out.containsAll(_out)) {
      setState(() => _out = out);
    }
  }

  static const BoxStyle _row = BoxStyle(
    position: BoxPosition.relative,
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.end,
    columnGap: Length.px(WorkTools._gap),
    minWidth: Length.zero,
  );
  static const BoxStyle _slot = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    shrink: 0,
    columnGap: Length.px(WorkTools._gap),
  );

  /// Out of the row, but still as wide as it would be there.
  static const BoxStyle _tucked = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.zero,
    left: Length.zero,
    width: Length.zero,
    height: Length.zero,
    overflowX: BoxOverflow.clip,
    overflowY: BoxOverflow.clip,
    visible: false,
  );
  static const BoxStyle _whole = BoxStyle(shrink: 0);

  Widget _place(
    String name,
    Widget child, {
    required bool out,
    bool line = false,
  }) => StyledBox(
    styles: [_slot, if (out) _tucked],
    children: [
      if (line) const WorkDivider(),
      StyledBox(id: '$_id-$name', styles: const [_whole], children: [child]),
    ],
  );

  List<ArcaneMenuItem> _items(BuildContext context) {
    final List<int> places = _out.toList()..sort();
    final List<ArcaneMenuItem> items = [];
    int last = -1;
    for (final int i in places) {
      final bool apart = widget.tools
          .getRange(last + 1, i + 1)
          .any((WorkTool tool) => tool.startsGroup);
      if (items.isNotEmpty && apart) items.add(const MenuItemSeparator());
      items.add(widget.tools[i]._item());
      last = i;
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    _look(PageWindow.of(context));
    final List<WorkTool> tools = widget.tools;
    final Set<int> lines = WorkTools._lines(tools, _out);
    return StyledBox(
      id: _id,
      styles: [
        _row,
        // As wide as all of them, so that the row sees when there is room.
        if (_widths.length == tools.length)
          BoxStyle(
            width: Length.px(
              WorkTools._width(tools, WorkTools._always(tools), _widths, _menu),
            ),
          ),
      ],
      children: [
        for (final (int i, WorkTool tool) in tools.indexed)
          _place(
            '$i',
            WorkToolButton(tool),
            out: _out.contains(i),
            line: lines.contains(i),
          ),
        _place(
          'menu',
          ArcaneDropdownMenu(
            alignment: DropdownAlignment.right,
            menuLabel: widget.more,
            trigger: IconButton(
              icon: ArcaneIcon.ellipsis(size: IconSize.sm),
              tooltip: widget.more,
            ),
            items: _items(context),
          ),
          out: _out.isEmpty,
        ),
      ],
    );
  }
}

/// One tool that always stands in its place, where [WorkTools] would put it
/// into a menu.
///
/// It is one box in every state, so it keeps the focus when it has nothing left
/// to do.
class WorkToolButton extends StatelessWidget {
  final WorkTool tool;
  const WorkToolButton(this.tool, {super.key});

  static final Expando<_ToolLook> _looks = Expando<_ToolLook>();

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    final String number = tool._number;
    if (tool.menu.isNotEmpty && tool.disabledBecause == null) {
      return ArcaneDropdownMenu(
        alignment: DropdownAlignment.right,
        trigger: tool.words || number.isNotEmpty
            ? Button(
                id: tool.id,
                label: [if (tool.words) tool.label, number].join(' ').trim(),
                semanticLabel: tool._name,
                tooltip: tool.words ? null : tool.label,
                icon: tool._glyph,
                variant: tool.main
                    ? ButtonVariant.primary
                    : ButtonVariant.ghost,
                size: ButtonSize.sm,
              )
            : IconButton(
                id: tool.id,
                icon: tool._glyph!,
                tooltip: tool.label,
                semanticLabel: tool._name,
              ),
        items: tool.menu,
      );
    }
    final _ToolLook look = _looks[c] ??= _ToolLook(c);
    final String hint = tool._hint(context);
    return ArcaneHoverCard(
      textContent: hint,
      maxWidth: 250,
      showArrow: false,
      closeOnPress: true,
      isOpen: hint.isEmpty ? false : null,
      trigger: StyledBox(
        id: tool.id,
        tag: BoxTag.button,
        semantics: BoxSemantics(
          label: tool._name,
          pressed: tool.pressed,
          disabled: tool._action == null,
        ),
        onTap: tool._action,
        styles: [
          if (tool.main) ...[
            look.main,
            look.inset,
          ] else
            tool.words || number.isNotEmpty ? look.words : look.icon,
          if (tool.pressed ?? false) look.on,
        ],
        children: [
          ?tool._glyph,
          if (tool.words) StyledBox.text(tool.label),
          if (number.isNotEmpty)
            StyledBox.text(number, styles: const [_ToolLook.number]),
        ],
      ),
    );
  }
}

/// The buttons of the theme as styled boxes.
class _ToolLook {
  static const BoxStyle number = BoxStyle(tabularFigures: true);
  final BoxStyle icon, words, main, inset, on;
  _ToolLook(WorkColors c)
    : icon = _button(c, ButtonVariant.ghost, ButtonSize.icon),
      words = _button(c, ButtonVariant.ghost, ButtonSize.sm),
      main = _button(c, ButtonVariant.primary, ButtonSize.sm),
      inset = _inset(c),
      on = BoxStyle(
        background: c.toggle,
        on: const [
          BoxOn(
            BoxWhen.forcedColors,
            BoxStyle(border: BoxLines.all(BoxLine(3, Color(0xff000000)))),
          ),
        ],
      );

  /// A fill as high as the target of a finger would touch both edges of the
  /// bar. Lines in the color of the bar make it look smaller.
  static BoxStyle _inset(WorkColors c) => BoxStyle(
    on: [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(
          border: BoxLines.all(BoxLine(5, c.panel)),
          corners: const BoxCorners.all(Length.px(9)),
        ),
      ),
      const BoxOn(
        BoxWhen.forcedColors,
        BoxStyle(border: BoxLines.all(BoxLine(1, Color(0xff000000)))),
      ),
    ],
  );

  /// Half of a color. Half of the whole tool would take the focus ring along.
  static Color _half(int color) =>
      Color((color >>> 25) << 24 | color & 0x00ffffff);

  static BoxStyle _button(
    WorkColors c,
    ButtonVariant variant,
    ButtonSize size,
  ) {
    final ButtonFace face = c.theme.buttonFace(variant, size)!;
    final Color? fill = face.fill == 0 ? null : Color(face.fill);
    return BoxStyle(
      display: BoxDisplay.flex,
      align: BoxAlign.center,
      justify: BoxAlign.center,
      columnGap: Length.px(face.gap),
      height: WorkSize.grown(face.height),
      minWidth: Length.px(face.height),
      padding: Insets.symmetric(
        horizontal: Length.px(
          face.paddingX == 0 ? 0 : face.paddingX + face.borderWidth,
        ),
      ),
      corners: BoxCorners.all(Length.px(face.radius)),
      background: fill,
      color: Color(face.ink),
      fontSize: Length.rem(face.size / 16),
      weight: face.weight.round(),
      leading: face.lineHeight / face.size,
      whiteSpace: WhiteSpace.nowrap,
      cursor: BoxCursor.pointer,
      textPicking: TextPicking.none,
      on: [
        BoxOn(
          BoxWhen.hovered,
          BoxStyle(
            background: Color(face.hoverFill),
            color: Color(face.hoverInk),
          ),
        ),
        BoxOn(
          BoxWhen.pressed,
          BoxStyle(
            background: Color(face.heldFill),
            color: Color(face.heldInk),
          ),
        ),
        BoxOn(
          BoxWhen.disabled,
          BoxStyle(
            background: _half(face.fill),
            color: _half(face.ink),
            cursor: BoxCursor.notAllowed,
          ),
        ),
        const BoxOn(
          BoxWhen.all([BoxWhen.disabled, BoxWhen.forcedColors]),
          BoxStyle(opacity: .5),
        ),
        const BoxOn(
          BoxWhen.coarsePointer,
          BoxStyle(
            height: FieldStyles.touchRow,
            minWidth: Length.px(44),
            fontSize: FieldStyles.touchText,
          ),
        ),
        const BoxOn(
          BoxWhen.forcedColors,
          BoxStyle(border: BoxLines.all(BoxLine(1, Color(0xff000000)))),
        ),
      ],
    );
  }
}
