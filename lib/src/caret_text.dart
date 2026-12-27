import 'package:arcane_ui/src/widgets.dart';
import 'package:meta/meta.dart';

/// A text with its caret. Places count from 0 in the units of [String], so
/// `text.substring(start, end)` is what is selected.
@immutable
class CaretText {
  final String text;

  /// The end of the selection that stays, and the one that moves.
  final int anchor, caret;
  const CaretText(this.text, {required this.caret, int? anchor})
    : anchor = anchor ?? caret;
  const CaretText.atEnd(this.text) : anchor = text.length, caret = text.length;

  static const CaretText empty = CaretText('', caret: 0);

  /// Ends the lines of a text with `\n`, as every field does. A file can have
  /// `\r\n` there, and whoever writes it puts them in again.
  static String plain(String text) => text.contains('\r')
      ? text.replaceAll('\r\n', '\n').replaceAll('\r', '\n')
      : text;

  int get start => anchor < caret ? anchor : caret;
  int get end => anchor < caret ? caret : anchor;
  bool get hasSelection => anchor != caret;
  String get selected => text.substring(start, end);

  /// The line of the caret, from 0.
  int get line => '\n'.allMatches(text.substring(0, caret)).length;

  /// Puts [words] over the piece from [from] to [to], with the caret behind
  /// them. This is how a suggestion takes the place of what was typed.
  CaretText replace(int from, int to, String words) =>
      CaretText(text.replaceRange(from, to, words), caret: from + words.length);

  /// Puts [words] at the caret, or over the selection.
  CaretText insert(String words) => replace(start, end, words);

  /// Puts words around the selection, which stays. Without a selection the
  /// caret stands between them.
  CaretText wrap(String before, String after) => CaretText(
    text.replaceRange(start, end, '$before$selected$after'),
    anchor: anchor + before.length,
    caret: caret + before.length,
  );

  /// The same text with places that lie in it.
  CaretText clamped() {
    final int length = text.length;
    return CaretText(
      text,
      anchor: anchor.clamp(0, length),
      caret: caret.clamp(0, length),
    );
  }

  @override
  bool operator ==(Object other) =>
      other is CaretText &&
      text == other.text &&
      anchor == other.anchor &&
      caret == other.caret;
  @override
  int get hashCode => Object.hash(text, anchor, caret);
  @override
  String toString() => 'CaretText($anchor-$caret in ${text.length})';
}

bool _splitsPair(String text, int at) =>
    at > 0 &&
    at < text.length &&
    text.codeUnitAt(at) & 0xfc00 == 0xdc00 &&
    text.codeUnitAt(at - 1) & 0xfc00 == 0xd800;

/// The one piece in which two texts differ.
@immutable
class CaretEdit {
  /// Where the piece begins in both texts, and where it ends in the old one.
  final int start, end;
  final String inserted;
  const CaretEdit(this.start, this.end, this.inserted);

  /// What turned [before] into [after]. The [caret] after the change tells
  /// which of several equal letters is the new one.
  factory CaretEdit.between(String before, String after, {int? caret}) {
    final int shorter = before.length < after.length
        ? before.length
        : after.length;
    final int behind = caret == null
        ? shorter
        : (after.length - caret).clamp(0, shorter);
    int tail = 0;
    while (tail < behind &&
        before.codeUnitAt(before.length - 1 - tail) ==
            after.codeUnitAt(after.length - 1 - tail)) {
      tail++;
    }
    int head = 0;
    while (head < shorter - tail &&
        before.codeUnitAt(head) == after.codeUnitAt(head)) {
      head++;
    }
    while (tail < shorter - head &&
        before.codeUnitAt(before.length - 1 - tail) ==
            after.codeUnitAt(after.length - 1 - tail)) {
      tail++;
    }
    // Half of a letter from two units is no text.
    if (_splitsPair(before, head) || _splitsPair(after, head)) head--;
    if (_splitsPair(before, before.length - tail) ||
        _splitsPair(after, after.length - tail)) {
      tail--;
    }
    return CaretEdit(
      head,
      before.length - tail,
      after.substring(head, after.length - tail),
    );
  }

