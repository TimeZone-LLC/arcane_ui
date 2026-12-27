import 'dart:async';
import 'dart:math' as math;

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/row_drag.dart';
import 'package:arcane_ui/src/workbench/row_hub.dart';
import 'package:arcane_ui/src/workbench/row_list.dart';
import 'package:arcane_ui/src/workbench/row_look.dart';
import 'package:arcane_ui/src/workbench/row_scope.dart';
import 'package:arcane_ui/src/workbench/rows.dart';

/// Where a [WorkLongList] is scrolled to. A caller that holds on to it finds
/// the list in the same place again after it was away from the page.
class WorkListPlace {
  double _y = 0;
  (String id, {bool focuses})? _wanted;
  _WorkLongListState? _list;

  /// Scrolls until a row is in sight, and gives it the focus if it [focuses].
  /// A row that is not in the list yet shows as soon as it is.
  void show(String id, {bool focuses = false}) {
    _wanted = (id, focuses: focuses);
    _list?._lookSoon();
  }
}

/// Thousands of rows of one height, of which only those in sight are built.
///
/// It scrolls in the height that the space around it has, and has all the keys
/// of a [WorkList] for all of its rows.
class WorkLongList extends WorkRows {
  /// The ids of all rows from the top, each of them once. A change needs a new
  /// list, as the list looks at it only then.
  final List<String> ids;

  /// Builds the row at a place. It has the id at that place, whatever its own
  /// one says. Letters and the selection of all rows ask for each row of the
  /// list, so nothing slow belongs in here.
  final WorkRow Function(int index) row;

  /// The height of each row, which everything in it has to fit in. A finger
  /// gets at least 44 pixels.
  final double rowHeight;

