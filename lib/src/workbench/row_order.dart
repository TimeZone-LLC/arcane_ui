import 'dart:async';
import 'dart:math' as math;

import 'package:meta/meta.dart';

/// The ids from one row to another, whichever of the two comes first.
Iterable<String> idsBetween(List<String> ids, String one, String other) {
  final int a = ids.indexOf(one), b = ids.indexOf(other);
  if (b < 0) return const [];
  return a < 0 ? [other] : ids.getRange(math.min(a, b), math.max(a, b) + 1);
}

/// The row that the letters in [typed] lead to from the one at [from], round
/// the end of the list if need be. The same letter again and again goes
/// through the rows that begin with it.
int? rowNamed(
  String typed,
  int count, {
  required int from,
  required String Function(int index) name,
}) {
  final String text = typed.toLowerCase();
  if (text.isEmpty) return null;
  int? find(String text, int start) {
    for (int i = 0; i < count; i++) {
      final int at = (start + i) % count;
      final String own = name(at);
      if (own.length >= text.length &&
          own.substring(0, text.length).toLowerCase() == text) {
        return at;
      }
    }
    return null;
  }

  if (text.length == 1) return find(text, from + 1);
  return find(text, math.max(from, 0)) ??
      (text == text[0] * text.length ? find(text[0], from + 1) : null);
}

/// The letters with which a person looks for a row.
class RowLetters {
  String _all = '';
  Timer? _pause;

  /// Whether the next letter belongs to the ones before it.
  bool get goOn => _pause?.isActive ?? false;

  String plus(String letter) => goOn ? _all + letter : letter;

  void take(String letters) {
    _all = letters;
    _pause?.cancel();
    _pause = Timer(const Duration(milliseconds: 800), () {});
  }

  void dispose() => _pause?.cancel();
}

/// The first row after the one at [index] that does not lie under it.
int endOfRow(int index, int count, int Function(int index) depth) {
  final int own = depth(index);
  int end = index + 1;
  while (end < count && depth(end) > own) {
    end++;
  }
  return end;
}

/// The row that the one at [index] lies under.
int? rowAbove(int index, int Function(int index) depth) {
  final int own = depth(index);
  if (own == 0) return null;
  for (int i = index - 1; i >= 0; i--) {
    if (depth(i) < own) return i;
  }
  return null;
}

/// Where dragged rows go once they are let go.
@immutable
class RowLanding {
  /// The row that they come before, or the number of rows for the end.
  final int? gap;

  /// The row that takes them, or null for the list itself.
  final String? onto;
  const RowLanding.gap(int this.gap) : onto = null;
  const RowLanding.onto(this.onto) : gap = null;

  @override
  bool operator ==(Object other) =>
      other is RowLanding && gap == other.gap && onto == other.onto;
  @override
  int get hashCode => Object.hash(gap, onto);
}

/// The steps that bring [moved] before the row at [gap], each as a place to
/// take a row from and one to put it back to. Whatever lies under a row goes
/// along, and does not count for the place it goes to.
Iterable<(int from, int to)> movesTo(
  List<String> ids,
  List<String> moved,
  int gap,
  int Function(String id) depth,
) sync* {
  final Set<String> own = moved.toSet(), taken = {};
  for (final (int at, String id) in ids.indexed) {
    if (!own.contains(id)) continue;
    final int end = endOfRow(at, ids.length, (int i) => depth(ids[i]));
    taken.addAll(ids.getRange(at, end));
  }
  int next = gap;
  while (next < ids.length && taken.contains(ids[next])) {
    next++;
  }
  final String? before = next < ids.length ? ids[next] : null;
  final List<String> now = ids.toList();
  final Set<String> done = {};
  for (final String id in ids) {
    if (!own.contains(id) || done.contains(id)) continue;
    final int from = now.indexOf(id);
    final int end = endOfRow(from, now.length, (int i) => depth(now[i]));
    final List<String> rows = now.sublist(from, end);
    done.addAll(rows);
    now.removeRange(from, end);
    final int to = before == null ? now.length : now.indexOf(before);
    now.insertAll(to, rows);
    if (to != from) yield (from, to);
  }
}
