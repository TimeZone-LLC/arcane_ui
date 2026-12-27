import 'dart:async';
import 'dart:math' as math;

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/menu.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/page.dart';
import 'package:arcane_ui/src/workbench/row_drag.dart';
import 'package:arcane_ui/src/workbench/row_list.dart';
import 'package:arcane_ui/src/workbench/row_look.dart';
import 'package:arcane_ui/src/workbench/row_order.dart';
import 'package:arcane_ui/src/workbench/row_scope.dart';
import 'package:arcane_ui/src/workbench/row_shape.dart';
import 'package:arcane_ui/src/workbench/rows.dart';
import 'package:meta/meta.dart';

/// What a list finds new on a row that it has just built.
typedef RowNews = ({bool lit, bool renames});

int _lists = 0;

/// Knows the rows of a list and does what their keys and pointers ask for.
abstract class RowHub<T extends WorkRows> extends State<T> {
  @protected
  final String listId = 'work-rows-${_lists++}';
  @protected
  final Map<String, RowSeat> seats = {};
  final Map<String, (Object?, Object?)> _known = {};
  bool _isBuilding = false, _isSettled = false;

  PageWindow? window;
  bool hovers = true;
  bool _rightToLeft = false;
  (RowHub<WorkRows>, String)? _inside;

  // The rows

  /// The ids of the rows from the top.
  List<String> get order;
  WorkRow? rowOf(String id) => seats[id]?.row;

  /// The order before the change from [oldWidget], whose rows are still there.
  @protected
  List<String> orderBefore(T oldWidget) => order;

  /// The row at a height of the window and the share of it above there. Past
  /// the last row it is the number of rows.
  (int index, double share) placeAt(double y);
  PageScroll get scroller => window!.scrollAround(listId);

  /// What the list adds to the look of each row.
  List<BoxStyle> get rowStyles => const [];

  /// Gives a row the focus, and brings it into sight if it [scrolls].
  @protected
  void reach(String id, {bool scrolls = true}) {
    if (seats[id] case final RowSeat seat) {
      window?.focus(seat.control, scrolls: scrolls);
    }
  }

  bool _isOff(String id) => rowOf(id)?.disabled ?? true;
  bool _isActive(String id) => rowOf(id)?.active ?? false;
  int Function(int) _depthsOf(List<String> ids) =>
      (int index) => rowOf(ids[index])?.depth ?? 0;

  void refreshAll(Iterable<String> ids) {
    for (final String id in ids) {
      seats[id]?.refresh();
      _wrappers[id]?.call();
    }
  }

  final Map<String, VoidCallback> _wrappers = {};

  /// Builds what is around a row again whenever the row is built for the list.
  VoidCallback followRow(String id, VoidCallback refresh) {
    _wrappers[id] = refresh;
    return () {
      if (_wrappers[id] == refresh) _wrappers.remove(id);
    };
  }

  RowNews join(String id, RowSeat seat) {
    // Rows are built from the top, so where a page has no places the last
    // build of the list tells their order.
    if (_isBuilding) seats.remove(id);
    seats[id] = seat;
    if (_shapes.take(id, seat.shape)) _settleSoon();
    final WorkRow row = seat.row;
    // Of several active rows one keeps the stop. If each took it, each would
    // have to build the one before anew. One out of sight would take it back
    // from the row that [offerStop] chose, without end.
    if (!row.disabled &&
        (_stop == null ||
            row.active &&
                !_isEntered &&
                !_isActive(_stop!) &&
                (inSight.isEmpty || inSight.contains(id)))) {
      // This is the build of a row, so the one before has to wait for its own.
      if (_stop case final String before when before != id) {
        _settleSoon(also: before);
      }
      _stop = id;
    }
    final (Object?, Object?)? before = _known[id];
    final (Object?, Object?) after = (row.lit, row.renames);
    if (before == after) return (lit: false, renames: false);
    _known[id] = after;
    final bool counts = before != null || isNew(id);
    return (
      lit: counts && row.lit != null && row.lit != before?.$1,
      renames: counts && row.renames != null && row.renames != before?.$2,
    );
  }

  final RowShapes _shapes = RowShapes();

  /// What the rows have together, so that each lines up with the others.
  RowShape get shape => _shapes.now;

  /// Whether the list builds all of its rows. One that does not keeps the room
  /// for what it has seen once, or a scroll would move the rows.
  @protected
  bool get buildsAll => true;

