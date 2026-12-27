import 'dart:async';
import 'dart:math' as math;

import 'package:arcane_ui/src/area_layer.dart';
import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';

/// One row of a [WorkSuggest].
class WorkMatch<T> {
  final T value;
  final String name;

  /// A second line, such as the id behind the name.
  final String? note;

  /// A few words at the end of the row, such as the kind.
  final String? detail;

  /// A picture before the name, up to 24 pixels high.
  final Widget? leading;

  /// The heading that the row stands under. Rows of a group follow each other.
  final String? group;

  /// Whether the list stays open for what comes after this one, such as what
  /// is in a folder. The app puts the choice into the text and finds the next
  /// matches in one go.
  final bool keepsOpen;
  const WorkMatch(
    this.value,
    this.name, {
    this.note,
    this.detail,
    this.leading,
    this.group,
    this.keepsOpen = false,
  });
}

/// Hands its keys and what a screen reader has to know to the field that the
/// list belongs to. The keys come before those of the field itself.
typedef WorkSuggestField = Widget Function(
  KeyHandler onKey,
  BoxSemantics semantics,
);

/// A list of matches for what the reader types, at the caret of a
/// [CaretField] or under a whole field.
///
/// The app finds the [matches] and puts the chosen one into the text. Arrow
/// keys move in the list, Enter and Tab take a match, Escape closes the list.
class WorkSuggest<T> extends StatefulWidget {
  /// What the list holds, for a screen reader, such as `Items`.
  final String label;

  /// In the order to show, best first. The list shows the first
  /// [WorkSuggest.most] of them, and closes when there are none.
  final List<WorkMatch<T>> matches;

  /// The word that the matches are for. After Escape or a choice the list
  /// stays closed until the reader changes it.
  final String word;
  final ValueChanged<T> onChosen;

  /// Runs when the reader asks for the list with Control and Space, or with the
  /// arrow down under a whole field. The app can then find [matches] where it
  /// offers none by itself.
  final VoidCallback? onAsked;

  /// Stands in the list when the reader has asked for it and there are no
  /// matches. Without it the list stays closed.
  final String? emptyLabel;

  /// Where the list opens, such as `() => control.area` for a [CaretControl].
  /// Null puts it under the field, and at least as wide.
  final BoxArea? Function()? at;

  /// Whether Enter and Tab take the first match without an arrow key before,
  /// once the reader has typed something. Without it a field also takes words
  /// that no match has.
  final bool takesFirst;

  /// Says how many there are when the list opens.
  final String Function(int count) countLabel;
  final WorkSuggestField builder;
  const WorkSuggest({
    required this.label,
    required this.matches,
    required this.word,
    required this.onChosen,
    required this.builder,
    this.at,
    this.onAsked,
    this.emptyLabel,
    this.takesFirst = true,
    this.countLabel = _count,
    super.key,
  });

  static const int most = 100;
  static String _count(int count) => count == 1 ? '1 match' : '$count matches';

  @override
  State<WorkSuggest<T>> createState() => _WorkSuggestState<T>();
}

class _WorkSuggestState<T> extends State<WorkSuggest<T>> {
  final String _id = freshId('suggest');
  bool _focused = false, _closed = false;

  /// Whether the reader has typed or asked for the list since the focus came.
  /// Until then the Tab key only passes through the field.
  bool _asked = false;

  /// Whether a key asked for the list, and nothing was typed since.
  bool _requested = false;

  /// While the app puts a choice into the text.
  Timer? _choosing;
  late int _active = _first;
  int get _first => widget.takesFirst && _asked ? 0 : -1;

  bool get _shows => _focused && !_closed;
  bool get _open => _shows && widget.matches.isNotEmpty;

  /// What to say instead of the matches that somebody has asked for.
  String? get _nothing =>
      _shows && _requested && widget.matches.isEmpty ? widget.emptyLabel : null;
  int get _length => math.min(widget.matches.length, WorkSuggest.most);

  @override
  void dispose() => _choosing?.cancel();

  @override
  void didUpdateWidget(WorkSuggest<T> oldWidget) {
    if (widget.word != oldWidget.word) {
      _requested = false;
      if (_choosing == null) _closed = false;
      if (_focused && !_asked) {
        _asked = true;
        _active = _first;
      }
    }
    if (!_sameMatches(oldWidget.matches)) _active = _first;
  }

