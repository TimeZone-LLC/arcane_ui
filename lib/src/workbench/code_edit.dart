import 'dart:math' as math;

import 'package:arcane_ui/src/caret_text.dart';

/// Moves the selected lines one [step] to the right, or back [out]. Without a
/// selection over several lines the step goes in at the caret.
CaretText indentCode(CaretText now, String step, {required bool out}) {
  final String text = now.text;
  if (!out && !now.selected.contains('\n')) return now.insert(step);
  final int from = _lineOf(now);
  // A selection that ends in front of a line does not mean that line.
  final int end =
      now.end > from && now.hasSelection && text[now.end - 1] == '\n'
      ? now.end - 1
      : now.end;
  final int next = text.indexOf('\n', end);
  final int to = next < 0 ? text.length : next;

  int anchor = now.anchor, caret = now.caret, at = from;
  final StringBuffer changed = StringBuffer();
  for (final String line in text.substring(from, to).split('\n')) {
    if (at > from) changed.write('\n');
    final int gone = out ? _stepOf(line, step) : 0;
    final String added = out || line.isEmpty ? '' : step;
    int shift(int place) =>
        place > at ? added.length - math.min(gone, place - at) : 0;
    anchor += shift(now.anchor);
    caret += shift(now.caret);
    changed
      ..write(added)
      ..write(line.substring(gone));
    at += line.length + 1;
  }
  return CaretText(
    text.replaceRange(from, to, '$changed'),
    anchor: anchor,
    caret: caret,
  );
}

int _lineOf(CaretText now) =>
    now.start == 0 ? 0 : now.text.lastIndexOf('\n', now.start - 1) + 1;

/// How much of a line one step back takes away.
int _stepOf(String line, String step) {
  if (line.startsWith('\t')) return 1;
  int length = 0;
  while (length < step.length && length < line.length && line[length] == ' ') {
    length++;
  }
  return length;
}

const String _opening = '([{', _closing = ')]}';

/// Breaks the line at the caret. The new one begins where the old one did,
/// and one [step] further after an open bracket.
CaretText breakCode(CaretText now, String step) {
  final String text = now.text;
  final int from = _lineOf(now);
  final String before = text.substring(from, now.start);
  final String lead = before.substring(
    0,
    before.length - before.trimLeft().length,
  );
  final String words = before.trimRight();
  final int kind = words.isEmpty
      ? -1
      : _opening.indexOf(words[words.length - 1]);
  if (kind < 0) return now.insert('\n$lead');
  final bool closes = now.end < text.length && text[now.end] == _closing[kind];
  final CaretText next = now.insert('\n$lead$step');
  if (!closes) return next;
  return CaretText(
    next.text.replaceRange(next.caret, next.caret, '\n$lead'),
    caret: next.caret,
  );
}