  bool get isEmpty => start == end && inserted.isEmpty;

  /// How much longer the text has become.
  int get growth => inserted.length - (end - start);

  /// Where a place in the old text is in the new one. A place in the piece
  /// that is gone moves behind what took over.
  int moved(int offset) => offset <= start
      ? offset
      : offset >= end
      ? offset + growth
      : start + inserted.length;

  /// Where a part of the old text is in the new one. Letters that were put in
  /// at one of its ends do not belong to it.
  (int, int) movedPart(int from, int to) {
    final bool pushed = start == end && from == start && to > from;
    final int begin = pushed ? from + growth : moved(from);
    final int close = moved(to);
    return (begin, close < begin ? begin : close);
  }
}

/// The look of a part of a text, from [start] up to [end]. None of it makes
/// the letters wider, so the text never moves under the caret.
@immutable
class CaretInk {
  final int start, end;
  final Color? color;

  /// The ground behind the letters.
  final Color? ground;

  /// Draws the letters thicker in their usual width.
  final bool strong;
  final Color? underline;

  /// Waves the underline, as under a mistake.
  final bool wavy;
  const CaretInk(
    this.start,
    this.end, {
    this.color,
    this.ground,
    this.strong = false,
    this.underline,
    this.wavy = false,
  });

  CaretInk _at(int start, int end) => CaretInk(
    start,
    end,
    color: color,
    ground: ground,
    strong: strong,
    underline: underline,
    wavy: wavy,
  );
  CaretInk shifted(int by) => _at(start + by, end + by);
  CaretInk after(CaretEdit edit) {
    final (int from, int to) = edit.movedPart(start, end);
    return _at(from, to);
  }

  @override
  bool operator ==(Object other) =>
      other is CaretInk &&
      start == other.start &&
      end == other.end &&
      color == other.color &&
      ground == other.ground &&
      strong == other.strong &&
      underline == other.underline &&
      wavy == other.wavy;
  @override
  int get hashCode =>
      Object.hash(start, end, color, ground, strong, underline, wavy);
}

/// A part of a text that something is wrong with. It has a waved line, and a
/// screen reader hears the [reason] once the caret is there. For the pointer
/// the owner of the field shows it.
@immutable
class CaretMark {
  final int start, end;
  final String reason;
  final Color tone;
  const CaretMark(this.start, this.end, this.reason, {required this.tone});

  /// Whether a caret or a letter at [offset] belongs to it.
  bool holds(int offset) => offset >= start && offset <= end;

  CaretMark after(CaretEdit edit) {
    final (int from, int to) = edit.movedPart(start, end);
    return CaretMark(from, to, reason, tone: tone);
  }

  @override
  bool operator ==(Object other) =>
      other is CaretMark &&
      start == other.start &&
      end == other.end &&
      reason == other.reason &&
      tone == other.tone;
  @override
  int get hashCode => Object.hash(start, end, reason, tone);
}

/// Letters of one line that share a look.
@immutable
class CaretPiece {
  final String text;

  /// Its places are those of the line. Null for letters without a look.
  final CaretInk? ink;
  const CaretPiece(this.text, [this.ink]);

  /// Cuts a line where the look changes. A later ink wins over an earlier one
  /// in whatever it sets.
  static List<CaretPiece> of(String line, List<CaretInk> inks) {
    final int length = line.length;
    if (inks.isEmpty || length == 0) {
      return length == 0 ? const [] : [CaretPiece(line)];
    }
    final Set<int> cuts = {0, length};
    for (final CaretInk ink in inks) {
      if (ink.end <= 0 || ink.start >= length || ink.end <= ink.start) continue;
      cuts
        ..add(ink.start.clamp(0, length))
        ..add(ink.end.clamp(0, length));
    }
    final List<int> at = cuts.toList()..sort();
    final List<CaretPiece> pieces = [];
    for (int i = 0; i + 1 < at.length; i++) {
      final int from = at[i], to = at[i + 1];
      CaretInk? look;
      for (final CaretInk ink in inks) {
        if (ink.start > from || ink.end < to) continue;
        look = CaretInk(
          from,
          to,
          color: ink.color ?? look?.color,
          ground: ink.ground ?? look?.ground,
          strong: ink.strong || (look?.strong ?? false),
          underline: ink.underline ?? look?.underline,
          wavy: ink.underline == null ? look?.wavy ?? false : ink.wavy,
        );
      }
      pieces.add(CaretPiece(line.substring(from, to), look));
    }
    return pieces;
  }