  bool _sameMatches(List<WorkMatch<T>> before) {
    final List<WorkMatch<T>> now = widget.matches;
    if (identical(before, now)) return true;
    if (before.length != now.length) return false;
    for (int i = 0; i < _length; i++) {
      if (before[i].value != now[i].value) return false;
    }
    return true;
  }

  void _focus(bool on) => setState(() {
    _focused = on;
    if (on) return;
    _closed = _asked = _requested = false;
    _active = _first;
  });

  void _choose(int index) {
    final WorkMatch<T> match = widget.matches[index];
    _choosing?.cancel();
    _choosing = match.keepsOpen
        ? null
        : Timer(const Duration(milliseconds: 100), () => _choosing = null);
    setState(() {
      _closed = !match.keepsOpen;
      _requested = false;
    });
    widget.onChosen(match.value);
  }

  void _move(int to) {
    setState(() => _active = to);
    PageWindow.of(context).reveal('$_id-$to', nearest: true);
  }

  bool _onKey(KeyPress press) {
    final bool plain =
        !press.control && !press.alt && !press.meta && !press.shift;
    if (_nothing != null) {
      if (press.key != BoxKey.escape) return false;
      setState(() => _closed = true);
      return true;
    }
    if (!_open) {
      final bool asks =
          press.key == BoxKey.space && press.control ||
          press.key == BoxKey.arrowDown && plain && widget.at == null;
      final bool answers =
          widget.matches.isNotEmpty ||
          widget.onAsked != null ||
          widget.emptyLabel != null;
      if (!asks || !answers) return false;
      setState(() {
        _closed = false;
        _asked = _requested = true;
        _active = _first;
      });
      widget.onAsked?.call();
      return true;
    }
    // A list whose caret is out of sight is not on screen.
    if (!plain || widget.at != null && widget.at!() == null) return false;
    final int count = _length;
    switch (press.key) {
      case BoxKey.arrowDown:
        _move((_active + 1) % count);
      case BoxKey.arrowUp:
        _move(_active <= 0 ? count - 1 : _active - 1);
      case BoxKey.pageDown:
        _move(math.min(_active + 8, count - 1));
      case BoxKey.pageUp:
        _move(math.max(_active - 8, 0));
      case BoxKey.enter || BoxKey.tab when _active >= 0:
        _choose(_active);
      case BoxKey.escape:
        setState(() => _closed = true);
      case _:
        return false;
    }
    return true;
  }

