import 'dart:async';

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/indicators.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/progress.dart';

/// Shows other content with a short fade whenever [show] changes.
///
/// Only for what takes the place of something else, such as the view of
/// another file. A part that follows live values keeps one [show].
class WorkFade extends StatelessWidget {
  final Object show;

  /// Fills the height that is left in a column, such as the content of a
  /// frame.
  final bool fills;
  final Widget child;
  const WorkFade({
    required this.show,
    this.fills = false,
    required this.child,
    super.key,
  });

  static const BoxStyle _in = BoxStyle(
    animation: BoxAnimation(
      [BoxFrame(0, BoxStyle(opacity: 0)), BoxFrame(1, BoxStyle(opacity: 1))],
      duration: WorkMotion.calm,
      curve: WorkMotion.curve,
    ),
    on: [BoxOn(BoxWhen.reducedMotion, BoxStyle(animation: BoxAnimation.none))],
  );
  static const BoxStyle _filling = BoxStyle(
    display: BoxDisplay.flex,
    direction: FlexDirection.column,
    grow: 1,
    minWidth: Length.zero,
    minHeight: Length.zero,
  );

  @override
  Widget build(BuildContext context) => StyledBox(
    key: ValueKey<Object>(show),
    styles: [if (fills) _filling, _in],
    children: [child],
  );
}

const BoxStyle _center = BoxStyle(
  display: BoxDisplay.flex,
  direction: FlexDirection.column,
  align: BoxAlign.center,
  justify: BoxAlign.center,
  rowGap: Length.px(10),
  grow: 1,
  minHeight: Length.zero,
  padding: Insets.all(Length.px(24)),
  textAlign: TextAlign.center,
);
const BoxStyle _title = BoxStyle(
  fontSize: Length.rem(14 / 16),
  weight: 600,
  maxWidth: Length.px(420),
);
const BoxStyle _reason = BoxStyle(
  maxWidth: Length.px(420),
  leading: 1.45,
  wordBreaking: WordBreaking.anywhere,
);
const BoxStyle _actions = BoxStyle(
  display: BoxDisplay.flex,
  wrap: true,
  justify: BoxAlign.center,
  rowGap: Length.px(WorkSize.gap),
  columnGap: Length.px(WorkSize.gap),
  margin: Insets.only(top: Length.px(4)),
);

/// Stands in for content that is on its way. It stays empty for a moment, so
/// that a short wait does not flash.
///
/// The [label] is announced once. What changes belongs into [share] and
/// [detail], or a screen reader would read every step.
class WorkLoading extends StatefulWidget {
  /// What is on its way, such as `Reading the server`.
  final String label;

  /// How much is there, from 0 to 1. Null while nobody knows.
  final double? share;

  /// A second line that may change all the time, such as `120 of 340`.
  final String? detail;
  final Duration after;
  const WorkLoading(
    this.label, {
    this.share,
    this.detail,
    this.after = const Duration(milliseconds: 200),
    super.key,
  });

  @override
  State<WorkLoading> createState() => _WorkLoadingState();
}

class _WorkLoadingState extends State<WorkLoading> {
  Timer? _wait;
  late bool _shown = widget.after == Duration.zero;

  @override
  void initState() {
    if (_shown) return;
    _wait = Timer(widget.after, () {
      if (mounted) setState(() => _shown = true);
    });
  }

  @override
  void dispose() => _wait?.cancel();

  static const BoxStyle _detail = BoxStyle(
    fontSize: Length.rem(12 / 16),
    tabularFigures: true,
  );

  @override
  Widget build(BuildContext context) {
    final BoxStyle muted = BoxStyle(color: WorkColors.of(context).muted);
    final double? share = widget.share;
    return StyledBox(
      styles: const [_center],
      children: [
        if (_shown)
          if (share == null)
            const ArcaneLoadingSpinner()
          else
            WorkMeter.progress(
              share,
              width: 180,
              label: widget.label,
              value: widget.detail,
            ),
        StyledBox(
          semantics: const BoxSemantics(role: BoxRole.status),
          children: [
            if (_shown) StyledBox.text(widget.label, styles: [muted]),
          ],
        ),
        if (widget.detail case final String detail when _shown)
          StyledBox.text(
            detail,
            // The bar has read it already.
            semantics: BoxSemantics(hidden: share != null),
            styles: [_detail, muted],
          ),
      ],
    );
  }
}

/// Says why a place is empty and offers the way out of it.
class WorkEmpty extends StatelessWidget {
  final String title;
  final String? reason;
  final IconData? icon;
  final List<Widget> actions;

  /// Whether the place is empty because something went wrong.
  final bool failed;
  const WorkEmpty({
    required this.title,
    this.reason,
    this.icon,
    this.actions = const [],
    super.key,
  }) : failed = false;

  /// Says what went wrong, and offers what to do about it.
  const WorkEmpty.failed({
    required this.title,
    this.reason,
    this.icon,
    this.actions = const [],
    super.key,
  }) : failed = true;

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    return StyledBox(
      styles: const [_center],
      semantics: BoxSemantics(role: failed ? BoxRole.alert : null),
      children: [
        if (icon case final IconData icon)
          Icon.catalogue(
            icon,
            size: IconSize.lg,
            tint: failed ? c.problem : c.muted,
          ),
        StyledBox.text(
          title,
          tag: BoxTag.p,
          styles: [
            _title,
            if (failed && icon == null) BoxStyle(color: c.problem),
          ],
        ),
        if (reason case final String reason)
          StyledBox.text(
            reason,
            tag: BoxTag.p,
            styles: [
              _reason,
              BoxStyle(color: c.muted),
            ],
          ),
        if (actions.isNotEmpty)
          StyledBox(styles: const [_actions], children: actions),
      ],
    );
  }
}
