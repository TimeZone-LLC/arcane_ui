import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/caret_field.dart';
import 'package:arcane_ui/src/caret_text.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/code_edit.dart';
import 'package:arcane_ui/src/workbench/code_find.dart';
import 'package:arcane_ui/src/workbench/coloring.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';
import 'package:arcane_ui/src/workbench/field_scope.dart';
import 'package:arcane_ui/src/workbench/reason.dart';
import 'package:meta/meta.dart';

/// Something that is wrong at a place in a [WorkCode].
@immutable
class WorkProblem {
  final String message;
  final WorkTone tone;

  /// Places in the text, from 0. A line break counts as one letter.
  final int? start, end;

  /// Counted from 1, as in the messages of a compiler.
  final int? line, column;
  const WorkProblem(
    this.message, {
    required int this.start,
    this.end,
    this.tone = WorkTone.problem,
  }) : line = null,
       column = null;

  /// Marks the word at or after [column], or the whole line.
  const WorkProblem.at(
    this.message, {
    required int this.line,
    this.column,
    this.tone = WorkTone.problem,
  }) : start = null,
       end = null;

  static final RegExp _word = RegExp(r'\w+|[^\s\w]');
  static final RegExp _string = RegExp(r'"(?:[^"\\\n]|\\.)*"');
  static final RegExp _blank = RegExp(r'[^\S\n]*');

  /// The part of [text] that it marks. A place beyond the end marks the end.
  (int, int) placeIn(String text) {
    if (start case final int start) {
      return (
        start.clamp(0, text.length),
        (end ?? start).clamp(0, text.length),
      );
    }
    final List<int> starts = CaretPaint.lineStarts(text);
    final int at = (line! - 1).clamp(0, starts.length - 1);
    final int from = starts[at];
    final int to = at + 1 < starts.length ? starts[at + 1] - 1 : text.length;
    if (column case final int column) {
      final int place = (from + column - 1).clamp(from, to);
      final int word = _blank.matchAsPrefix(text, place)!.end;
      // Before the word all strings are closed, so a quote opens one.
      final bool opens = '"'
          .allMatches(text.substring(from, word))
          .length
          .isEven;
      final int? end =
          (opens ? _string.matchAsPrefix(text, word)?.end : null) ??
          _word.matchAsPrefix(text, word)?.end;
      return end == null ? (place, place) : (word, end);
    }
    final String words = text.substring(from, to);
    return (from + words.length - words.trimLeft().length, to);
  }

  @override
  bool operator ==(Object other) =>
      other is WorkProblem &&
      message == other.message &&
      tone == other.tone &&
      start == other.start &&
      end == other.end &&
      line == other.line &&
      column == other.column;
  @override
  int get hashCode => Object.hash(message, tone, start, end, line, column);
}

/// The words of a [WorkCode].
class WorkCodeWords {
  /// Tells a screen reader how the Tab key leaves the field.
  final String leave;
  final String find, next, previous, close, nothing;

  /// Which of the places found is chosen, from 1.
  final String Function(int at, int count) found;
  const WorkCodeWords({
    this.leave = 'Press Escape and then Tab to leave the field',
    this.find = 'Find',
    this.next = 'Next',
    this.previous = 'Previous',
    this.close = 'Close',
    this.nothing = 'Not found',
    this.found = _found,
  });
  static String _found(int at, int count) => '$at of $count';
}

/// A field for code, with numbered lines and marks where something is wrong.
///
/// Tab moves lines to the right and Shift+Tab back, so Escape and then Tab
/// leaves the field. Ctrl+F or Cmd+F finds words. It reads from the left on
/// every page.
///
/// A [CaretControl] reaches it from outside: `control.goTo(12)` shows a line,
/// and `control.area` is the place for a [WorkSuggest].
class WorkCode extends StatefulWidget {
  final String text;
  final ValueChanged<String> onChanged;

  /// What a screen reader calls the field.
  final String? label;
  final String? id;
  final CaretControl? control;
  final WorkColoring? coloring;

  /// What is wrong. While the reader types, the marks stay with their words
  /// until the next list comes.
  final List<WorkProblem> problems;

  /// The text in which the [problems] were found, if the reader may have typed
  /// on since then.
  final String? checked;

  /// What the Tab key puts in.
  final String indent;

  /// Lets the field grow with its lines up to this number, in a frame of its
  /// own. Null fills the room that is left in a column.
  final int? maxLines;
  final bool readOnly, autofocus;
  final void Function(CaretText value, BoxArea? area)? onCaret;

  /// Follows the letter under a resting pointer, such as to explain a name.
  final void Function(int? offset, BoxArea? area)? onPoint;
  final ValueChanged<bool>? onFocus;