  final WorkListPlace? place;
  const WorkLongList({
    required super.label,
    required this.ids,
    required this.row,
    this.rowHeight = WorkSize.row,
    this.place,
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
  State<WorkLongList> createState() => _WorkLongListState();
}

class _WorkLongListState extends RowHub<WorkLongList> {
  /// How many rows come and go together, and how many of these blocks are in
  /// the larger boxes that keep the page small.
  static const int _block = 8, _chapter = 64;

  /// The blocks that are there beyond those in sight.
  static const int _spare = 2;

  /// What is built where the height of the window is not known.
  static const int _blind = 32;

  final WorkListPlace _own = WorkListPlace();
  WorkListPlace get _place => widget.place ?? _own;
  late Map<String, int> _index = _indexed();

  /// The rows that have come into the list since it is there.
  final Set<String> _new = {};

  /// The blocks that are built, up to the one at [_to].
  int _from = 0, _to = 0;
  double? _height;
  double _seen = 0;

  /// The rows in sight, up to the second one.
  (int, int) _sight = (0, 0);

  /// Whether the list scrolls by itself. One that goes with the page has to let
  /// the wheel through.
  bool _holds = false;

  /// Where the list has to scroll once it is on the page.
  double? _due;

  /// A row that gets the focus as soon as it is there.
  String? _sought;

  /// Runs since the last jump to rows of which none was built. Until it ends
  /// the list does without spare blocks, as a drag of the scrollbar shows other
  /// rows in each frame.
  Timer? _jumped;
  final Map<int, Widget> _drawn = {};
  final List<VoidCallback> _follows = [];

  late List<BoxStyle> _rowStyles = [_sized(1)];
  final Map<int, BoxStyle> _rooms = {};

  double get _touchHeight => math.max(widget.rowHeight, RowLook.touch);
  double get _guess => hovers ? widget.rowHeight : _touchHeight;
  String get _body => '$listId-all';

  Map<String, int> _indexed() => {
    for (final (int index, String id) in widget.ids.indexed) id: index,
  };

  BoxStyle _sized(int rows) => BoxStyle(
    height: Length.px(rows * widget.rowHeight),
    on: [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(height: Length.px(rows * _touchHeight)),
      ),
    ],
  );

  @override
  List<String> get order => widget.ids;
  @override
  List<String> orderBefore(WorkLongList oldWidget) => oldWidget.ids;
  @override
  WorkRow? rowOf(String id) =>
      super.rowOf(id) ??
      switch (_index[id]) {
        final int index => widget.row(index),
        null => null,
      };
  @override
  bool isNew(String id) => _new.contains(id);
  @override
  bool get buildsAll => false;
  @override
  Iterable<String> get inSight {
    final (int first, int end) = _sight;
    return end > widget.ids.length ? const [] : widget.ids.getRange(first, end);
  }

  @override
  List<BoxStyle> get rowStyles => _rowStyles;
  @override
  int get pageRows => math.max(1, _seen ~/ (_height ?? _guess) - 1);

  @override
  Set<String> get held => {
    ...super.held,
    ?_sought,
    if (RowDrag.now case final RowDrag drag when drag.source == this) drag.held,
  };

  // The place

  /// The list scrolls by itself, or with what is around it where that gives it
  /// all the height it wants.
  @override
  PageScroll get scroller {
    final PageScroll? own = window!.scrollOf(listId);
    return own != null && own.maxY > 0 ? own : super.scroller;
  }

  @override
  (int, double) placeAt(double y) {
    final BoxArea? all = window?.areaOf(_body);
    if (all == null || widget.ids.isEmpty) return (widget.ids.length, 0);
    final double at = (y - all.top) / (all.height / widget.ids.length);
    if (at >= widget.ids.length) return (widget.ids.length, 0);
    return at < 0 ? (0, 0) : (at.floor(), at - at.floor());
  }

  void _lookSoon() => window?.afterBuild(_look);

  @override
  void settled() => _look();

  /// Follows the scroll and draws the rows that it brings into sight.
  void _look() {
    final PageWindow? window = this.window;
    if (!mounted || window == null) return;
    final BoxArea? all = window.areaOf(_body);
    if (all == null) {
      // A box that takes no part in the page forgets how far it was scrolled.
      _due = _place._y;
      return;
    }
    if (_follows.isEmpty) _follow(window);
    if (widget.ids.isEmpty) return;
    final double height = _height = all.height / widget.ids.length;
    if (_due case final double due) {
      _due = null;
      // At the start what stands above the list stays in sight.
      if (due > 0 || _y(this.scroller) > 0) _scrollTo(due);
    }
    final PageScroll scroller = this.scroller;
    final BoxArea view = scroller.area;
    final double top = math.max(view.top, 0);
    _seen = math.max(0, math.min(view.bottom, window.height) - top);
    // No row is in sight in a box without a height, so none can be left out.
    if (_seen <= 0) return;
    if (_place._wanted case (final String id, :final bool focuses)) {
      if (_index[id] case final int index) {
        _place._wanted = null;
        _new.add(id);
        final double at = index * height, y = _y(scroller);
        if (at < y || at + height > y + _seen) {
          _scrollTo(at - (_seen - height) / 2);
        }
        if (focuses) reach(id, scrolls: false);
      }
    }
    final double y = _place._y = math.max(0, _y(scroller));
    final int first = y ~/ height;
    final int end = math.min(((y + _seen) / height).ceil(), widget.ids.length);
    if (first ~/ _block >= _to || end <= _from * _block) {
      _jumped?.cancel();
      _jumped = Timer(const Duration(milliseconds: 100), () {
        _jumped = null;
        _look();
      });
    }
    _sight = (first, end);
    final bool holds = (window.scrollOf(listId)?.maxY ?? 0) > 0;
    if (_draw(first, end) || holds != _holds) {
      setState(() => _holds = holds);
    }
    offerStop();
  }

  /// How far the rows are scrolled in [scroller].
  double _y(PageScroll scroller) =>
      math.max(scroller.area.top, 0) - (window!.areaOf(_body)?.top ?? 0);

  void _scrollTo(double y) {
    final PageScroll scroller = this.scroller;
    final double by = y - _y(scroller);
    if (by.abs() >= .5) scroller.moveTo(y: scroller.y + by);
  }

  void _follow(PageWindow window) {
    _follows.addAll([
      window.onSize(listId, _look),
      ?window.scrollOf(listId)?.follow(_look),
      super.scroller.follow(_look),
    ]);
  }

  /// Returns whether the rows from [first] to [end] need other blocks than
  /// those that are built.
  bool _draw(int first, int end) {
    final int spare = _jumped == null ? _spare : 0;
    final int from = math.max(0, first ~/ _block - spare);
    final int to = math.min(
      (end / _block).ceil() + spare,
      (widget.ids.length / _block).ceil(),
    );
    if (from == _from && to == _to) return false;
    _from = from;
    _to = to;
    return true;
  }

  void _drawAt(double y, double height) {
    final int first = math.max(0, y) ~/ height;
    final double seen = _seen > 0 ? _seen : window?.height ?? 0;
    _draw(
      math.min(first, widget.ids.length),
      first + math.max((seen / height).ceil(), seen > 0 ? 0 : _blind),
    );
  }

  @override
  void reach(String id, {bool scrolls = true}) {
    final int? index = _index[id];
    final PageWindow? window = this.window;
    if (index == null || window == null) return;
    if (scrolls && _height != null) {
      final double at = index * _height!, y = _y(scroller);
      if (at < y) {
        _scrollTo(at);
      } else if (at + _height! > y + _seen) {
        _scrollTo(at + _height! - _seen);
      }
    }
    if (seats.containsKey(id)) return super.reach(id, scrolls: false);
    setState(() => _sought = id);
    window.afterBuild(() {
      if (_sought != id) return;
      _sought = null;
      if (mounted) super.reach(id, scrolls: false);
    });
  }

  // The rows

  @override
  void initState() {
    super.initState();
    _place._list = this;
  }

  @override
  void didUpdateWidget(WorkLongList oldWidget) {
    _drawn.clear();
    final WorkListPlace before = oldWidget.place ?? _own;
    if (before != _place) {
      if (before._list == this) before._list = null;
      _due = _place._y;
    }
    _place._list = this;
    if (widget.rowHeight != oldWidget.rowHeight) {
      _rooms.clear();
      _rowStyles = [_sized(1)];
    }
    if (!_isSame(oldWidget.ids)) _change(oldWidget.ids);
    super.didUpdateWidget(oldWidget);
  }

  bool _isSame(List<String> before) {
    final List<String> ids = widget.ids;
    if (identical(before, ids)) return true;
    if (before.length != ids.length) return false;
    for (int i = 0; i < ids.length; i++) {
      if (before[i] != ids[i]) return false;
    }
    return true;
  }

  /// Keeps what is in sight there while rows come and go above it. A list in
  /// another order stays where it is.
  void _change(List<String> before) {
    final Map<String, int> known = _index;
    _index = _indexed();
    _new
      ..removeWhere((String id) => !_index.containsKey(id))
      ..addAll(widget.ids.where((String id) => !known.containsKey(id)));
    final double height = _height ?? _guess;
    final double y = _due ?? _place._y;
    final int first = math.min(y ~/ height, before.length);
    int stay = before.take(first).where(_index.containsKey).length;
    int to = 0;
    while (stay > 0) {
      if (known.containsKey(widget.ids[to++])) stay--;
    }
    // What was scrolled away while there were no rows is due again.
    if (to != first || before.isEmpty) _due = y + (to - first) * height;
    _drawAt(_due ?? y, height);
  }

  @override
  void dispose() {
    for (final VoidCallback stop in _follows) {
      stop();
    }
    if (_place._list == this) _place._list = null;
    _jumped?.cancel();
    super.dispose();
  }

  /// In a column without a height the percentage counts as the height of all
  /// rows, where zero pixels would leave the list none.
  static const BoxStyle _long = BoxStyle(
    grow: 1,
    basis: Length.percent(0),
    minHeight: Length.zero,
    maxHeight: Length.percent(100),
    overflowX: BoxOverflow.hidden,
    overflowY: BoxOverflow.auto,
    anchorsScroll: false,
  );
  static const BoxStyle _holding = BoxStyle(holdsScrollY: true);
  static const BoxStyle _all = BoxStyle(shrink: 0);

  @override
  List<BoxStyle> get styles => [...super.styles, _long, if (_holds) _holding];

  /// A box of the height of [rows] rows. The few heights that there are keep
  /// their styles, so a scroll writes none.
  StyledBox _roomFor(int rows, [List<Widget> children = const []]) =>
      StyledBox(styles: [_rooms[rows] ??= _sized(rows)], children: children);

  Widget _blockAt(int block) {
    final int first = block * _block;
    final int end = math.min(first + _block, widget.ids.length);
    return _roomFor(end - first, [
      for (int index = first; index < end; index++)
        RowScope(
          hub: this,
          place: RowPlace(widget.ids[index], control: widget.ids[index]),
          child: widget.row(index),
        ),
    ]);
  }

  /// Every block has a place of its own on the page, so a scroll moves no row
  /// and none loses its focus or its menu.
  @override
  List<Widget> rows(BuildContext context) {
    if (_to == 0) {
      final double height = _guess;
      _due = _place._y;
      if (_place._wanted case (final String id, focuses: _)) {
        if (_index[id] case final int index) {
          _due = index * height - (window?.height ?? 0) / 2;
        }
      }
      _drawAt(_due!, height);
    }
    final Set<int> shown = {
      for (int block = _from; block < _to; block++) block,
      for (final String id in held)
        if (_index[id] case final int index) index ~/ _block,
    };
    final Set<int> chapters = {
      for (final int block in shown) block ~/ _chapter,
    };
    _drawn.removeWhere((int block, _) => !shown.contains(block));
    final int count = widget.ids.length;
    const int all = _block * _chapter;
    return [
      StyledBox(
        id: _body,
        styles: const [_all],
        children: [
          for (int at = 0; at < count; at += all)
            chapters.contains(at ~/ all)
                ? _roomFor(math.min(all, count - at), [
                    for (int i = at; i < math.min(at + all, count); i += _block)
                      shown.contains(i ~/ _block)
                          ? _drawn[i ~/ _block] ??= _blockAt(i ~/ _block)
                          : _roomFor(math.min(_block, count - i)),
                  ])
                : _roomFor(math.min(all, count - at)),
        ],
      ),
    ];
  }
}
