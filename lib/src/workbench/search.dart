import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/field_styles.dart';

/// A line that narrows the list under it while the reader types.
class WorkSearch extends StatefulWidget {
  /// What it searches, such as `Search files`. The field has no other name.
  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  /// Runs with Enter, such as to open the first match.
  final VoidCallback? onSubmitted;

  /// Follows the keys that the field leaves, such as the arrow down into the
  /// list. Escape empties the field first.
  final KeyHandler? onKey;
  final bool autofocus;

  /// For a key that brings the focus here.
  final String? id;
  final String clearLabel;

  /// How many entries match, while something is typed.
  final int? matches;

  /// What a screen reader has to know of a list that the arrow keys move in
  /// while the focus stays here: the role [BoxRole.combobox], the id of the
  /// list as [BoxSemantics.controls] and that of the active row as
  /// [BoxSemantics.activeChild]. A [WorkSuggest] hands it over ready.
  final BoxSemantics semantics;
  const WorkSearch({
    required this.label,
    required this.value,
    required this.onChanged,
    this.onSubmitted,
    this.onKey,
    this.autofocus = false,
    this.id,
    this.clearLabel = 'Clear',
    this.matches,
    this.semantics = const BoxSemantics(),
    super.key,
  });

  @override
  State<WorkSearch> createState() => _WorkSearchState();
}

class _WorkSearchState extends State<WorkSearch> {
  late final String _made = freshId('search');

  static const BoxStyle _frame = BoxStyle(
    columnGap: Length.px(6),
    padding: Insets.symmetric(horizontal: Length.px(7)),
  );
  static const BoxStyle _clear = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    justify: BoxAlign.center,
    width: Length.px(20),
    height: Length.px(20),
    corners: BoxCorners.all(Length.px(4)),
    cursor: BoxCursor.pointer,
    on: [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(
          width: Length.px(FieldStyles.touchHeight),
          height: Length.px(FieldStyles.touchHeight),
          margin: Insets.symmetric(horizontal: Length.px(-7)),
        ),
      ),
    ],
  );
  static const BoxStyle _count = BoxStyle(
    fontSize: Length.rem(11 / 16),
    tabularFigures: true,
  );

  void _empty() {
    PageWindow.of(context).focus(widget.id ?? _made);
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final FieldLook look = FieldLook(WorkColors.of(context));
    final WorkSearch search = widget;
    return StyledBox(
      semantics: const BoxSemantics(role: BoxRole.search),
      styles: [FieldStyles.frame, FieldStyles.row, _frame, look.frame()],
      children: [
        Icon.catalogue(
          ArcaneIcon.search,
          size: IconSize.sm,
          tint: look.c.muted,
        ),
        StyledField(
          id: search.id ?? _made,
          type: TextInputType.search,
          value: search.value,
          placeholder: search.label,
          semantics: saying(search.semantics, label: search.label),
          autocomplete: 'off',
          spellcheck: false,
          autofocus: search.autofocus,
          onChanged: search.onChanged,
          onSubmitted: switch (search.onSubmitted) {
            final VoidCallback submit => (_) => submit(),
            null => null,
          },
          onKey: (press) {
            if (press.key == BoxKey.escape && search.value.isNotEmpty) {
              search.onChanged('');
              return true;
            }
            return search.onKey?.call(press) ?? false;
          },
          styles: const [FieldStyles.line],
          placeholderStyle: look.muted,
        ),
        if (search.value.isNotEmpty) ...[
          if (search.matches case final int matches)
            StyledBox.text(
              '$matches',
              semantics: const BoxSemantics(live: BoxLive.polite),
              styles: [_count, look.muted],
            ),
          StyledBox(
            tag: BoxTag.button,
            onTap: _empty,
            semantics: BoxSemantics(label: search.clearLabel),
            styles: [_clear, look.muted, look.hovered],
            children: [ArcaneIcon.x(size: IconSize.xs)],
          ),
        ],
      ],
    );
  }
}
