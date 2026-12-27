import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/src/workbench/row_order.dart';
import 'package:arcane_ui/workbench.dart';
import 'package:test/test.dart';

/// The rows of a list with their depths, such as `a a+ a++ b`.
({List<String> ids, int Function(String) depth}) _tree(String rows) {
  final List<String> ids = rows.split(' ');
  return (ids: ids, depth: (String id) => '+'.allMatches(id).length);
}

/// What a caller of a list does with each move, for a row with all under it.
List<String> _done(
  List<String> ids,
  Iterable<(int, int)> steps,
  int Function(String) depth,
) {
  final List<String> now = ids.toList();
  for (final (int from, int to) in steps) {
    final int end = endOfRow(from, now.length, (int i) => depth(now[i]));
    final List<String> rows = now.sublist(from, end);
    now
      ..removeRange(from, end)
      ..insertAll(to, rows);
  }
  return now;
}

void main() {
  test('a selection reaches from one row to another in both directions', () {
    const List<String> ids = ['a', 'b', 'c', 'd'];
    expect(idsBetween(ids, 'b', 'd'), ['b', 'c', 'd']);
    expect(idsBetween(ids, 'd', 'b'), ['b', 'c', 'd']);
    expect(idsBetween(ids, 'gone', 'b'), ['b']);
    expect(idsBetween(ids, 'a', 'gone'), isEmpty);
  });

  group('typed letters', () {
    const List<String> names = ['Apple', 'banana', 'Berry', 'Bbq', 'cherry'];
    int? to(String typed, int from) => rowNamed(
      typed,
      names.length,
      from: from,
      name: (int index) => names[index],
    );

    test('lead to the next name, round the end', () {
      expect(to('b', 0), 1);
      expect(to('b', 1), 2);
      expect(to('B', 3), 1);
      expect(to('c', 4), 4);
      expect(to('x', 0), isNull);
      expect(to('', 0), isNull);
    });

    test('stay on a name that still begins with them', () {
      expect(to('be', 2), 2);
      expect(to('be', 0), 2);
      expect(to('ban', 2), 1);
    });

    test('go on with the same letter again, unless a name has it twice', () {
      expect(to('bb', 0), 3);
      expect(to('bbb', 1), 2);
    });
  });

  test('a tree knows where a row ends and what it lies under', () {
    final (:ids, :depth) = _tree('a a+ a++ b c c+');
    int at(int index) => depth(ids[index]);
    expect(endOfRow(0, ids.length, at), 3);
    expect(endOfRow(3, ids.length, at), 4);
    expect(endOfRow(4, ids.length, at), 6);
    expect(rowAbove(2, at), 1);
    expect(rowAbove(5, at), 4);
    expect(rowAbove(3, at), isNull);
  });

  group('moved rows', () {
    test('land before the row at the gap', () {
      final (:ids, :depth) = _tree('a b c d');
      expect(movesTo(ids, ['a'], 2, depth), [(0, 1)]);
      expect(movesTo(ids, ['d'], 0, depth), [(3, 0)]);
      expect(movesTo(ids, ['a'], 4, depth), [(0, 3)]);
      expect(movesTo(ids, ['b'], 1, depth), isEmpty);
      expect(movesTo(ids, ['b'], 2, depth), isEmpty);
    });

    test('take along what lies under them', () {
      final (:ids, :depth) = _tree('a a+ b b+ c');
      expect(movesTo(ids, ['a'], 4, depth), [(0, 2)]);
      expect(movesTo(ids, ['a', 'a+'], 4, depth), [(0, 2)]);
      expect(movesTo(ids, ['b'], 0, depth), [(2, 0)]);
    });

    test('come together in the order that they had', () {
      final math.Random random = math.Random(7);
      for (int round = 0; round < 300; round++) {
        final int count = 2 + random.nextInt(9);
        final List<String> ids = [];
        int depth = 0;
        for (int i = 0; i < count; i++) {
          depth = i == 0 ? 0 : random.nextInt(math.min(depth + 2, 3));
          ids.add('$i${'+' * depth}');
        }
        int depthOf(String id) => '+'.allMatches(id).length;
        final List<String> tops = [
          for (final String id in ids)
            if (depthOf(id) == 0) id,
        ];
        final List<String> moved = [
          for (final String id in tops)
            if (random.nextBool()) id,
        ]..shuffle(random);
        final int top = random.nextInt(tops.length + 1);
        final int gap = top == tops.length ? count : ids.indexOf(tops[top]);
        final Set<String> along = {};
        for (final String id in moved) {
          final int at = ids.indexOf(id);
          along.addAll(
            ids.sublist(at, endOfRow(at, count, (int i) => depthOf(ids[i]))),
          );
        }
        final List<String> expected = [
          ...ids.take(gap).where((String id) => !along.contains(id)),
          ...ids.where(along.contains),
          ...ids.skip(gap).where((String id) => !along.contains(id)),
        ];
        expect(
          _done(ids, movesTo(ids, moved, gap, depthOf), depthOf),
          expected,
          reason: '$moved of $ids to $gap',
        );
      }
    });

    test('are found at once in a long list', () {
      final List<String> ids = [for (int i = 0; i < 20000; i++) 'r$i'];
      final List<String> moved = ids.sublist(100, 9000);
      final Stopwatch time = Stopwatch()..start();
      expect(movesTo(ids, moved, 15000, (_) => 0).first, (100, 14999));
      expect(time.elapsedMilliseconds, lessThan(200));
    });
  });

  test('a row turns with its own answer first', () {
    final List<Object> calls = [];
    WorkRow(
      name: 'src',
      expanded: true,
      onTap: () => calls.add('tap'),
      onExpand: calls.add,
    ).turn();
    WorkRow(name: 'src', expanded: true, onTap: () => calls.add('tap')).turn();
    expect(calls, [false, 'tap']);
  });

  test('the entries for a row say their keys', () {
    expect(const WorkRenameItem().shortcut, 'F2');
    expect(const WorkMoveItem.up().step, -1);
    expect(const WorkMoveItem.down(label: 'Nach unten').label, 'Nach unten');
    expect(const WorkMoveItem.down(), isA<MenuItemAction>());
  });
}
