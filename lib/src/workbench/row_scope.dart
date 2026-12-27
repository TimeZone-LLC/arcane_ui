import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/workbench/row_hub.dart';
import 'package:arcane_ui/src/workbench/row_list.dart';
import 'package:arcane_ui/src/workbench/row_shape.dart';
import 'package:arcane_ui/src/workbench/rows.dart';
import 'package:meta/meta.dart';

/// A row on the page, as its list sees it.
abstract interface class RowSeat {
  WorkRow get row;

  /// The id of the control that takes the focus.
  String get control;

  /// The id of the box around all of the row.
  String get box;
  RowShape get shape;

  /// Whether the row is drawn as it has to be beside rows of this shape.
  bool suits(RowShape all);
  void refresh();
  void rename();
}

/// Which row of its list a row is.
@immutable
class RowPlace {
  final String id, control;

  /// The box that has all of the row, where that is more than the row itself.
  /// It also shows the line where dragged rows land.
  final String? box;

  /// Whether the row leaves the room for a grip where the list has none.
  final bool keepsGrip;
  const RowPlace(
    this.id, {
    required this.control,
    this.box,
    this.keepsGrip = false,
  });

  @override
  bool operator ==(Object other) =>
      other is RowPlace &&
      id == other.id &&
      control == other.control &&
      box == other.box &&
      keepsGrip == other.keepsGrip;
  @override
  int get hashCode => Object.hash(id, control, box, keepsGrip);
}

/// Leads the rows to the list that they are in.
class RowScope extends InheritedWidget {
  /// Null in the content of a row, where a row of its own is no part of the
  /// list around it.
  final RowHub<WorkRows>? hub;

  /// Null where the rows bring their own ids.
  final RowPlace? place;

  /// The list and the row that all of this is the content of.
  final (RowHub<WorkRows>, String)? inside;
  const RowScope({
    this.hub,
    this.place,
    this.inside,
    required super.child,
    super.key,
  });

  static RowScope? of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<RowScope>();

  @override
  bool updateShouldNotify(RowScope oldWidget) =>
      hub != oldWidget.hub ||
      place != oldWidget.place ||
      inside != oldWidget.inside;
}
