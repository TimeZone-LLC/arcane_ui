import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/fields.dart' show ArcaneFieldScope;
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';
import 'package:arcane_ui/src/workbench/page.dart';
import 'package:arcane_ui/src/workbench/row_look.dart';
import 'package:arcane_ui/src/workbench/row_name.dart';
import 'package:arcane_ui/src/workbench/shine.dart';
import 'package:arcane_ui/src/workbench/states.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// A mark that shows a sentence about the setting beside it, and leads to the
/// page that explains it.
class WorkTip extends StatelessWidget {
  final String text;

  /// Opens in a new tab.
  final String? href;
  const WorkTip(this.text, {this.href, super.key}) : _overWords = false;
  const WorkTip._afterWords(this.text, {this.href}) : _overWords = true;

  /// Whether the room for a finger lies over the end of the words before it.
  final bool _overWords;

  /// The mark has a control on either side, so only the room above and below
  /// it is free.
  static const double _size = 18;
  static const BoxStyle _touch = BoxStyle(
    width: Length.px(RowLook.touch),
    height: Length.px(RowLook.touch),
    margin: Insets.symmetric(vertical: Length.px((_size - RowLook.touch) / 2)),
  );
  static const BoxStyle _touchWords = BoxStyle(
    on: [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(
          margin: Insets.only(start: Length.px(_size - RowLook.touch)),
          padding: Insets.only(start: Length.px(RowLook.touch - _size)),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    return ArcaneTooltip(
      text: text,
      child: StyledBox(
        tag: href == null ? BoxTag.span : BoxTag.a,
        href: href,
        newTab: href != null,
        tabIndex: href == null ? 0 : null,
        semantics: BoxSemantics(
          role: href == null ? BoxRole.note : null,
          label: text,
        ),
        styles: [
          const BoxStyle(
            display: BoxDisplay.inlineFlex,
            align: BoxAlign.center,
            justify: BoxAlign.center,
            width: Length.px(_size),
            height: Length.px(_size),
            shrink: 0,
            corners: BoxCorners.all(Length.px(4)),
            on: [BoxOn(BoxWhen.coarsePointer, _touch)],
          ),
          if (_overWords) _touchWords,
        ],
        children: [
          Icon.catalogue(ArcaneIcon.info, size: IconSize.xs, tint: c.muted),
        ],
      ),
    );
  }
}

class _Table extends InheritedWidget {
  final int depth;
  final bool odd;
  const _Table({
    required this.depth,
    required this.odd,
    required super.child,
    super.key,
  });
  @override
  bool updateShouldNotify(_Table oldWidget) =>
      depth != oldWidget.depth || odd != oldWidget.odd;
}

/// Settings under each other, with a stripe on every second one.
class WorkProperties extends StatelessWidget {
  final List<Widget> children;

  /// How far the settings are inside another one.
  final int depth;
  const WorkProperties({required this.children, this.depth = 0, super.key});

  /// Names the table for the widths at which its rows change.
  static const String container = 'work-properties';

  @override
  Widget build(BuildContext context) => StyledBox(
    styles: const [
      BoxStyle(
        display: BoxDisplay.flex,
        direction: FlexDirection.column,
        container: container,
        shrink: 0,
      ),
    ],
    children: [
      for (final (int index, Widget child) in children.indexed)
        _Table(key: child.key, depth: depth, odd: index.isOdd, child: child),
    ],
  );
}

/// The name of a setting and its control in one row of [WorkProperties].
///
/// The fields of a workbench in the [control] take the [label] as their name.
class WorkProperty extends StatefulWidget {
  final String label;

  /// For a search or a problem that leads to the setting. The row takes the
  /// focus with it.
  final String? id;

  /// The id of the control, so a press on the name goes there.
  final String? controlId;
  final Widget control;

  /// Small buttons after the control, such as one that opens a list.
  final List<Widget> tools;

  /// A sentence for what the name cannot say.
  final String? tip;

  /// The page that says more than [tip].
  final String? tipHref;

  /// What is wrong with the value, and what may be wrong with it.
  final String? problem, warning;

  /// What is worth knowing about the value, such as the default it follows.
  final String? note;

  /// Gives the setting its default again. Null while it has it.
  final VoidCallback? onReset;

  /// The button for that, at the setting with that name.
  final String Function(String name) resetLabel;

  /// Whether the value was set here instead of coming from a default. It shows
  /// as a mark with the name [changedLabel].
  final bool changed;
  final String changedLabel;

  /// Lights the row once each time it changes to a new value that is not null.
  final Object? lit;

  /// Gives the control the whole width under the name.
  final bool wide;
  const WorkProperty({
    required this.label,
    required this.control,
    this.id,
    this.controlId,
    this.tools = const [],
    this.tip,
    this.tipHref,
    this.problem,
    this.warning,
    this.note,
    this.onReset,
    this.resetLabel = _resets,
    this.changed = false,
    this.changedLabel = 'Set here',
    this.lit,
    this.wide = false,
    super.key,
  });

  static String _resets(String name) => 'Reset $name';

  @override
  State<WorkProperty> createState() => _WorkPropertyState();
}

class _WorkPropertyState extends State<WorkProperty> {
  /// Links the sentences under a control that has no id of its own.
  late final String _own = freshId('property');

  static const BoxWhen _tight = BoxWhen.boxAtMost(
    Length.px(300),
    container: WorkProperties.container,
  );
  static const BoxStyle _row = BoxStyle(
    position: BoxPosition.relative,
    layer: 0,
    display: BoxDisplay.flex,
    wrap: true,
    columnGap: Length.px(10),
    rowGap: Length.px(3),
    align: BoxAlign.center,
    minHeight: Length.px(34),
    padding: Insets.symmetric(
      horizontal: Length.px(WorkSize.inset),
      vertical: Length.px(3),
    ),
    on: [BoxOn(_tight, _stacked)],
  );
  static const BoxStyle _stacked = BoxStyle(
    padding: Insets.symmetric(vertical: Length.px(6)),
  );

  /// Two of five parts of the row, or as much as the longest word takes. The
  /// control goes to the next line where that leaves it too little.
  static const BoxStyle _name = BoxStyle(
    position: BoxPosition.relative,
    display: BoxDisplay.flex,
    wrap: true,
    align: BoxAlign.center,
    columnGap: Length.px(4),
    grow: 2,
    basis: Length.zero,
    minWidth: Length.minContent,
    minHeight: Length.px(20),
    on: [BoxOn(_tight, _alone)],
  );
  static const BoxStyle _alone = BoxStyle(
    basis: Length.full,
    minWidth: Length.zero,
  );

  /// The marks follow the words, and go below the longest one where it takes
  /// the line.
  static const BoxStyle _words = BoxStyle(
    grow: 1,
    basis: Length.minContent,
    minWidth: Length.zero,
    maxWidth: Length.maxContent,
  );

  /// Only a word that is wider than any row of that width breaks.
  static const BoxStyle _word = BoxStyle(
    display: BoxDisplay.block,
    maxWidth: Length.px(280),
    wordBreaking: WordBreaking.breakWord,
    on: [
      BoxOn(
        BoxWhen.boxAtLeast(Length.px(700), container: WorkProperties.container),
        BoxStyle(maxWidth: Length.px(600)),
      ),
    ],
  );
  static const BoxStyle _control = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    rowGap: Length.px(4),
    grow: 3,
    basis: Length.zero,
    minWidth: Length.px(140),
    on: [BoxOn(_tight, _alone)],
  );
  static const BoxStyle _line = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.start,
    columnGap: Length.px(4),
    minWidth: Length.zero,
  );

