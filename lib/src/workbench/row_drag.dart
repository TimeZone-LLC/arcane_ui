import 'dart:math' as math;

import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/workbench/row_hub.dart';
import 'package:arcane_ui/src/workbench/row_list.dart';
import 'package:arcane_ui/src/workbench/row_order.dart';
import 'package:meta/meta.dart';

/// Lists that share one of these take rows from each other. The ids of all
/// their rows have to differ.
class WorkDragGroup {
  final Set<RowHub<WorkRows>> _lists = {};
  WorkDragGroup();

  @internal
  void join(RowHub<WorkRows> list) => _lists.add(list);
  @internal
  void leave(RowHub<WorkRows> list) => _lists.remove(list);

  /// The lists from the innermost one out.
  Iterable<RowHub<WorkRows>> get _inward =>
      _lists.toList()..sort((a, b) => b.nesting.compareTo(a.nesting));
}

/// Rows on their way to another place.
class RowDrag {
  /// The one that is under way, since a page has one pointer that drags.
  static RowDrag? now;

  final RowHub<WorkRows> source;

  /// The row that the pointer holds, and all that go along with it.
  final String held;
  final List<String> ids;
  final PageWindow _window;
  RowHub<WorkRows>? _over;
  RowLanding? _landing;
  PointerSpot _spot;
  late final List<VoidCallback> _stops;
  Duration? _last;

  RowDrag._(this.source, this.held, this.ids, this._window, this._spot) {
    _stops = [_window.everyFrame(_onFrame), _window.onKey(cancelBy)];
  }

  /// The way that a pointer takes from the row [id] of [source].
  static BoxDrag of(
    RowHub<WorkRows> source,
    String id, {
    required bool byGrip,
  }) => BoxDrag(
    slack: byGrip ? 3 : 6,
    onMove: (PointerSpot spot) {
      // Elsewhere than on the grip a finger scrolls the page.
      if (!spot.drags || spot.touch && !byGrip) return;
      final PageWindow? window = source.window;
      if (now == null && window != null) {
        now = RowDrag._(source, id, source.draggedWith(id), window, spot);
        source.refreshAll(now!.ids);
      }
      if (now case final RowDrag drag when drag.source == source) {
        drag._follow(spot);
      }
    },
    onRelease: (PointerSpot? spot) {
      if (now case final RowDrag drag when drag.source == source) {
        drag._end(drops: spot != null);
      }
    },
  );

  bool cancelBy(KeyPress press) {
    if (press.key != BoxKey.escape || now != this) return false;
    _end(drops: false);
    return true;
  }

  void cancel() {
    if (now == this) _end(drops: false);
  }

  void _follow(PointerSpot spot) {
    _spot = spot;
    _aim();
  }

  void _aim() {
    final (RowHub<WorkRows>, RowLanding)? found = _find();
    final RowHub<WorkRows>? over = found?.$1;
    final RowLanding? landing = found?.$2;
    if (over == _over && landing == _landing) return;
    if (over != _over) _over?.showLanding(null);
    _over = over;
    _landing = landing;
    over?.showLanding(landing);
  }

  (RowHub<WorkRows>, RowLanding)? _find() {
    final double x = _spot.x, y = _spot.y;
    final Iterable<RowHub<WorkRows>> lists =
        source.widget.group?._inward ?? [source];
    bool isOver = false;
    for (final RowHub<WorkRows> list in lists) {
      final BoxArea? area = list.seenArea;
      if (area == null || !_holds(area, x, y)) continue;
      isOver = true;
      if (list.isUnder(source, ids)) continue;
      if (list.landingAt(this, y) case final RowLanding landing) {
        return (list, landing);
      }
    }
    // Above and below its own list a row goes to the end of it.
    final BoxArea? area = source.seenArea;
    if (isOver || area == null || x < area.left || x > area.right) return null;
    final RowLanding? landing = source.landingAt(
      this,
      y.clamp(area.top + 1, math.max(area.top + 1, area.bottom - 1)),
    );
    return landing == null ? null : (source, landing);
  }

  static bool _holds(BoxArea area, double x, double y) =>
      x >= area.left && x <= area.right && y >= area.top && y <= area.bottom;

  static const double _edge = 36, _fastest = 1100;

  /// Scrolls while the pointer is at the upper or the lower edge, the faster
  /// the nearer it is.
  void _onFrame(Duration time) {
    final double seconds = _last == null
        ? 0
        : math.min((time - _last!).inMicroseconds / 1e6, .05);
    _last = time;
    final PageScroll scroll = (_over ?? source).scroller;
    final BoxArea area = scroll.area;
    if (_spot.x < area.left || _spot.x > area.right) return;
    final double above = area.top + _edge - _spot.y;
    final double below = _spot.y - area.bottom + _edge;
    final double push = above > 0 ? -above : math.max(below, 0);
    if (push == 0) return;
    final double share = (push / _edge).clamp(-1, 1);
    final double to = (scroll.y + share * _fastest * seconds).clamp(
      0,
      scroll.maxY,
    );
    if ((to - scroll.y).abs() < .5) return;
    scroll.moveTo(y: to);
    _aim();
  }

  void _end({required bool drops}) {
    now = null;
    for (final VoidCallback stop in _stops) {
      stop();
    }
    final RowHub<WorkRows>? over = _over;
    final RowLanding? landing = _landing;
    over?.showLanding(null);
    source.refreshAll(ids);
    if (drops && over != null && landing != null) over.take(this, landing);
  }
}