  /// Comes before the keys of the field, such as from a [WorkSuggest].
  final KeyHandler? onKey;
  final BoxSemantics semantics;
  final WorkCodeWords words;
  const WorkCode({
    required this.text,
    required this.onChanged,
    this.label,
    this.id,
    this.control,
    this.coloring,
    this.problems = const [],
    this.checked,
    this.indent = '  ',
    this.maxLines,
    this.readOnly = false,
    this.autofocus = false,
    this.onCaret,
    this.onPoint,
    this.onFocus,
    this.onKey,
    this.semantics = const BoxSemantics(),
    this.words = const WorkCodeWords(),
    super.key,
  });

  @override
  State<WorkCode> createState() => _WorkCodeState();
}

class _WorkCodeState extends State<WorkCode> with MarkReasons<WorkCode> {
  final String _name = freshId('code');
  final CaretControl _own = CaretControl();
  @override
  CaretControl get control => widget.control ?? _own;

  late CodeLines _lines = CodeLines(
    CaretText.plain(widget.text),
    widget.coloring,
  );
  String get _text => _lines.text;

  /// Where the problems are in [_text], each with its tone.
  List<(int, int, WorkProblem)> _places = const [];
  @override
  List<CaretMark> marks = const [];
  WorkColors? _colors;
  (int, int)? _pair;

  bool _focused = false;

  /// Whether the next Tab leaves the field.
  bool _leaves = false;
  late final CodeFind _find = CodeFind(
    onChange: () => setState(() {}),
    control: () => control,
  );

  @override
  void initState() => _check();

  @override
  void dispose() => dropReasons();

  @override
  void didUpdateWidget(WorkCode oldWidget) {
    if (widget.coloring != oldWidget.coloring) {
      _lines = CodeLines(_text, widget.coloring);
    }
    // The reader may type ahead of an app that takes its time.
    if (widget.text != oldWidget.text) _follow(CaretText.plain(widget.text));
    if (widget.checked != oldWidget.checked ||
        !_sameProblems(oldWidget.problems)) {
      _check();
    }
  }

  bool _sameProblems(List<WorkProblem> before) {
    if (identical(before, widget.problems)) return true;
    if (before.length != widget.problems.length) return false;
    for (int i = 0; i < before.length; i++) {
      if (before[i] != widget.problems[i]) return false;
    }
    return true;
  }

  void _check() {
    final String from = CaretText.plain(widget.checked ?? widget.text);
    _places = [
      for (final WorkProblem problem in widget.problems)
        switch (problem.placeIn(from)) {
          (final int start, final int end) => (start, end, problem),
        },
    ];
    if (from != _text) _move(CaretEdit.between(from, _text));
    _colors = null;
  }

  void _move(CaretEdit edit) => _places = [
    for (final (int start, int end, WorkProblem problem) in _places)
      switch (edit.movedPart(start, end)) {
        (final int start, final int end) => (start, end, problem),
      },
  ];

  void _follow(String next, {int? caret}) {
    if (next == _text) return;
    final CaretEdit edit = CaretEdit.between(_text, next, caret: caret);
    _lines.follow(next, edit);
    _move(edit);
    _colors = null;
    _pair = null;
    _find.follow(next);
  }

  /// Marks have colors, so they wait for a build.
  void _mark(WorkColors c) {
    if (_colors == c) return;
    _colors = c;
    marks = [
      for (final (int start, int end, WorkProblem problem) in _places)
        CaretMark(start, end, problem.message, tone: c.inkOf(problem.tone)),
    ];
  }

  void _onChanged(CaretText now) {
    setState(() => _follow(now.text, caret: now.end));
    widget.onChanged(now.text);
  }

  void _onCaret(CaretText now, BoxArea? area) {
    final (int, int)? pair = now.hasSelection
        ? null
        : _lines.brackets(now.caret);
    if (pair != _pair) setState(() => _pair = pair);
    caretMoved(now);
    widget.onCaret?.call(now, area);
  }

  bool _onKey(KeyPress press) {
    if (widget.onKey?.call(press) ?? false) return true;
    if (CodeFind.asks(press)) {
      _find.open(PageWindow.of(context), _name, _text, control.value);
      return true;
    }
    if (press.key == BoxKey.escape) return _escape();
    if (press.key == BoxKey.other && press.character == null) return false;
    final bool leaves = _leaves;
    _leaves = false;
    if (press.control || press.alt || press.meta || widget.readOnly) {
      return false;
    }
    final CaretText? now = control.value;
    if (now == null) return false;
    switch (press.key) {
      case BoxKey.tab when !leaves:
        control.edit(indentCode(now, widget.indent, out: press.shift));
      case BoxKey.enter when !press.shift:
        control.edit(breakCode(now, widget.indent));
      case _:
        return false;
    }
    return true;
  }