  /// Tools stand in the middle of the first line of the control.
  static const BoxStyle _lineHigh = BoxStyle(
    minHeight: Length.px(WorkSize.row),
    on: [
      BoxOn(
        FieldStyles.touch,
        BoxStyle(minHeight: Length.px(FieldStyles.touchHeight)),
      ),
    ],
  );
  static const BoxStyle _tools = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(4),
    shrink: 0,
  );
  static const BoxStyle _field = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    justify: BoxAlign.center,
    grow: 1,
    basis: Length.zero,
    minWidth: Length.zero,
  );

  /// Keeps a control that is too wide from the tools beside it. The edge leaves
  /// room for a focus ring.
  static const BoxStyle _cut = BoxStyle(
    overflowX: BoxOverflow.clip,
    padding: Insets.symmetric(horizontal: Length.px(3)),
    margin: Insets.symmetric(horizontal: Length.px(-3)),
  );

  /// The mark lies in the space before the name, so nothing moves for it.
  static const BoxStyle _changed = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.zero,
    bottom: Length.zero,
    width: Length.px(WorkSize.inset),
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
  );
  static const BoxStyle _changedLeft = BoxStyle(
    left: Length.px(-WorkSize.inset),
  );
  static const BoxStyle _changedRight = BoxStyle(
    right: Length.px(-WorkSize.inset),
  );
  static const BoxStyle _small = BoxStyle(
    width: Length.px(5),
    height: Length.px(5),
  );
  static const BoxStyle _note = BoxStyle(
    fontSize: Length.rem(12 / 16),
    leading: 1.35,
    wordBreaking: WordBreaking.anywhere,
  );

  Widget _mark(BuildContext context, RowLook look) => StyledBox(
    title: widget.changedLabel,
    semantics: BoxSemantics(role: BoxRole.img, label: widget.changedLabel),
    styles: [
      _changed,
      WorkReading.isRightToLeft(context) ? _changedRight : _changedLeft,
    ],
    children: [
      StyledBox(styles: [RowLook.dot, _small, look.lit]),
    ],
  );

  Widget _sentence(String text, BoxStyle ink, String id, {BoxRole? role}) =>
      StyledBox.text(
        text,
        id: id,
        semantics: BoxSemantics(role: role),
        styles: [_note, ink],
      );

  @override
  Widget build(BuildContext context) {
    final RowLook look = RowLook.of(context);
    final _Table? table = context.dependOnInheritedWidgetOfExactType<_Table>();
    final WorkProperty(
      :String label,
      :String? id,
      :String? controlId,
      :String? tip,
      :VoidCallback? onReset,
      :String? problem,
      :String? warning,
      :String? note,
      :List<Widget> tools,
    ) = widget;
    final String base = controlId ?? id ?? _own;
    final Map<String, String> said = {
      if (problem != null) '$base-problem': problem,
      if (warning != null) '$base-warning': warning,
      if (note != null) '$base-note': note,
    };
    return StyledBox(
      id: id,
      // The name leads to a control with an id. Any other is heard in a group
      // with that name.
      semantics: id == null && controlId != null
          ? const BoxSemantics()
          : BoxSemantics(role: BoxRole.group, label: label),
      styles: [
        _row,
        if (widget.wide) _stacked,
        look.stripe(table?.depth ?? 0, odd: table?.odd ?? false),
      ],
      children: [
        StyledBox(
          styles: [_name, if (widget.wide) _alone],
          children: [
            if (widget.changed) _mark(context, look),
            StyledBox(
              tag: controlId == null ? BoxTag.span : BoxTag.label,
              labelFor: controlId,
              styles: const [_words],
              children: [
                StyledBox.text(label, styles: const [_word]),
              ],
            ),
            if (tip != null) WorkTip._afterWords(tip, href: widget.tipHref),
            if (onReset != null)
              IconButton(
                icon: ArcaneIcon.rotateCcw(size: IconSize.sm),
                tooltip: widget.resetLabel(label),
                size: ButtonSize.iconSm,
                onPressed: onReset,
              ),
          ],
        ),
        StyledBox(
          styles: [_control, if (widget.wide) _alone],
          children: [
            StyledBox(
              styles: const [_line],
              children: [
                StyledBox(
                  styles: [
                    _field,
                    if (tools.isNotEmpty) ...const [_lineHigh, _cut],
                  ],
                  children: [
                    FieldScope(
                      label: label,
                      describedBy: idsOf(said.keys),
                      wrong: problem != null,
                      child: ArcaneFieldScope.row(
                        control: widget.control,
                        controlId: controlId,
                        fallbackId: '$base-control',
                        said: said,
                        invalid: problem != null,
                        disabled:
                            ArcaneFieldScope.maybeOf(context)?.disabled ??
                            false,
                      ),
                    ),
                  ],
                ),
                if (tools.isNotEmpty)
                  StyledBox(styles: const [_tools, _lineHigh], children: tools),
              ],
            ),
            if (problem != null)
              _sentence(
                problem,
                look.inks[WorkTone.problem]!,
                '$base-problem',
                role: BoxRole.alert,
              ),
            if (warning != null)
              _sentence(
                warning,
                look.inks[WorkTone.warning]!,
                '$base-warning',
                role: BoxRole.status,
              ),
            if (note != null) _sentence(note, look.muted, '$base-note'),
          ],
        ),
        RowShine(widget.lit),
      ],
    );
  }
}

