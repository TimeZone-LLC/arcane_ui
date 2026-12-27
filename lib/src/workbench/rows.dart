import 'dart:async';

import 'package:arcane_ui/src/box_style.dart';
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
import 'package:arcane_ui/src/workbench/page.dart';
import 'package:arcane_ui/src/workbench/row_hub.dart';
import 'package:arcane_ui/src/workbench/row_list.dart';
import 'package:arcane_ui/src/workbench/row_look.dart';
import 'package:arcane_ui/src/workbench/row_name.dart';
import 'package:arcane_ui/src/workbench/row_scope.dart';
import 'package:arcane_ui/src/workbench/row_shape.dart';

/// A place in [WorkRow.menu] that opens the field for the name of the row.
class WorkRenameItem extends MenuItemAction {
  const WorkRenameItem({
    super.label = 'Rename',
    super.icon,
    super.shortcut = 'F2',
  });
}

/// A place in [WorkRow.menu] that moves the row by one in its list.
class WorkMoveItem extends MenuItemAction {
  final int step;
  const WorkMoveItem.up({
    super.label = 'Move up',
    super.icon,
    super.shortcut = 'Alt+Up',
  }) : step = -1;
  const WorkMoveItem.down({
    super.label = 'Move down',
    super.icon,
    super.shortcut = 'Alt+Down',
  }) : step = 1;
}

/// A row that opens something: a file, a page or a place in a list.
class WorkRow extends StatefulWidget {
  /// The id of its control on the page, and of the row in a [WorkList]. A list
  /// that selects, moves or drops rows needs one that stays with the row.
  final String? id;
  final String name;

  /// Shown instead of [name], which stays the name for a screen reader.
  final Widget? content;

  /// Shown instead of [name] as well, for something that takes the focus
  /// itself, such as a [StyledField]. The row then does nothing by a tap, and a
  /// drag begins at its grip only.
  final Widget? field;
  final Widget? leading;

  /// Marks and counts at the end of the row.
  final List<Widget> marks;

  /// Tools at the end of the row. They show while the pointer or the focus is
  /// in the row, over the end of its name and marks. Where nothing can hover
  /// they always show, beside them.
  final List<Widget> tools;

  /// Whether the tools always show.
  final bool keepsTools;

  /// Opens from a tool at the end, and at the pointer with a right press, a
  /// long press or the menu key. [WorkRenameItem] and [WorkMoveItem] do what
  /// the keys of the row do.
  final List<ArcaneMenuItem> menu;

  /// The tool that opens the [menu] of the row with that name.
  final String Function(String name) menuLabel;
  final bool active, disabled;

  /// A second line, such as the reason why the row is wrong.
  final String? note;

  /// How deep the row lies in a tree.
  final int depth;

  /// Whether the rows under this one show. Null for a row without any.
  final bool? expanded;

  /// Without it, and without anything else that a tap could do, the row is no
  /// button. The keys of its list still reach it.
  final VoidCallback? onTap;

  /// Closes or opens the rows under this one, where a tap does something else.
  /// The arrow at the start of the row is then a control of its own.
  final ValueChanged<bool>? onExpand;

  /// What that arrow is called in the row with that name.
  final String Function(String name) foldLabel;

  /// Leads to an address instead, so the row opens in a tab as well.
  final String? href;
  final WorkTone tone;

  /// Lights the row once each time it changes to a new value that is not null.
  /// A row that joins its list with one lights as well.
  final Object? lit;

  /// Lets the reader change the name in place, with F2 or a [WorkRenameItem].
  final ValueChanged<String>? onRename;

  /// Opens the field for the name each time it changes to a new value that is
  /// not null.
  final Object? renames;

  /// What the field for the name is called.
  final String renameLabel;
  const WorkRow({
    this.id,
    required this.name,
    this.content,
    this.field,
    this.leading,
    this.marks = const [],
    this.tools = const [],
    this.keepsTools = false,
    this.menu = const [],
    this.menuLabel = _more,
    this.active = false,
    this.disabled = false,
    this.note,
    this.depth = 0,
    this.expanded,
    this.onTap,
    this.onExpand,
    this.foldLabel = _contents,
    this.href,
    this.tone = WorkTone.neutral,
    this.lit,
    this.onRename,
    this.renames,
    this.renameLabel = 'Name',
    super.key,
  }) : assert(
         field == null || content == null && onTap == null && href == null,
         'A row with a field does nothing by a tap.',
       );

  static String _more(String name) => 'More, $name';
  static String _contents(String name) => 'Contents, $name';

