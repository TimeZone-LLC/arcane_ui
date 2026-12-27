import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/workbench/row_drag.dart';
import 'package:arcane_ui/src/workbench/row_hub.dart';
import 'package:arcane_ui/src/workbench/row_scope.dart';
import 'package:arcane_ui/src/workbench/rows.dart';

/// The words of a list of rows, most of them only for a screen reader.
class WorkListWords {
  /// The check of the row with that name.
  final String Function(String name) select;

  /// A selected row that is a link.
  final String Function(String name) selected;
  final String Function(int count) count;
  final String moveUp, moveDown;

  /// Says where a row is after it was moved with a key.
  final String Function(String name, int place, int count) moved;
  const WorkListWords({
    this.select = _select,
    this.selected = _selected,
    this.count = _count,
    this.moveUp = 'Move up',
    this.moveDown = 'Move down',
    this.moved = _moved,
  });

  static String _select(String name) => 'Select $name';
  static String _selected(String name) => '$name, selected';
  static String _count(int count) => '$count selected';
  static String _moved(String name, int place, int count) =>
      '$name, $place of $count';
}

/// What the lists of [WorkRow]s have in common.
///
/// The keys: Up, Down, Page Up, Page Down, Home and End go through the rows
/// and letters to the next row that begins with them. Left and Right close and
/// open a row with rows under it, and go to the row above it or the first one
/// under it. F2 changes the name. With a selection Space, Shift with the
/// arrows, Ctrl+A or Cmd+A and Escape work on it, and where rows move, Alt+Up
/// and Alt+Down move one.
abstract class WorkRows extends StatefulWidget {
  /// What the rows are, such as `Files`.
  final String label;

  /// The ids of the selected rows, kept by the caller. Null for a list without
  /// a selection. A tap with Ctrl, Cmd or Shift changes it, and any other tap
  /// ends it.
  final Set<String>? selected;
  final ValueChanged<Set<String>>? onSelected;

  /// Whether each row has a check for the selection. Null shows them where
  /// nothing can hover.
  final bool? checks;

  /// Lets the reader move rows. The second number is the place of the row in
  /// the list without it. Rows that lie under it go along and count for
  /// neither. Of several dragged rows each has a call of its own, by the order
  /// that the one before has left.
  final void Function(int from, int to)? onMove;
  final bool Function(int from, int to)? canMove;

  /// Lets the reader drop rows onto another one, or onto the free part of the
  /// list, for which the target is null.
  final void Function(List<String> from, String? onto)? onDrop;

  /// Whether a row takes others. By itself every row does, except for the
  /// dragged ones and what lies under them.
  final bool Function(List<String> from, String? onto)? canDrop;

  /// Takes rows of another list of the [group] in before the row at a place.
  final void Function(List<String> from, int to)? onTake;
  final bool Function(List<String> from, int to)? canTake;
  final WorkDragGroup? group;

  /// Hears the keys on a row that the list has no use for, such as Delete. A
  /// letter comes here before it leads to a row that begins with it, unless a
  /// name is being typed.
  final bool Function(KeyPress press, String id)? onKey;

  /// Hears which row has the focus, on itself or on something in it, and null
  /// once the focus has left the list.
  final ValueChanged<String?>? onFocused;
  final WorkListWords words;
  const WorkRows({
    required this.label,
    this.selected,
    this.onSelected,
    this.checks,
    this.onMove,
    this.canMove,
    this.onDrop,
    this.canDrop,
    this.onTake,
    this.canTake,
    this.group,
    this.onKey,
    this.onFocused,
    this.words = const WorkListWords(),
    super.key,
  });
}

/// Rows under each other, each a [WorkRow] or something around one.
class WorkList extends WorkRows {
  final List<Widget> children;
  const WorkList({
    required super.label,
    required this.children,
    super.selected,
    super.onSelected,
    super.checks,
    super.onMove,
    super.canMove,
    super.onDrop,
    super.canDrop,
    super.onTake,
    super.canTake,
    super.group,
    super.onKey,
    super.onFocused,
    super.words,
    super.key,
  });

  @override
  State<WorkList> createState() => _WorkListState();
}

class _WorkListState extends RowHub<WorkList> with PlacedRows<WorkList> {
  @override
  List<Widget> rows(BuildContext context) => widget.children;
}

/// Finds the rows of a list by their places on the page.
mixin PlacedRows<T extends WorkRows> on RowHub<T> {
  List<(BoxArea, String)> get _places {
    final List<(BoxArea, int, String)> places = [];
    for (final MapEntry(key: String id, value: RowSeat seat) in seats.entries) {
      if (window?.areaOf(seat.box) case final BoxArea area) {
        places.add((area, places.length, id));
      }
    }
    places.sort((one, other) {
      final int by = one.$1.top.compareTo(other.$1.top);
      return by == 0 ? one.$2.compareTo(other.$2) : by;
    });
    return [for (final (BoxArea area, _, String id) in places) (area, id)];
  }

  @override
  List<String> get order {
    final List<(BoxArea, String)> places = _places;
    return places.isEmpty
        ? seats.keys.toList()
        : [for (final (_, String id) in places) id];
  }

  @override
  (int, double) placeAt(double y) {
    final List<(BoxArea, String)> places = _places;
    for (final (int i, (BoxArea area, _)) in places.indexed) {
      if (y < area.bottom) {
        return (i, ((y - area.top) / area.height).clamp(0, 1).toDouble());
      }
    }
    return (places.length, 0);
  }
}