  bool _escape() {
    if (_find.isOpen) {
      _find.close();
      return true;
    }
    if (hideReason()) return true;
    if (_leaves || widget.readOnly) return false;
    return _leaves = true;
  }

  List<CaretInk> _inks(int line, String text, WorkColors c) {
    final List<CaretInk> inks = _lines.inks(line, c);
    if (!_find.isOpen || line >= _lines.length) return inks;
    return [...inks, ..._find.inks(_lines.starts[line], text, c)];
  }

  /// The worse of two marks in a line wins.
  Map<int, Color> _flags() {
    final Map<int, WorkTone> tones = {};
    for (final (int start, _, WorkProblem problem) in _places) {
      final int line = _lines.lineAt(start);
      final WorkTone tone = problem.tone;
      if (tone.index > (tones[line]?.index ?? -1)) tones[line] = tone;
    }
    return {
      for (final MapEntry(key: int line, value: WorkTone tone) in tones.entries)
        line: _colors!.inkOf(tone),
    };
  }

  static const BoxStyle _place = BoxStyle(
    position: BoxPosition.relative,
    layer: 0,
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    minWidth: Length.zero,
  );
  static const BoxStyle _fills = BoxStyle(
    grow: 1,
    basis: Length.zero,
    minHeight: Length.zero,
  );

  /// Lies over the numbers, which would cover a line of the field itself.
  static const BoxStyle _ring = BoxStyle(
    position: BoxPosition.absolute,
    top: Length.zero,
    right: Length.zero,
    bottom: Length.zero,
    left: Length.zero,
    layer: 2,
    catchesPointer: false,
  );
  static const BoxStyle _box = BoxStyle(
    leading: 1.55,
    padding: Insets.symmetric(vertical: Length.px(6)),
    outline: BoxLine.none,
  );

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    final FieldLook look = FieldLook(c);
    final FieldScope? scope = FieldScope.of(context);
    final bool framed = widget.maxLines != null;
    final bool wrong = scope?.wrong ?? false;
    _mark(c);
    return StyledBox(
      styles: [_place, if (!framed) _fills],
      children: [
        CaretField(
          control: control,
          text: _text,
          multiline: true,
          wraps: false,
          maxLines: widget.maxLines,
          reading: BoxReading.leftToRight,
          tabWidth: widget.indent == '\t' ? 4 : widget.indent.length,
          id: widget.id ?? '$_name-text',
          semantics: saying(
            widget.semantics,
            label: widget.label ?? scope?.label,
            describedBy: idsOf([
              scope?.describedBy,
              if (!widget.readOnly) '$_name-leave',
            ]),
            invalid:
                wrong ||
                widget.problems.any(
                  (problem) => problem.tone == WorkTone.problem,
                ),
          ),
          inks: [
            if (_pair case (final int one, final int other)) ...[
              CaretInk(one, one + 1, ground: c.selected, color: c.ink),
              CaretInk(other, other + 1, ground: c.selected, color: c.ink),
            ],
          ],
          lineInks: (line, text) => _inks(line, text, c),
          marks: marks,
          gutter: CaretGutter(
            ink: c.muted,
            active: c.ink,
            ground: c.inset,
            flags: _flags(),
          ),
          readOnly: widget.readOnly,
          autofocus: widget.autofocus,
          onChanged: _onChanged,
          onCaret: _onCaret,
          onPoint: marks.isEmpty && widget.onPoint == null
              ? null
              : (at, area) {
                  pointAt(at);
                  widget.onPoint?.call(at, area);
                },
          onFocus: (on) {
            setState(() => _focused = on);
            _leaves = false;
            if (!on) hideReason();
            widget.onFocus?.call(on);
          },
          onKey: _onKey,
          styles: [
            _box,
            look.code,
            if (framed) ...[
              FieldStyles.frame,
              look.frame(wrong: wrong),
            ] else
              _fills,
            look.codeGround,
          ],
        ),
        if (!widget.readOnly)
          StyledBox.text(
            widget.words.leave,
            id: '$_name-leave',
            styles: const [BoxStyle.spokenOnly],
          ),
        if (_focused && !framed)
          StyledBox(
            semantics: BoxSemantics.decoration,
            styles: [_ring, look.edge],
          ),
        if (_find.isOpen)
          CodeFindBar(find: _find, id: _name, words: widget.words),
        ?reason(context),
      ],
    );
  }
}