  /// Closes or opens what lies under the row.
  void turn() => switch (onExpand) {
    final ValueChanged<bool> turn => turn(!expanded!),
    null => onTap?.call(),
  };

  /// Whether the arrow does something else than the rest of the row.
  bool get _splits =>
      onExpand != null &&
      expanded != null &&
      (onTap != null || href != null || field != null);

  @override
  State<WorkRow> createState() => _WorkRowState();
}

int _rows = 0;

class _WorkRowState extends State<WorkRow> implements RowSeat {
  final String _own = 'work-row-${_rows++}';
  RowHub<WorkRows>? _hub;
  RowPlace? _place;
  String? _seat;

  bool _over = false, _within = false, _menuOpen = false, _renaming = false;
  bool _focused = false, _inField = false;
  PointerSpot? _spot;
  int _light = 0;
  Timer? _lightEnd;

  @override
  WorkRow get row => widget;
  String get _id => _place?.id ?? widget.id ?? _own;
  @override
  String get control => _place?.control ?? _id;
  String get _box => '$control-row';
  @override
  String get box => _place?.box ?? _box;

  /// The menu of the row, or the one of its list to move it.
  List<ArcaneMenuItem> get _menu => widget.disabled
      ? const []
      : widget.menu.isNotEmpty
      ? widget.menu
      : _hub?.moveMenu ?? const [];

  bool get _hovers => _hub?.hovers ?? PageWindow.of(context).hovers;

  /// Whether the tools have a place beside the rest of the row.
  bool get _toolsBeside =>
      widget.keepsTools || widget.field != null || !_hovers;

  int get _places => widget.tools.length + (_menu.isEmpty ? 0 : 1);

  @override
  RowShape get shape => RowShape(
    arrow: widget.expanded != null,
    splits: widget._splits,
    pictured: widget.expanded != null && widget.leading != null,
    places: _toolsBeside ? _places : 0,
  );

  /// How the row lines up with the others: how far it moves in, and the places
  /// for tools that it leaves blank at its end.
  ({RowIndent? indent, int blank}) _fitIn(RowShape all) {
    final bool named = widget.leading == null || all.pictured;
    return (
      indent: RowLook.indentAt(
        widget.depth,
        own: shape,
        all: all,
        under:
            widget.expanded == null &&
            named &&
            (all.arrow || widget.depth > 0 && widget.leading == null),
        apart: _hasPartBefore,
      ),
      blank:
          widget.marks.isNotEmpty ||
              widget.field != null ||
              widget.content != null && !_hovers
          ? all.places - shape.places
          : 0,
    );
  }

  late ({RowIndent? indent, int blank}) _fit;

  @override
  bool suits(RowShape all) => _fitIn(all) == _fit;

  /// Whether a grip or a check stands before all rows of the list.
  bool get _hasPartBefore => switch (_hub) {
    final RowHub<WorkRows> hub =>
      hub.showsGrips || hub.showsChecks || (_place?.keepsGrip ?? false),
    null => false,
  };
  @override
  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  void didUpdateWidget(WorkRow oldWidget) {
    // In a list the change shows in _join, which also knows whose row it is.
    if (_hub != null) return;
    if (widget.lit != oldWidget.lit && widget.lit != null) _shine();
    if (widget.renames != oldWidget.renames && widget.renames != null) {
      _renaming = widget.onRename != null;
    }
  }

  @override
  void dispose() {
    _lightEnd?.cancel();
    if (_seat case final String seat) _hub?.leave(seat, this);
  }

  /// Takes the place in the list around the row, if there is one.
  void _join(RowScope? scope) {
    final RowHub<WorkRows>? hub = scope?.hub;
    _place = hub == null ? null : scope?.place;
    final String id = _id;
    if (hub != _hub || id != _seat) {
      if (_seat case final String seat) _hub?.leave(seat, this);
      if (_seat != null) {
        _renaming = _menuOpen = false;
        _spot = null;
        _lightEnd?.cancel();
        _lightEnd = null;
      }
      // The focus stays where it is on the page, and that is another row now.
      if (_focused && _seat != null) _hub?.keepFocus(_seat!, id);
      _hub = hub;
      _seat = id;
    }
    if (hub == null) return;
    final RowNews news = hub.join(id, this);
    if (news.lit) _shine();
    if (news.renames && widget.onRename != null) _renaming = true;
  }

  void _shine() {
    _light++;
    _lightEnd?.cancel();
    _lightEnd = Timer(
      RowLook.lightTime + const Duration(milliseconds: 100),
      () {
        _lightEnd = null;
        refresh();
      },
    );
  }

