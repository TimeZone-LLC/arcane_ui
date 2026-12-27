import 'package:arcane_ui/src/caret_text.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';

/// What a part of a code is. The colors of the workbench give it its look.
enum WorkInk {
  key,
  string,
  number,

  /// A word of the language, such as `true` or `if`.
  word,

  /// A type, a tag or another name that the language knows.
  name,
  comment,

  /// Brackets, commas and other signs. The brackets among them are matched.
  sign,
}

/// A part of one line, with places in that line.
class WorkSpan {
  final int start, end;
  final WorkInk ink;

  /// Takes the place of the color of the [ink], for a color that the code
  /// itself names.
  final Color? color;
  const WorkSpan(this.start, this.end, this.ink, {this.color});
}

/// Finds the parts of a line. The [before] is what the line above has left
/// open, such as a comment, and null at the first one. The result has the same
/// for the line below. Two of them are compared with `==`.
typedef WorkColoring = ({List<WorkSpan> spans, Object? open}) Function(
  String line,
  Object? before,
);

/// Colors JSON, also with comments.
({List<WorkSpan> spans, Object? open}) jsonColoring(
  String line,
  Object? before,
) {
  final List<WorkSpan> spans = [];
  int at = 0;
  if (before != null) {
    final int end = line.indexOf('*/');
    if (end < 0) {
      return (spans: [WorkSpan(0, line.length, WorkInk.comment)], open: before);
    }
    at = end + 2;
    spans.add(WorkSpan(0, at, WorkInk.comment));
  }
  for (final RegExpMatch token in _json.allMatches(line, at)) {
    final int start = token.start, end = token.end;
    final String text = token[0]!;
    if (token[1] != null) {
      spans.add(WorkSpan(start, end, WorkInk.comment));
      if (text.startsWith('/*') && !(text.length > 3 && text.endsWith('*/'))) {
        return (spans: spans, open: true);
      }
      continue;
    }
    final WorkInk ink = token[2] != null
        ? (_colon.matchAsPrefix(line, end) == null
              ? WorkInk.string
              : WorkInk.key)
        : token[3] != null
        ? WorkInk.number
        : token[4] != null
        ? WorkInk.word
        : WorkInk.sign;
    spans.add(WorkSpan(start, end, ink));
  }
  return (spans: spans, open: null);
}

final RegExp _colon = RegExp(r'\s*:');
final RegExp _json = RegExp(
  r'(//.*|/\*.*?(?:\*/|$))'
  r'|("(?:[^"\\]|\\.)*"?)'
  r'|(-?\d[\d.]*(?:[eE][+-]?\d+)?)'
  r'|\b(true|false|null)\b'
  r'|[{}\[\]:,]',
);

class _Line {
  final Object? before, open;
  final List<WorkSpan> spans;
  WorkColors? colors;
  List<CaretInk> inks = const [];
  _Line(this.before, this.open, this.spans);
}

/// The parts of a text by line. After a change only the lines that can look
/// different are read again, and none before it is asked for.
class CodeLines {
  final WorkColoring? coloring;
  String text;
  List<int> starts;
  List<_Line?> _lines;

  /// How many lines from the first one have been checked since the change.
  int _checked = 0;
  CodeLines(this.text, this.coloring)
    : starts = CaretPaint.lineStarts(text),
      _lines = [] {
    _lines = List<_Line?>.filled(starts.length, null, growable: true);
  }

  int get length => starts.length;

  /// Where a line ends, without its break.
  int endOf(int line) =>
      line + 1 < starts.length ? starts[line + 1] - 1 : text.length;
  String lineText(int line) => text.substring(starts[line], endOf(line));

  int lineAt(int offset) {
    int low = 0, high = starts.length - 1;
    while (low < high) {
      final int middle = (low + high + 1) >> 1;
      starts[middle] <= offset ? low = middle : high = middle - 1;
    }
    return low;
  }

  void follow(String next, CaretEdit edit) {
    final int first = lineAt(edit.start), last = lineAt(edit.end);
    text = next;
    final int before = starts.length;
    starts = CaretPaint.lineStarts(next);
    _lines.replaceRange(
      first,
      last + 1,
      List<_Line?>.filled(last - first + 1 + starts.length - before, null),
    );
    if (_checked > first) _checked = first;
  }

  List<WorkSpan> spans(int line) {
    final WorkColoring? coloring = this.coloring;
    if (coloring == null || line >= _lines.length) return const [];
    for (; _checked <= line; _checked++) {
      final Object? before = _checked == 0 ? null : _lines[_checked - 1]!.open;
      final _Line? known = _lines[_checked];
      if (known != null && known.before == before) continue;
      final ({List<WorkSpan> spans, Object? open}) found = coloring(
        lineText(_checked),
        before,
      );
      _lines[_checked] = _Line(before, found.open, found.spans);
    }
    return _lines[line]!.spans;
  }

  List<CaretInk> inks(int line, WorkColors c) {
    final List<WorkSpan> found = spans(line);
    if (found.isEmpty) return const [];
    final _Line known = _lines[line]!;
    if (known.colors != c) {
      known
        ..colors = c
        ..inks = [
          for (final WorkSpan span in found)
            CaretInk(
              span.start,
              span.end,
              color: span.color ?? colorOf(span.ink, c),
              strong: span.ink == WorkInk.word,
            ),
        ];
    }
    return known.inks;
  }

  static Color colorOf(WorkInk ink, WorkColors c) => switch (ink) {
    WorkInk.key || WorkInk.name => c.link,
    WorkInk.string => c.success,
    WorkInk.number || WorkInk.word => c.warning,
    WorkInk.comment || WorkInk.sign => c.muted,
  };

  /// Whether the letter at [offset] is a bracket of the code, and not one in a
  /// string or a comment.
  bool _isSign(int line, int offset) {
    if (coloring == null) return true;
    final int at = offset - starts[line];
    for (final WorkSpan span in spans(line)) {
      if (at >= span.start && at < span.end) return span.ink == WorkInk.sign;
    }
    return true;
  }

  static const String _opening = '([{', _closing = ')]}';

  /// How many lines the other bracket is looked for in, which keeps a caret
  /// quick in a long text.
  static const int _reach = 3000;

  /// The bracket beside a caret and the one that belongs to it.
  (int, int)? brackets(int caret) {
    for (final int at in [caret, caret - 1]) {
      if (at < 0 || at >= text.length) continue;
      final int opens = _opening.indexOf(text[at]);
      final int kind = opens >= 0 ? opens : _closing.indexOf(text[at]);
      if (kind < 0 || !_isSign(lineAt(at), at)) continue;
      final int? other = _other(at, kind, opens >= 0 ? 1 : -1);
      if (other != null) return (at, other);
    }
    return null;
  }

  int? _other(int from, int kind, int step) {
    final int opening = _opening.codeUnitAt(kind);
    final int closing = _closing.codeUnitAt(kind);
    int line = lineAt(from), depth = 0;
    final int least = line - _reach, most = line + _reach;
    for (int at = from; at >= 0 && at < text.length; at += step) {
      final int letter = text.codeUnitAt(at);
      if (letter == 0x0a) {
        line += step;
        if (line < least || line > most) return null;
        continue;
      }
      if (letter != opening && letter != closing || !_isSign(line, at)) {
        continue;
      }
      depth += letter == opening ? 1 : -1;
      if (depth == 0) return at;
    }
    return null;
  }
}
