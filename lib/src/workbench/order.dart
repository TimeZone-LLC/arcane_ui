import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/row_drag.dart';
import 'package:arcane_ui/src/workbench/row_hub.dart';
import 'package:arcane_ui/src/workbench/row_list.dart';
import 'package:arcane_ui/src/workbench/row_look.dart';
import 'package:arcane_ui/src/workbench/row_scope.dart';
import 'package:arcane_ui/src/workbench/rows.dart';
import 'package:arcane_ui/src/workbench/states.dart';
import 'package:meta/meta.dart';

/// One item of a [WorkOrder].
@immutable
class WorkOrderItem {
  /// The row of the item, which needs an [WorkRow.id]. The item is open while
  /// the row is expanded. The way to remove it belongs into its tools, with
  /// [WorkRow.keepsTools].
  final WorkRow row;

  /// Builds what is under the row while the item is open.
  final Widget Function()? builder;
  const WorkOrderItem(this.row, {this.builder});
}

/// Settings whose order counts, such as the steps of an action. Each opens in
/// place under its row.
///
/// The rows move as those of a [WorkList] do, and an open item moves with all
/// that is in it. An item can hold a list of its own.
class WorkOrder extends StatelessWidget {
  /// What the items are, such as `Actions`.
  final String label;
  final List<WorkOrderItem> items;

  /// See [WorkRows.selected].
  final Set<String>? selected;
  final ValueChanged<Set<String>>? onSelected;
  final bool? checks;

  /// See [WorkRows.onMove].
  final void Function(int from, int to)? onMove;
  final bool Function(int from, int to)? canMove;

  /// See [WorkRows.onTake].
  final void Function(List<String> from, int to)? onTake;
  final bool Function(List<String> from, int to)? canTake;
  final WorkDragGroup? group;

  /// See [WorkRows.onKey].
  final bool Function(KeyPress press, String id)? onKey;
  final ValueChanged<String?>? onFocused;
  final WorkListWords words;

  /// Adds an item, at the end of the list. Items of the [group] can be dropped
  /// on it as well.
  final Widget? add;
  const WorkOrder({
    required this.label,
    required this.items,
    this.selected,
    this.onSelected,
    this.checks,
    this.onMove,
    this.canMove,
    this.onTake,
    this.canTake,
    this.group,
    this.onKey,
    this.onFocused,
    this.words = const WorkListWords(),
    this.add,
    super.key,
  });

  static const BoxStyle _column = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    shrink: 0,
    minWidth: Length.zero,
  );
  static const BoxStyle _add = BoxStyle(
    display: BoxDisplay.flex,
    padding: Insets.symmetric(
      horizontal: Length.px(4),
      vertical: Length.px(WorkSize.gap),
    ),
  );

  @override
  Widget build(BuildContext context) => StyledBox(
    styles: const [_column],
    children: [
      WorkList(
        label: label,
        selected: selected,
        onSelected: onSelected,
        checks: checks,
        onMove: onMove,
        canMove: canMove,
        onTake: onTake,
        canTake: canTake,
        group: group,
        onKey: onKey,
        onFocused: onFocused,
        words: words,
        children: [
          for (final WorkOrderItem item in items)
            _Item(item, key: ValueKey<String>(item.row.id!)),
          if (add case final Widget add)
            RowScope(
              key: const ValueKey<String>('add'),
              inside: RowScope.of(context)?.inside,
              child: StyledBox(styles: const [_add], children: [add]),
            ),
        ],
      ),
    ],
  );
}

class _Item extends StatefulWidget {
  final WorkOrderItem item;
  const _Item(this.item, {super.key});
  @override
  State<_Item> createState() => _ItemState();
}

class _ItemState extends State<_Item> {
  RowHub<WorkRows>? _hub;
  VoidCallback? _leave;

  void _refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _leave?.call();
    super.dispose();
  }

  static const BoxStyle _box = BoxStyle(
    position: BoxPosition.relative,
    layer: 0,
    shrink: 0,
    minWidth: Length.zero,
  );
  static const BoxStyle _closed = BoxStyle(
    padding: Insets.symmetric(vertical: Length.px(2)),
  );
  static const BoxStyle _open = BoxStyle(
    padding: Insets.only(top: Length.px(2)),
  );

  @override
  Widget build(BuildContext context) {
    final WorkRow row = widget.item.row;
    final String id = row.id!;
    final RowHub<WorkRows> hub = RowScope.of(context)!.hub!;
    if (hub != _hub) {
      _leave?.call();
      _hub = hub;
      _leave = hub.followRow(id, _refresh);
    }
    final RowLook look = RowLook.of(context);
    final RowMark mark = hub.markOf(id);
    final String box = '$id-item';
    final Widget Function()? builder = row.expanded ?? false
        ? widget.item.builder
        : null;
    return StyledBox(
      id: box,
      styles: [
        _box,
        if (builder == null) ...[_closed, look.rule] else _open,
        if (hub.isDragged(id)) RowLook.dimmed,
      ],
      children: [
        RowScope(
          hub: hub,
          place: RowPlace(id, control: id, box: box, keepsGrip: true),
          child: row,
        ),
        if (builder != null) ...[
          RowScope(
            inside: (hub, id),
            child: WorkFade(show: id, child: builder()),
          ),
          StyledBox(
            semantics: BoxSemantics.decoration,
            styles: [look.ruleOver],
          ),
        ],
        if (mark != RowMark.none)
          StyledBox(
            semantics: BoxSemantics.decoration,
            styles: [mark == RowMark.before ? look.before : look.after],
          ),
      ],
    );
  }
}