  /// Whether a row that shows for the first time has just come into the list.
  @protected
  bool isNew(String id) => _isSettled;

  void leave(String id, RowSeat seat) {
    if (seats[id] != seat) return;
    seats.remove(id);
    _shapes.drop(id);
    if (id == _here) _here = null;
    if (id == _within) {
      _within = null;
      _tellFocus();
    }
    if (id == _stop) _settleSoon();
  }

  // The focus

  /// The row whose control has the focus.
  String? _here;

  /// The row that has the focus somewhere in it.
  String? _within;

  /// The last row that had it, and the order at the last change of the list if
  /// it still had it then.
  String? _last;
  List<String> _lastOrder = const [];

  /// The row that the Tab key leads to.
  String? _stop;
  bool _isEntered = false;

  /// The rows that lose something if they leave the page.
  @protected
  Set<String> get held => {?_stop, ?_within, ?_here};

  /// The rows that show, from the top.
  @protected
  Iterable<String> get inSight => order;

  /// Lets the Tab key lead to a row in sight until the reader was in the list.
  @protected
  void offerStop() {
    if (_isEntered || inSight.contains(_stop)) return;
    if (_firstIn(inSight) case final String first) _stopAt(first);
  }

  String? _firstIn(Iterable<String> ids) {
    bool stops(String id) => seats.containsKey(id) && !_isOff(id);
    final Iterable<String> open = ids.where(stops);
    return open.where(_isActive).firstOrNull ?? open.firstOrNull;
  }

  int? tabIndexOf(String id) => id == _stop ? null : -1;

  void _stopAt(String? id) {
    final String? before = _stop;
    if (id == before) return;
    _stop = id;
    refreshAll([?before, ?id]);
  }

  void focused(String id, {required bool on}) {
    if (!on) {
      if (_here == id) _here = null;
      return;
    }
    _here = _last = id;
    _isEntered = true;
    _stopAt(id);
  }

  String? _told;
  bool _tells = false;

  /// A focus that moves leaves one row before it comes to the next, so only the
  /// end of the way counts.
  void _tellFocus() {
    if (_tells || widget.onFocused == null) return;
    _tells = true;
    Timer.run(() {
      _tells = false;
      if (!mounted || _within == _told) return;
      _told = _within;
      widget.onFocused?.call(_within);
    });
  }

  void reached(String id, {required bool within}) {
    if (within) {
      _within = _last = id;
    } else if (_within == id) {
      _within = null;
    }
    _tellFocus();
  }

  /// Keeps the focus on the row [id], whose control now shows the row [other].
  void keepFocus(String id, String other) {
    window?.afterBuild(() {
      if (!mounted) return;
      if (seats.containsKey(id)) {
        reach(id, scrolls: false);
      } else {
        focused(other, on: true);
      }
    });
  }

  bool _settles = false;
  final Set<String> _stale = {};

  void _settleSoon({String? also}) {
    if (also != null) _stale.add(also);
    if (_settles) return;
    _settles = true;
    window?.afterBuild(_settle);
  }

  /// Runs once the rows of a build are on the page.
  @protected
  void settled() {}

  /// Looks after the focus and the stop of the Tab key once the rows are there.
  void _settle() {
    _settles = false;
    if (!mounted) return;
    _isBuilding = false;
    _isSettled = true;
    settled();
    final bool alone = widget.onMove != null && seats.length < 2;
    if (alone != _alone) {
      _alone = alone;
      _stale.addAll(seats.keys);
    }
    if (buildsAll) _shapes.settle();
    _stale.addAll([
      for (final MapEntry(key: String id, value: RowSeat seat) in seats.entries)
        if (!seat.suits(shape)) id,
    ]);
    final List<String> stale = _stale.toList();
    _stale.clear();
    refreshAll(stale);
    if (_isStopLost) {
      final String? first = _firstIn(inSight);
      final bool stays = first == null && seats.containsKey(_stop);
      if (!stays) _stopAt(first ?? _firstIn(order));
    }
    _keepPlace();
  }

  /// Whether the Tab key leads nowhere, or to neither the active nor the first
  /// row of a list that the reader has not been in. Rows sit down from the top.
  bool get _isStopLost {
    final String? stop = _stop;
    if (stop == null || !seats.containsKey(stop)) return true;
    return !_isEntered && !_isActive(stop) && _firstIn(seats.keys) != stop;
  }