  @override
  void rename() {
    if (widget.onRename == null || widget.disabled) return;
    setState(() => _renaming = true);
  }

  void _renamed(String? name) {
    if (mounted) setState(() => _renaming = false);
    if (name != null) widget.onRename?.call(name);
  }

  void _ask(PointerSpot spot) {
    _hub?.asked(_id);
    PageWindow.of(context).focus(control, scrolls: false);
    setState(() => _spot = spot);
  }

  void _menuTurned(bool open) => setState(() {
    _menuOpen = open;
    if (!open) _spot = null;
  });

  bool get _opens => _menuOpen || _spot != null;

  ArcaneMenuItem _resolved(ArcaneMenuItem item) => switch (item) {
    WorkRenameItem() => MenuItemAction(
      label: item.label,
      icon: item.icon,
      shortcut: item.shortcut,
      onSelect: widget.onRename == null ? null : rename,
    ),
    WorkMoveItem(:final int step) => MenuItemAction(
      label: item.label,
      icon: item.icon,
      shortcut: item.shortcut,
      onSelect: (_hub?.canStep(_id, step, open: _opens) ?? false)
          ? () => _hub?.step(_id, step)
          : null,
    ),
    _ => item,
  };

  @override
  Widget build(BuildContext context) {
    _join(RowScope.of(context));
    final RowHub<WorkRows>? hub = _hub;
    final RowLook look = RowLook.of(context);
    final bool rightToLeft = WorkReading.isRightToLeft(context);
    final bool selected = hub?.isSelected(_id) ?? false;
    final RowMark mark = _place?.box == null
        ? hub?.markOf(_id) ?? RowMark.none
        : RowMark.none;
    final List<ArcaneMenuItem> menu = _menu;
    _fit = _fitIn(hub?.shape ?? shape);
    final bool isActive = widget.active && !(hub?.hasSelection ?? false);
    final (BoxStyle ground, BoxStyle toolGround) = selected || isActive
        ? look.chosen
        : widget.active
        ? look.open
        : look.plain;
    final bool splits = widget._splits;
    final bool dragged = hub?.isDragged(_id) ?? false;
    final List<Widget> lead = [
      if (_fit.indent case final RowIndent space)
        StyledBox(
          semantics: BoxSemantics.decoration,
          styles: [RowLook.indent(space)],
        ),
      if (splits)
        _arrowControl(look)
      else if (widget.expanded case final bool expanded)
        StyledBox(
          styles: const [RowLook.arrow],
          children: [_arrow(expanded, look)],
        ),
    ];
    return StyledBox(
      id: _box,
      groups: const [RowLook.group],
      styles: [
        RowLook.frame,
        ...?hub?.rowStyles,
        if (widget.active || selected || !widget.disabled && _offers) ground,
        if (dragged && _place?.box == null) RowLook.dimmed,
        if (mark == RowMark.onto) look.target,
      ],
      onHover: menu.isEmpty ? null : _hover,
      onFocus: menu.isEmpty && hub == null ? null : _focusWithin,
      onMenu: menu.isEmpty ? null : _ask,
      children: [
        if (_lightEnd != null)
          StyledBox(
            key: ValueKey<int>(_light),
            semantics: BoxSemantics.decoration,
            styles: [RowLook.light, look.lit],
          ),
        if (hub != null && hub.showsGrips)
          _grip(hub, look, hasMenu: menu.isNotEmpty)
        else if (_place?.keepsGrip ?? false)
          const StyledBox(
            semantics: BoxSemantics.decoration,
            styles: [RowLook.gripRoom],
          ),
        if (hub != null && hub.showsChecks) _check(hub, look, selected),
        if (splits) ...lead,
        if (_renaming)
          _nameField(look, splits ? const [] : lead, rightToLeft)
        else
          _control(
            hub,
            look,
            lead: splits ? const [] : lead,
            selected: selected,
            styles: [
              ..._pressStyles(rightToLeft),
              if (!_acts && !widget.disabled) RowLook.still,
              if (widget.disabled) look.muted else ?look.inks[widget.tone],
              if (dragged) RowLook.grabbing,
            ],
          ),
        ..._tools(menu, toolGround, rightToLeft),
        if (mark == RowMark.before || mark == RowMark.after)
          StyledBox(
            semantics: BoxSemantics.decoration,
            styles: [mark == RowMark.before ? look.before : look.after],
          ),
      ],
    );
  }