/// Settings that belong together under a name that folds them away.
class WorkGroup extends StatefulWidget {
  final String label;

  /// Of the button with the name, which takes the focus.
  final String? id;
  final bool open;
  final ValueChanged<bool> onToggle;

  /// A few words on what is inside, while it is folded.
  final String? summary;

  /// How many of the settings inside are set. Null and 0 show nothing.
  final int? count;
  final String Function(int count) countLabel;

  /// A sentence for what the name cannot say, and the page that says more.
  final String? tip, tipHref;

  /// Lets the reader change the name in place with F2.
  final ValueChanged<String>? onRename;

  /// Starts that each time it changes to a new value that is not null, such as
  /// for an item in a menu.
  final Object? renames;

  /// What the field for the new name is called.
  final String renameLabel;

  /// Marks and tools at the end of the name.
  final List<Widget> marks, tools;

  /// Built only while the group is open.
  final Widget Function() builder;
  const WorkGroup({
    required this.label,
    required this.open,
    required this.onToggle,
    this.id,
    this.summary,
    this.count,
    this.countLabel = _set,
    this.tip,
    this.tipHref,
    this.onRename,
    this.renames,
    this.renameLabel = 'Name',
    this.marks = const [],
    this.tools = const [],
    required this.builder,
    super.key,
  });