  /// After the row with the focus has gone, the one in its place gets it. One
  /// that has moved can lose it on the way.
  void _keepPlace() {
    final String? last = _last;
    final PageWindow? window = this.window;
    final List<String> before = _lastOrder;
    _lastOrder = const [];
    if (last == null || window == null || before.isEmpty) return;
    if (window.hasFocus || !before.contains(last)) return;
    final List<String> ids = order;
    if (ids.contains(last)) return reach(last, scrolls: false);
    _here = _last = null;
    final int at = before.indexOf(last);
    final String? next =
        before.skip(at + 1).where(ids.contains).firstOrNull ??
        before.take(at).where(ids.contains).lastOrNull;
    if (next != null) reach(next);
  }

  // The selection

  /// Where a selection with Shift begins.
  String? _anchor;

  bool get selects => widget.selected != null;
  bool get hasSelection => widget.selected?.isNotEmpty ?? false;
  bool isSelected(String id) => widget.selected?.contains(id) ?? false;
  bool get showsChecks => selects && (widget.checks ?? !hovers);

  void _select(Set<String> ids) => widget.onSelected?.call(ids);

  void toggle(String id) {
    _anchor = id;
    final Set<String> ids = {...?widget.selected};
    if (!ids.remove(id)) ids.add(id);
    _select(ids);
  }

  void _selectTo(String id, {required bool adds}) {
    final List<String> ids = order;
    final String from =
        _anchor ?? ids.where(_isActive).firstOrNull ?? _here ?? ids.first;
    _anchor = from;
    _select({
      if (adds) ...?widget.selected,
      ...idsBetween(ids, from, id).where((id) => !_isOff(id)),
    });
  }

  /// A tap on a row of a list with a selection.
  void tapped(String id, {HeldKeys keys = const HeldKeys()}) {
    final WorkRow? row = rowOf(id);
    final PageWindow? window = this.window;
    if (row == null || window == null) return;
    final bool more = window.isApple ? keys.meta : keys.control;
    if (keys.shift) {
      _selectTo(id, adds: more);
      window.focus(seats[id]!.control, scrolls: false);
    } else if (more || hasSelection && showsChecks && !hovers) {
      toggle(id);
      window.focus(seats[id]!.control, scrolls: false);
    } else {
      _anchor = id;
      if (hasSelection) _select(const {});
      if (row.onTap ?? (row.onExpand == null ? null : row.turn)
          case final VoidCallback open) {
        open();
      } else if (row.href case final String href) {
        window.open(href);
      }
    }
  }

  /// A menu is asked for on a row, which stands alone unless it is selected.
  void asked(String id) {
    if (hasSelection && !isSelected(id)) _select(const {});
  }

  // Moving and dragging

  RowLanding? _landing;
  (String, RowMark)? _marked;

  bool get _dragsOnto => widget.onDrop != null || widget.group != null;
  bool get drags => widget.onMove != null || _dragsOnto;

  /// A finger needs a place of its own to drag a row by. With a mouse the grip
  /// tells that the order can be changed.
  bool get showsGrips => widget.onMove != null || _dragsOnto && !hovers;

  bool isDragged(String id) =>
      RowDrag.now?.source == this && RowDrag.now!.ids.contains(id);
  RowMark markOf(String id) => _marked?.$1 == id ? _marked!.$2 : RowMark.none;

  BoxDrag? dragOf(String id, {bool byGrip = false}) =>
      drags ? RowDrag.of(this, id, byGrip: byGrip) : null;

  /// The rows that go along with the one that a pointer drags.
  List<String> draggedWith(String id) =>
      isSelected(id) ? order.where(isSelected).toList() : [id];

  /// How many lists are around this one.
  int get nesting => _inside == null ? 0 : _inside!.$1.nesting + 1;

  /// Whether this list is in one of the rows [ids] of [list].
  bool isUnder(RowHub<WorkRows> list, List<String> ids) => switch (_inside) {
    null => false,
    (final RowHub<WorkRows> around, final String id) =>
      around == list && ids.contains(id) || around.isUnder(list, ids),
  };