  /// Whether a tap on the row does anything.
  bool get _acts =>
      widget.field == null &&
      ((_hub?.selects ?? false) ||
          widget.onTap != null ||
          widget.href != null ||
          widget.onExpand != null);

  /// Whether a pointer finds anything to do on the row.
  bool get _offers =>
      _acts || _places > 0 || widget.field != null || (_hub?.drags ?? false);

  List<BoxStyle> _pressStyles(bool rightToLeft) => [
    RowLook.press,
    if (widget.note != null) RowLook.noted,
    if (widget._splits || _hasPartBefore)
      rightToLeft ? RowLook.afterRight : RowLook.afterLeft,
    if (_fit.blank > 0)
      RowLook.room(
        _fit.blank,
        all: !_toolsBeside || _places == 0,
        atLeft: rightToLeft,
      ),
  ];

  void _hover(bool over) => setState(() => _over = over);

  void _focusWithin(bool within) {
    _hub?.reached(_id, within: within);
    if (within != _within) setState(() => _within = within);
  }

  Widget _arrow(bool expanded, RowLook look) => Icon.catalogue(
    expanded ? ArcaneIcon.chevronDown : ArcaneIcon.chevronRight,
    size: IconSize.xs,
    tint: look.c.muted,
  );

  Widget _arrowControl(RowLook look) => StyledBox(
    tag: BoxTag.button,
    tabIndex: -1,
    disabled: widget.disabled,
    onTap: widget.turn,
    semantics: BoxSemantics(
      label: widget.foldLabel(widget.name),
      expanded: widget.expanded,
    ),
    styles: [look.side, RowLook.fold],
    children: [_arrow(widget.expanded!, look)],
  );

  Widget _grip(RowHub<WorkRows> hub, RowLook look, {required bool hasMenu}) =>
      StyledBox(
        semantics: BoxSemantics.decoration,
        drag: hub.dragOf(_id, byGrip: true),
        // A finger that rests here is about to drag.
        onMenu: (PointerSpot spot) {
          if (!spot.touch && hasMenu) _ask(spot);
        },
        styles: [look.side, RowLook.grip],
        children: [ArcaneIcon.gripVertical(size: IconSize.xs)],
      );

  Widget _check(RowHub<WorkRows> hub, RowLook look, bool selected) => StyledBox(
    tag: BoxTag.button,
    tabIndex: -1,
    disabled: widget.disabled,
    onTap: () => hub.toggle(_id),
    semantics: BoxSemantics(
      label: hub.widget.words.select(widget.name),
      pressed: selected,
    ),
    styles: [look.side, RowLook.check],
    children: [
      StyledBox(
        styles: [selected ? look.ticked : look.unticked],
        children: [if (selected) ArcaneIcon.check(size: IconSize.xs)],
      ),
    ],
  );

  Widget _nameField(RowLook look, List<Widget> lead, bool rightToLeft) =>
      StyledBox(
        styles: _pressStyles(rightToLeft),
        children: [
          ...lead,
          ?widget.leading,
          WorkNameField(
            name: widget.name,
            label: widget.renameLabel,
            returnTo: control,
            onDone: _renamed,
          ),
        ],
      );

  Widget _control(
    RowHub<WorkRows>? hub,
    RowLook look, {
    required List<Widget> lead,
    required bool selected,
    required List<BoxStyle> styles,
  }) {
    final bool link = widget.href != null;
    final bool selects = hub?.selects ?? false;
    final bool acts = _acts;
    final Widget? field = widget.field;
    // What the keys of a list or of the row reach has a name and a role.
    final bool speaks = acts || hub != null || _places > 0;
    final String? label = selected && link
        ? hub!.widget.words.selected(widget.name)
        : !speaks || acts && widget.content == null && widget.note == null
        ? null
        : widget.name;
    return StyledBox(
      id: control,
      tag: link
          ? BoxTag.a
          : acts
          ? BoxTag.button
          : BoxTag.div,
      href: widget.href,
      draggable: !(hub?.drags ?? false),
      disabled: widget.disabled,
      tabIndex: acts
          ? hub?.tabIndexOf(_id)
          : widget.disabled || !speaks
          ? null
          : field != null
          ? -1
          : hub == null
          ? 0
          : hub.tabIndexOf(_id) ?? 0,
      onTap: selects
          ? () => hub!.tapped(_id)
          : widget.onTap ?? (widget.onExpand == null ? null : widget.turn),
      onHeldTap: selects
          ? (HeldKeys keys) => hub!.tapped(_id, keys: keys)
          : null,
      onFocus: hub == null
          ? null
          : (bool focused) {
              _focused = focused;
              hub.focused(_id, on: focused && !_inField);
            },
      onKey: field == null ? null : _enterField,
      drag: field == null ? hub?.dragOf(_id) : null,
      semantics: BoxSemantics(
        role: acts || !speaks ? null : BoxRole.group,
        label: label,
        current: widget.active ? BoxCurrent.item : null,
        expanded: acts ? widget.expanded : null,
        pressed: selects && acts && !link ? selected : null,
      ),
      styles: styles,
      children: [
        ...lead,
        ?widget.leading,
        StyledBox(
          id: field == null ? null : _fieldBox,
          tag: field == null ? BoxTag.span : BoxTag.div,
          onFocus: field == null || hub == null ? null : _focusField,
          styles: const [RowLook.words],
          children: [
            if (field ?? widget.content case final Widget content)
              content
            else
              StyledBox.text(widget.name, styles: const [RowLook.line]),
            if (widget.note case final String note)
              StyledBox.text(note, styles: [RowLook.line, look.note]),
          ],
        ),
        ...widget.marks,
      ],
    );
  }