  @override
  bool operator ==(Object other) =>
      other is CaretPiece && text == other.text && ink == other.ink;
  @override
  int get hashCode => Object.hash(text, ink);
}

/// The numbers beside the lines of a text, and a dot at the lines in [flags].
/// It is a decoration: what a dot means is said by the marks of the text.
@immutable
class CaretGutter {
  final Color ink;

  /// The number of the line with the caret.
  final Color active;

  /// Covers the text that scrolls under it, so it has to be opaque.
  final Color ground;

  /// The colors of the dots by line, from 0.
  final Map<int, Color> flags;
  const CaretGutter({
    required this.ink,
    required this.active,
    required this.ground,
    this.flags = const {},
  });
}

/// The looks of a whole text by line, worked out for the hosts.
final class CaretPaint {
  final List<CaretInk> Function(int line, String text)? _lineInks;
  final Map<int, List<CaretInk>> _byLine = {};

  /// Where the lines begin.
  final List<int> starts;
  final String text;

  /// [inks] and [marks] belong to the text [from]. While the reader types
  /// ahead of the app they move along to [text]. The looks [over] them all
  /// have their places in [text] itself.
  CaretPaint(
    this.text, {
    String? from,
    List<CaretInk> inks = const [],
    List<CaretMark> marks = const [],
    List<CaretInk> over = const [],
    this._lineInks,
  }) : starts = lineStarts(text) {
    if (inks.isEmpty && marks.isEmpty && over.isEmpty) return;
    final CaretEdit? edit = from == null || from == text
        ? null
        : CaretEdit.between(from, text);
    for (final CaretInk ink in inks) {
      _place(edit == null ? ink : ink.after(edit));
    }
    for (final CaretMark mark in marks) {
      final CaretMark now = edit == null ? mark : mark.after(edit);
      int start = now.start.clamp(0, text.length);
      int end = now.end.clamp(0, text.length);
      // A mistake between two letters still needs a place to show.
      if (start == end) {
        if (end < text.length && text.codeUnitAt(end) != 0x0a) {
          end++;
        } else if (start > 0 && text.codeUnitAt(start - 1) != 0x0a) {
          start--;
        }
      }
      _place(CaretInk(start, end, underline: now.tone, wavy: true));
    }
    over.forEach(_place);
  }

  static List<int> lineStarts(String text) {
    final List<int> starts = [0];
    int at = text.indexOf('\n');
    while (at >= 0) {
      starts.add(at + 1);
      at = text.indexOf('\n', at + 1);
    }
    return starts;
  }

  int get lines => starts.length;

  /// The line that holds a place in the text.
  int lineAt(int offset) {
    int low = 0, high = starts.length - 1;
    while (low < high) {
      final int middle = (low + high + 1) >> 1;
      starts[middle] <= offset ? low = middle : high = middle - 1;
    }
    return low;
  }

  String lineText(int line) => text.substring(
    starts[line],
    line + 1 < starts.length ? starts[line + 1] - 1 : text.length,
  );

  void _place(CaretInk ink) {
    if (ink.end <= ink.start || ink.start >= text.length) return;
    final int last = lineAt(ink.end - 1);
    for (
      int line = lineAt(ink.start < 0 ? 0 : ink.start);
      line <= last;
      line++
    ) {
      (_byLine[line] ??= []).add(ink.shifted(-starts[line]));
    }
  }

  List<CaretPiece> pieces(int line) {
    final String words = lineText(line);
    return CaretPiece.of(words, [
      ...?_lineInks?.call(line, words),
      ...?_byLine[line],
    ]);
  }
}