  /// The part of the list that shows in the box that scrolls it.
  BoxArea? get seenArea {
    final BoxArea? own = window?.areaOf(listId);
    if (own == null) return null;
    final BoxArea around = scroller.area;
    final double left = math.max(own.left, around.left);
    final double top = math.max(own.top, around.top);
    final double width = math.min(own.right, around.right) - left;
    final double height = math.min(own.bottom, around.bottom) - top;
    return width <= 0 || height <= 0 ? null : BoxArea(left, top, width, height);
  }

  /// Where the rows of [drag] would land with the pointer at a height.
  RowLanding? landingAt(RowDrag drag, double y) {
    final List<String> ids = order;
    final (int index, double share) = placeAt(y);
    final bool orders = drag.source == this
        ? widget.onMove != null
        : widget.onTake != null;
    if (index >= ids.length) {
      if (orders) return _gap(drag, ids, ids.length);
      return _takes(drag, ids, null) ? const RowLanding.onto(null) : null;
    }
    final String id = ids[index];
    final bool takes = _takes(drag, ids, id);
    if (orders) {
      final double edge = takes ? .25 : .5;
      if (share < edge) return _gap(drag, ids, index);
      if (share >= 1 - edge) return _gap(drag, ids, index + 1);
    }
    if (takes) return RowLanding.onto(id);
    // A row without rows under it stands for the one that it lies in.
    if (orders || rowOf(id)?.expanded != null || drag.ids.contains(id)) {
      return null;
    }
    final int? above = rowAbove(index, _depthsOf(ids));
    final String? holder = above == null ? null : ids[above];
    return _takes(drag, ids, holder) ? RowLanding.onto(holder) : null;
  }

  RowLanding? _gap(RowDrag drag, List<String> ids, int gap) {
    if (drag.source != this) {
      return widget.canTake?.call(drag.ids, gap) ?? true
          ? RowLanding.gap(gap)
          : null;
    }
    final (int, int)? step = _stepsTo(ids, drag.ids, gap).firstOrNull;
    if (step == null) return null;
    final (int from, int to) = step;
    return widget.canMove?.call(from, to) ?? true ? RowLanding.gap(gap) : null;
  }

  Iterable<(int, int)> _stepsTo(
    List<String> ids,
    List<String> moved,
    int gap,
  ) => movesTo(ids, moved, gap, (String id) => rowOf(id)?.depth ?? 0);

  bool _takes(RowDrag drag, List<String> ids, String? id) {
    if (widget.onDrop == null) return false;
    if (id != null && drag.source == this) {
      final int Function(int) depths = _depthsOf(ids);
      final int at = ids.indexOf(id);
      for (final String moved in drag.ids) {
        final int from = ids.indexOf(moved);
        if (from < 0 || at < from) continue;
        if (at < endOfRow(from, ids.length, depths)) return false;
      }
    }
    return widget.canDrop?.call(drag.ids, id) ?? true;
  }

  void showLanding(RowLanding? landing) {
    if (!mounted) return;
    final (String, RowMark)? before = _marked;
    final bool wasFree = _isFree;
    _landing = landing;
    final List<String> ids = landing?.gap == null ? const [] : order;
    _marked = switch (landing) {
      RowLanding(:final int gap?) when gap < ids.length => (
        ids[gap],
        RowMark.before,
      ),
      RowLanding(gap: _?) when ids.isNotEmpty => (ids.last, RowMark.after),
      RowLanding(:final String onto?) => (onto, RowMark.onto),
      _ => null,
    };
    refreshAll({?before?.$1, ?_marked?.$1});
    if (wasFree != _isFree) setState(() {});
  }

  /// Whether the dragged rows would go to the list and to none of its rows.
  bool get _isFree => _landing != null && _marked == null;

  void take(RowDrag drag, RowLanding landing) {
    if (landing.gap case final int gap) {
      if (drag.source == this) {
        // All of them first, as the caller may change the list that this reads.
        for (final (int from, int to) in _stepsTo(
          order,
          drag.ids,
          gap,
        ).toList()) {
          widget.onMove!(from, to);
        }
      } else {
        widget.onTake!(drag.ids, gap);
      }
    } else {
      widget.onDrop!(drag.ids, landing.onto);
    }
  }