  String get _fieldBox => '$control-field';

  bool _enterField(KeyPress press) {
    if (press.key != BoxKey.enter || _inField) return false;
    PageWindow.of(context).moveFocus([_fieldBox], 1);
    return true;
  }

  /// The keys in the field are its own and not those of the list.
  void _focusField(bool within) {
    _inField = within;
    final bool onRow = !within && PageWindow.of(context).holdsFocus(control);
    _hub?.focused(_id, on: onRow);
  }

  /// The tool of the menu waits until the pointer or the focus comes near, so
  /// a long list does not pay for one in each row.
  List<Widget> _tools(
    List<ArcaneMenuItem> menu,
    BoxStyle ground,
    bool rightToLeft,
  ) {
    final bool near = _over || _within || _opens || widget.keepsTools;
    final bool hasMenu = menu.isNotEmpty && (near || !_hovers);
    final bool beside = _toolsBeside;
    final bool waits = beside && menu.isNotEmpty && !hasMenu;
    if (widget.tools.isEmpty && !hasMenu && !waits) return const [];
    return [
      StyledBox(
        // The Tab key finds the tools of the row that it has come to.
        tabPasses: !_within && !_opens && _hub?.tabIndexOf(_id) == -1,
        styles: widget.keepsTools
            ? const [RowLook.keptTools]
            : beside
            ? [RowLook.toolsBeside, if (!_opens) RowLook.waiting]
            : [
                RowLook.tools,
                rightToLeft ? RowLook.atLeft : RowLook.atRight,
                ground,
                if (!_opens) RowLook.waiting,
              ],
        children: [
          ...widget.tools,
          if (waits) const StyledBox(styles: [RowLook.tool]),
          if (hasMenu)
            ArcaneDropdownMenu(
              trigger: IconButton(
                icon: ArcaneIcon.ellipsis(size: IconSize.sm),
                tooltip: widget.menuLabel(widget.name),
              ),
              menuLabel: widget.name,
              alignment: _spot == null
                  ? DropdownAlignment.right
                  : DropdownAlignment.left,
              isOpen: _spot == null ? null : true,
              at: _spot,
              onOpenChange: _menuTurned,
              items: [for (final ArcaneMenuItem item in menu) _resolved(item)],
            ),
        ],
      ),
    ];
  }
}

/// The keys of a shortcut, each on a cap of its own.
class WorkKeys extends StatelessWidget {
  final List<String> keys;
  const WorkKeys(this.keys, {super.key});

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    return StyledBox(
      tag: BoxTag.span,
      styles: const [
        BoxStyle(
          display: BoxDisplay.inlineFlex,
          columnGap: Length.px(3),
          shrink: 0,
        ),
      ],
      children: [
        for (final String key in keys)
          StyledBox.text(
            key,
            tag: BoxTag.kbd,
            styles: [
              const BoxStyle(
                display: BoxDisplay.inlineFlex,
                align: BoxAlign.center,
                justify: BoxAlign.center,
                minWidth: Length.px(17),
                height: Length.max([Length.px(17), Length.rem(17 / 16)]),
                padding: Insets.symmetric(horizontal: Length.px(4)),
                corners: BoxCorners.all(Length.px(4)),
                fontSize: Length.rem(11 / 16),
              ),
              BoxStyle(
                color: c.muted,
                border: BoxLines.all(BoxLine(1, c.border)),
              ),
            ],
          ),
      ],
    );
  }
}