  static const BoxStyle _place = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    grow: 1,
    minWidth: Length.zero,
    minHeight: Length.zero,
  );
  static const BoxStyle _list = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    minWidth: Length.px(220),
    maxWidth: Length.px(440),
    minHeight: Length.zero,
    maxHeight: Length.px(292),
    padding: Insets.all(Length.px(4)),
    corners: BoxCorners.all(Length.px(4)),
    overflowY: BoxOverflow.auto,
    overflowX: BoxOverflow.hidden,
    holdsScrollY: true,
    fontSize: Length.rem(13 / 16),
    leading: 1.25,
    on: [BoxOn(FieldStyles.touch, BoxStyle(fontSize: FieldStyles.touchText))],
  );
  static const BoxStyle _wide = BoxStyle(maxWidth: Length.none);
  static const BoxStyle _empty = BoxStyle(
    padding: Insets.symmetric(horizontal: Length.px(8), vertical: Length.px(5)),
  );
  static const BoxStyle _group = BoxStyle(
    padding: Insets.only(
      left: Length.px(8),
      right: Length.px(8),
      top: Length.px(6),
      bottom: Length.px(3),
    ),
    fontSize: Length.rem(12 / 16),
    weight: 600,
    shrink: 0,
  );
  static const BoxStyle _row = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(8),
    shrink: 0,
    minHeight: Length.px(WorkSize.row),
    padding: Insets.symmetric(horizontal: Length.px(8), vertical: Length.px(3)),
    corners: BoxCorners.all(Length.px(4)),
    cursor: BoxCursor.pointer,
    textPicking: TextPicking.none,
    on: [
      BoxOn(FieldStyles.touch, BoxStyle(minHeight: Length.px(44))),
      // The ground is gone there.
      BoxOn(
        BoxWhen.all([BoxWhen.forcedColors, BoxWhen.selected]),
        BoxStyle(outline: BoxLine(2, TextInk()), outlineGap: -2),
      ),
    ],
  );
  static const BoxStyle _words = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    grow: 1,
    minWidth: Length.zero,
  );
  static const BoxStyle _line = BoxStyle(
    display: BoxDisplay.block,
    whiteSpace: WhiteSpace.nowrap,
    overflowX: BoxOverflow.hidden,
    ellipsis: true,
  );
  static const BoxStyle _small = BoxStyle(fontSize: Length.rem(12 / 16));
  static const BoxStyle _detail = BoxStyle(
    shrink: 0,
    fontSize: Length.rem(12 / 16),
  );

  Widget _rowOf(int index, FieldLook look) {
    final WorkMatch<T> match = widget.matches[index];
    final bool active = index == _active;
    return StyledBox(
      id: '$_id-$index',
      semantics: BoxSemantics(role: BoxRole.option, selected: active),
      onTap: () => _choose(index),
      styles: [_row, active ? look.chosen : look.hovered],
      children: [
        ?match.leading,
        StyledBox(
          styles: const [_words],
          children: [
            StyledBox.text(
              match.name,
              styles: const [_line],
              reading: BoxReading.ofText,
            ),
            if (match.note case final String note)
              StyledBox.text(
                note,
                styles: [_line, _small, look.muted],
                reading: BoxReading.ofText,
              ),
          ],
        ),
        if (match.detail case final String detail)
          StyledBox.text(detail, styles: [_detail, look.muted]),
      ],
    );
  }

  List<Widget> _rows(FieldLook look) {
    final List<Widget> all = [];
    List<Widget> rows = all;
    String? group;
    for (int i = 0; i < _length; i++) {
      final String? next = widget.matches[i].group;
      if (next != group) {
        group = next;
        rows = next == null ? all : [];
        if (next != null) {
          all.add(
            StyledBox(
              semantics: BoxSemantics(role: BoxRole.group, label: next),
              styles: const [BoxStyle(shrink: 0)],
              children: rows,
            ),
          );
          rows.add(
            StyledBox.text(
              next,
              tag: BoxTag.div,
              semantics: BoxSemantics.decoration,
              styles: [_group, look.muted],
            ),
          );
        }
      }
      rows.add(_rowOf(i, look));
    }
    return all;
  }

  @override
  Widget build(BuildContext context) {
    final FieldLook look = FieldLook(WorkColors.of(context));
    final PageWindow window = PageWindow.of(context);
    final BoxArea? Function()? at = widget.at;
    final bool under = at == null, open = _open;
    final String? nothing = _nothing;
    return StyledBox(
      id: _id,
      onFocus: _focus,
      styles: const [_place],
      children: [
        widget.builder(
          _onKey,
          BoxSemantics(
            // A text of several lines stays a text for a screen reader.
            role: under ? BoxRole.combobox : null,
            expanded: under ? open : null,
            popup: under ? BoxPopup.listbox : null,
            controls: open ? '$_id-list' : null,
            activeChild: open && _active >= 0 ? '$_id-$_active' : null,
          ),
        ),
        StyledBox(
          semantics: const BoxSemantics(role: BoxRole.status),
          styles: const [BoxStyle.spokenOnly],
          children: [
            if (open) TextRun(widget.countLabel(_length)),
            if (nothing != null) TextRun(nothing),
          ],
        ),
        if (open || nothing != null)
          AreaLayer(
            area: at ?? () => window.areaOf(_id),
            spans: under,
            keepsFocus: true,
            child: StyledBox(
              id: '$_id-list',
              // The status beside the field reads the sentence.
              semantics: open
                  ? BoxSemantics(role: BoxRole.listbox, label: widget.label)
                  : BoxSemantics.decoration,
              styles: [
                _list,
                if (under) _wide,
                look.floating,
                FieldLook.appears,
              ],
              children: [
                if (nothing != null)
                  StyledBox.text(nothing, styles: [_empty, look.muted])
                else
                  ..._rows(look),
              ],
            ),
          ),
      ],
    );
  }
}