  /// Where a row goes that moves by one, past what lies under its neighbor.
  (int, int)? _stepOf(String id, int step) {
    final List<String> ids = order;
    final int at = ids.indexOf(id);
    if (at < 0 || widget.onMove == null) return null;
    final int Function(int) depths = _depthsOf(ids);
    final int own = depths(at);
    int gap;
    if (step < 0) {
      gap = at - 1;
      while (gap >= 0 && depths(gap) > own) {
        gap--;
      }
      if (gap < 0 || depths(gap) < own) return null;
    } else {
      final int next = endOfRow(at, ids.length, depths);
      if (next >= ids.length || depths(next) < own) return null;
      gap = endOfRow(next, ids.length, depths);
    }
    final (int from, int to) = _stepsTo(ids, [id], gap).single;
    return widget.canMove?.call(from, to) ?? true ? (from, to) : null;
  }

  /// Whether a row is the only one, which can go nowhere.
  bool _alone = false;

  /// Whether a row can move by one. Before its menu is [open] this is a guess,
  /// as the rows after it may not be there yet.
  bool canStep(String id, int step, {required bool open}) =>
      open ? _stepOf(id, step) != null : widget.onMove != null && !_alone;

  void step(String id, int step) {
    if (_stepOf(id, step) case (final int from, final int to)) {
      final String name = rowOf(id)?.name ?? '';
      widget.onMove!(from, to);
      _say(widget.words.moved(name, to + 1, order.length));
      window?.afterBuild(() {
        if (mounted) reach(id);
      });
    }
  }

  /// The menu of a row without one, as not everybody can drag.
  List<ArcaneMenuItem> get moveMenu => widget.onMove == null
      ? const []
      : [
          WorkMoveItem.up(label: widget.words.moveUp),
          WorkMoveItem.down(label: widget.words.moveDown),
        ];

  // The keys

  final RowLetters _letters = RowLetters();

  /// How many rows Page Up and Page Down go over.
  @protected
  int get pageRows => 10;

  bool _onKey(KeyPress press) {
    if (RowDrag.now?.cancelBy(press) ?? false) return true;
    final String? here = _here;
    if (here == null || press.typing || !seats.containsKey(here)) return false;
    return _onRowKey(press, here) ||
        _letters.goOn && _onLetter(press, here) ||
        (widget.onKey?.call(press, here) ?? false) ||
        _onLetter(press, here);
  }

  bool _onLetter(KeyPress press, String here) {
    if (press.alt || press.control || press.meta) return false;
    final String? letter = press.key == BoxKey.space ? ' ' : press.character;
    return letter != null && _type(here, letter);
  }

  bool _onRowKey(KeyPress press, String here) {
    final bool more = press.apple ? press.meta : press.control;
    final bool plain = !press.alt && !press.control && !press.meta;
    final BoxKey key = press.key;
    if (press.alt && !press.control && !press.meta && !press.shift) {
      if (widget.onMove == null) return false;
      if (key != BoxKey.arrowUp && key != BoxKey.arrowDown) return false;
      step(here, key == BoxKey.arrowUp ? -1 : 1);
      return true;
    }
    if (selects &&
        more &&
        !press.alt &&
        press.character?.toLowerCase() == 'a') {
      _select({...order.where((id) => !_isOff(id))});
      return true;
    }
    if (!plain) return false;
    final int? rows = switch (key) {
      BoxKey.arrowUp => -1,
      BoxKey.arrowDown => 1,
      BoxKey.pageUp => -pageRows,
      BoxKey.pageDown => pageRows,
      BoxKey.home => -0x3fffffff,
      BoxKey.end => 0x3fffffff,
      _ => null,
    };
    if (rows != null) {
      _go(here, rows, selecting: press.shift && selects);
      return true;
    }
    switch (key) {
      case BoxKey.arrowLeft when !press.shift:
        return _fold(here, opens: _rightToLeft);
      case BoxKey.arrowRight when !press.shift:
        return _fold(here, opens: !_rightToLeft);
      case BoxKey.escape when hasSelection:
        _select(const {});
        return true;
      case BoxKey.f2 when rowOf(here)?.onRename != null:
        seats[here]!.rename();
        return true;
      case BoxKey.space when !_letters.goOn && selects:
        toggle(here);
        return true;
      case _:
        return false;
    }
  }

  void _go(String here, int step, {required bool selecting}) {
    final List<String> ids = order;
    final int at = ids.indexOf(here), way = step.sign;
    int? found;
    int left = step.abs();
    for (int i = at + way; i >= 0 && i < ids.length && left > 0; i += way) {
      if (step.abs() > ids.length) {
        // From the far end inward, as the rows between do not matter.
        i = way < 0 ? 0 : ids.length - 1;
        while (i != at && _isOff(ids[i])) {
          i -= way;
        }
        found = i;
        break;
      }
      if (_isOff(ids[i])) continue;
      found = i;
      left--;
    }
    if (found == null || found == at) return;
    if (selecting) {
      _anchor ??= here;
      _selectTo(ids[found], adds: false);
    } else {
      _anchor = null;
    }
    reach(ids[found]);
  }