  static String _set(int count) => '$count set';

  @override
  State<WorkGroup> createState() => _WorkGroupState();
}

class _WorkGroupState extends State<WorkGroup> {
  late final String _made = freshId('group');
  bool _renaming = false;

  /// Stands for the content, which stays the same under a new name.
  late String _content = widget.label;
  String? _given;

  @override
  void didUpdateWidget(WorkGroup oldWidget) {
    if (widget.label != oldWidget.label) {
      if (widget.label != _given) _content = widget.label;
      _given = null;
    }
    if (widget.renames != oldWidget.renames && widget.renames != null) {
      _renaming = widget.onRename != null;
    }
  }

  bool _onKey(KeyPress press) {
    if (press.key != BoxKey.f2 || widget.onRename == null) return false;
    setState(() => _renaming = true);
    return true;
  }

  void _renamed(String? name) {
    if (mounted) setState(() => _renaming = false);
    if (name == null) return;
    _given = name;
    widget.onRename?.call(name);
  }

  static const BoxStyle _bar = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    minHeight: Length.px(32),
    padding: Insets.symmetric(horizontal: Length.px(4)),
    shrink: 0,
  );
  static const BoxStyle _press = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(6),
    grow: 1,
    basis: Length.zero,
    minWidth: Length.zero,
    minHeight: Length.px(WorkSize.row),
    padding: Insets.symmetric(horizontal: Length.px(6)),
    corners: BoxCorners.all(Length.px(4)),
    textAlign: TextAlign.start,
    cursor: BoxCursor.pointer,
    on: [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(minHeight: Length.px(RowLook.touch)),
      ),
    ],
  );
  static const BoxStyle _name = BoxStyle(
    weight: 600,
    shrink: 0,
    maxWidth: Length.percent(70),
    whiteSpace: WhiteSpace.nowrap,
    overflowX: BoxOverflow.hidden,
    ellipsis: true,
    display: BoxDisplay.block,
  );
  static const BoxStyle _summary = BoxStyle(
    grow: 1,
    basis: Length.zero,
    minWidth: Length.zero,
    whiteSpace: WhiteSpace.nowrap,
    overflowX: BoxOverflow.hidden,
    ellipsis: true,
    display: BoxDisplay.block,
    fontSize: Length.rem(12 / 16),
  );
  static const BoxStyle _count = BoxStyle(
    shrink: 0,
    fontSize: Length.rem(12 / 16),
    tabularFigures: true,
  );
  static const BoxStyle _marks = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(4),
    shrink: 0,
  );

  @override
  Widget build(BuildContext context) {
    final RowLook look = RowLook.of(context);
    final WorkGroup(
      :String label,
      :bool open,
      :String? summary,
      :int? count,
      :String? tip,
      :List<Widget> marks,
    ) = widget;
    final String? id = widget.id ?? (widget.onRename == null ? null : _made);
    final Widget arrow = Icon.catalogue(
      open ? ArcaneIcon.chevronDown : ArcaneIcon.chevronRight,
      size: IconSize.xs,
      tint: look.c.muted,
    );
    return StyledBox(
      tag: BoxTag.section,
      styles: const [
        BoxStyle(
          display: BoxDisplay.flex,
          direction: FlexDirection.column,
          shrink: 0,
        ),
      ],
      children: [
        StyledBox(
          styles: [_bar, look.rule],
          children: [
            if (_renaming)
              StyledBox(
                styles: const [_press],
                children: [
                  arrow,
                  WorkNameField(
                    name: label,
                    label: widget.renameLabel,
                    returnTo: id,
                    onDone: _renamed,
                  ),
                ],
              )
            else
              StyledBox(
                id: id,
                tag: BoxTag.button,
                onTap: () => widget.onToggle(!open),
                onKey: _onKey,
                semantics: BoxSemantics(expanded: open),
                styles: [_press, look.plain.$1],
                children: [
                  arrow,
                  StyledBox.text(
                    label,
                    styles: const [_name],
                    // A name of the page begins on its side, also with a
                    // word such as HUD.
                    reading: widget.onRename == null ? null : BoxReading.ofText,
                  ),
                  StyledBox(
                    tag: BoxTag.span,
                    styles: [_summary, look.muted],
                    children: [if (!open && summary != null) TextRun(summary)],
                  ),
                  if (count != null && count > 0)
                    StyledBox.text(
                      widget.countLabel(count),
                      styles: [_count, look.muted],
                    ),
                  if (marks.isNotEmpty)
                    StyledBox(styles: const [_marks], children: marks),
                ],
              ),
            if (tip != null) WorkTip(tip, href: widget.tipHref),
            ...widget.tools,
          ],
        ),
        if (open) WorkFade(show: _content, child: widget.builder()),
      ],
    );
  }
}
