import 'package:meta/meta.dart';

/// What a row has that the other rows of its list leave room for, or what all
/// of them have together.
@immutable
class RowShape {
  /// Whether an arrow stands before the row, and whether it is a control of
  /// its own, which is wider for a finger.
  final bool arrow, splits;

  /// Whether a picture follows the arrow.
  final bool pictured;

  /// The places for tools at the end, where they lie beside the marks.
  final int places;
  const RowShape({
    this.arrow = false,
    this.splits = false,
    this.pictured = false,
    this.places = 0,
  });

  RowShape operator |(RowShape other) => RowShape(
    arrow: arrow || other.arrow,
    splits: splits || other.splits,
    pictured: pictured || other.pictured,
    places: places > other.places ? places : other.places,
  );

  @override
  bool operator ==(Object other) =>
      other is RowShape &&
      arrow == other.arrow &&
      splits == other.splits &&
      pictured == other.pictured &&
      places == other.places;
  @override
  int get hashCode => Object.hash(arrow, splits, pictured, places);
}

/// The shapes of the rows of a list.
class RowShapes {
  final Map<String, RowShape> _all = {};
  RowShape _now = const RowShape();

  /// What the rows have together.
  RowShape get now => _now;

  /// Returns whether the row has another shape than before.
  bool take(String id, RowShape shape) {
    if (_all[id] == shape) return false;
    _all[id] = shape;
    _now |= shape;
    return true;
  }

  void drop(String id) => _all.remove(id);

  /// Forgets what only rows had that are gone by now.
  void settle() => _now = _all.values.fold(
    const RowShape(),
    (RowShape all, RowShape shape) => all | shape,
  );
}