  /// Opens or closes the row, or goes one level in or out.
  bool _fold(String here, {required bool opens}) {
    final WorkRow row = rowOf(here)!;
    if (row.expanded case final bool expanded when expanded != opens) {
      row.turn();
      return true;
    }
    final List<String> ids = order;
    final int at = ids.indexOf(here);
    final int Function(int) depths = _depthsOf(ids);
    final int? to = opens
        ? (row.expanded != null && endOfRow(at, ids.length, depths) > at + 1
              ? at + 1
              : null)
        : rowAbove(at, depths);
    if (to == null || _isOff(ids[to])) return false;
    reach(ids[to]);
    return true;
  }

  bool _type(String here, String character) {
    final String typed = _letters.plus(character);
    final List<String> ids = order;
    final int? to = rowNamed(
      typed,
      ids.length,
      from: ids.indexOf(here),
      name: (int index) => rowOf(ids[index])?.name ?? '',
    );
    // A letter that leads nowhere may still be a shortcut of the page.
    if (to == null && !_letters.goOn) return false;
    _letters.take(typed);
    if (to != null && !_isOff(ids[to])) reach(ids[to]);
    return true;
  }

  // The list

  String _said = '';

  void _say(String words) => setState(() => _said = words);

  void _joinGroup(WorkDragGroup? group) {
    if (drags || widget.onTake != null) group?.join(this);
  }

  @override
  void initState() {
    super.initState();
    _joinGroup(widget.group);
  }

  @override
  void didUpdateWidget(T oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.group?.leave(this);
    _joinGroup(widget.group);
    if ((_within ?? _here) != null) _lastOrder = orderBefore(oldWidget);
    final Set<String> before = oldWidget.selected ?? const {};
    final Set<String> after = widget.selected ?? const {};
    if (after.length != before.length) {
      _said = after.isEmpty ? '' : widget.words.count(after.length);
    }
    final bool all =
        before.isEmpty != after.isEmpty ||
        (oldWidget.selected == null) != (widget.selected == null) ||
        oldWidget.checks != widget.checks ||
        (oldWidget.onMove == null) != (widget.onMove == null) ||
        (oldWidget.onDrop == null) != (widget.onDrop == null);
    refreshAll(
      all
          ? seats.keys.toList()
          : [
              ...before.difference(after).where(seats.containsKey),
              ...after.difference(before).where(seats.containsKey),
            ],
    );
  }

  @override
  void dispose() {
    if (RowDrag.now?.source == this) RowDrag.now!.cancel();
    widget.group?.leave(this);
    _letters.dispose();
    super.dispose();
  }

  static const BoxStyle _column = BoxStyle(
    position: BoxPosition.relative,
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    minWidth: Length.zero,
  );

  /// The free part under the rows takes what is dropped there, and a list
  /// without rows has one as well.
  static const BoxStyle _fills = BoxStyle(
    grow: 1,
    minHeight: Length.px(WorkSize.row),
  );

  @protected
  List<BoxStyle> get styles => [_column, if (_dragsOnto) _fills];
  @protected
  List<Widget> rows(BuildContext context);

  @override
  Widget build(BuildContext context) {
    window = context
        .dependOnInheritedWidgetOfExactType<PageWindowScope>()
        ?.window;
    hovers = window?.hovers ?? true;
    _rightToLeft = WorkReading.isRightToLeft(context);
    _inside = RowScope.of(context)?.inside;
    _isBuilding = true;
    _settleSoon();
    return RowScope(
      hub: this,
      child: StyledBox(
        id: listId,
        semantics: BoxSemantics(role: BoxRole.group, label: widget.label),
        styles: [...styles, if (_isFree) RowLook.of(context).target],
        onKey: _onKey,
        children: [
          ...rows(context),
          if (selects || widget.onMove != null)
            StyledBox.text(
              _said,
              semantics: const BoxSemantics(live: BoxLive.polite),
              styles: const [BoxStyle.spokenOnly],
            ),
        ],
      ),
    );
  }
}
