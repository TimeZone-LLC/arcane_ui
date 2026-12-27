import 'dart:async';

import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/floating.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/icons.dart';
import 'package:arcane_ui/src/page_window.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/screens.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/frame.dart';
import 'package:arcane_ui/src/workbench/slide.dart';
import 'package:arcane_ui/src/workbench/states.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// What the reader can do about a [WorkNotice].
class WorkAction {
  final String label;
  final VoidCallback onPressed;

  /// It has been pressed and is at work, so it cannot be pressed again.
  final bool busy;
  const WorkAction(this.label, this.onPressed, {this.busy = false});
}

/// Something that lasts until it is dealt with: a lost connection, unsaved
/// work, a newer version. An answer to an action is a toast instead.
class WorkNotice {
  /// Tells one notice from another across builds.
  final String id;
  final WorkTone tone;
  final String text;

  /// The first one is the way out of it.
  final List<WorkAction> actions;

  /// Null keeps the notice until its cause is gone.
  final VoidCallback? onDismiss;
  const WorkNotice({
    required this.id,
    required this.tone,
    required this.text,
    this.actions = const [],
    this.onDismiss,
  });

  static int _urgency(WorkTone tone) => switch (tone) {
    WorkTone.problem => 0,
    WorkTone.warning => 1,
    WorkTone.accent => 2,
    WorkTone.success => 3,
    WorkTone.neutral => 4,
  };

  /// The most urgent first. Equal ones keep their order.
  static List<WorkNotice> ranked(Iterable<WorkNotice> notices) => [
    for (int urgency = 0; urgency < WorkTone.values.length; urgency++)
      ...notices.where((notice) => _urgency(notice.tone) == urgency),
  ];
}

/// One line under the toolbar with the most urgent of the [notices]. The
/// others wait behind a count.
///
/// The line slides in with the first notice and out after the last one, so
/// keep the widget on the page and give it an empty list.
///
/// In a narrow window the words end in dots, so that the buttons stay beside
/// them. A tap on the words shows all of them.
class WorkNotices extends StatefulWidget {
  final List<WorkNotice> notices;

  /// The words on the button that shows the others, such as `2 more`.
  final String Function(int count) more;
  final String less, dismiss;
  const WorkNotices(
    this.notices, {
    this.more = _more,
    this.less = 'Show one',
    this.dismiss = 'Dismiss',
    super.key,
  });
  static String _more(int count) => '$count more';

  @override
  State<WorkNotices> createState() => _WorkNoticesState();
}

int _strips = 0;

class _WorkNoticesState extends State<WorkNotices> {
  late final WorkSlide _slide = WorkSlide('work-notices-${_strips++}', () {
    if (mounted) setState(() {});
  });

  /// The last one stays here until its line has gone.
  late List<WorkNotice> _shown;
  bool _all = false;
  late int _lines;

  /// The id of the notice with the focus.
  String? _within;

  /// The id of the notice that lost the focus as its action went to work.
  String? _worked;

  /// The height that the strip slides to.
  double _height = 0;
  String get _linesId => '${_slide.id}-lines';

  /// Whether the words have to fit into what the buttons leave of the line.
  bool _cuts = false;
  VoidCallback? _stop;

  @override
  void initState() {
    _shown = WorkNotice.ranked(widget.notices);
    _lines = _shown.isEmpty ? 0 : 1;
  }

  @override
  void dispose() {
    _slide.stop();
    _stop?.call();
  }

  bool get _narrow {
    final double width = PageWindow.of(context).width;
    return width > 0 && width <= 560;
  }

  void _onResize() {
    if (mounted && _narrow != _cuts) setState(() {});
  }

  @override
  void didUpdateWidget(WorkNotices oldWidget) {
    _show(all: _all);
    final String? left = _within ?? _worked;
    if (left == null || widget.notices.any((notice) => notice.id == left)) {
      return;
    }
    // The app may give the focus to something else.
    final PageWindow window = PageWindow.of(context);
    window.afterBuild(
      () => scheduleMicrotask(() {
        if (!mounted) return;
        final bool slides = widget.notices.isEmpty && _within == left;
        if (slides || !window.hasFocus) window.focus(WorkFrame.workId);
        if (_within == left) _within = null;
        _worked = null;
      }),
    );
  }

  void _show({required bool all}) {
    final List<WorkNotice> next = WorkNotice.ranked(widget.notices);
    if (next.isNotEmpty) {
      _shown = next;
      _all = all && _lines > 0 && next.length > 1;
    }
    final int lines = next.isEmpty
        ? 0
        : _all
        ? next.length
        : 1;
    if (lines == _lines) return;
    _lines = lines;
    final PageWindow window = PageWindow.of(context);
    if (!_slide.moves) _height = window.areaOf(_slide.id)?.height ?? 0;
    _slide.start(window, () {
      _height = _lines == 0 ? 0 : window.areaOf(_linesId)?.height ?? 0;
    });
  }

  void _unfold() {
    // The build has to wait already, as the slide measures after it.
    setState(() {});
    _show(all: !_all);
  }

  static const BoxStyle _line = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(8),
    minHeight: Length.px(36),
    padding: Insets.symmetric(
      horizontal: Length.px(12),
      vertical: Length.px(4),
    ),
  );

  /// Tools that leave the words no room go under them, never off the page.
  static const BoxStyle _folds = BoxStyle(wrap: true);
  static const BoxStyle _text = BoxStyle(
    grow: 1,
    basis: Length.zero,
    minWidth: Length.px(180),
    wordBreaking: WordBreaking.breakWord,
  );
  static const BoxStyle _place = BoxStyle(
    grow: 1,
    basis: Length.zero,
    minWidth: Length.px(64),
  );

  /// A finger finds the words above and below the line as well.
  static const BoxStyle _cut = BoxStyle(
    display: BoxDisplay.block,
    whiteSpace: WhiteSpace.nowrap,
    overflowX: BoxOverflow.hidden,
    ellipsis: true,
    on: [
      BoxOn(
        BoxWhen.coarsePointer,
        BoxStyle(
          minHeight: Length.px(44),
          padding: Insets.symmetric(vertical: Length.px(13)),
          margin: Insets.symmetric(vertical: Length.px(-13)),
        ),
      ),
    ],
  );
  static const BoxStyle _tools = BoxStyle(
    display: BoxDisplay.flex,
    align: BoxAlign.center,
    columnGap: Length.px(4),
    shrink: 0,
    maxWidth: Length.percent(100),
  );

  static IconData _icon(WorkTone tone) => switch (tone) {
    WorkTone.problem => ArcaneIcon.circleAlert,
    WorkTone.warning => ArcaneIcon.triangleAlert,
    WorkTone.success => ArcaneIcon.circleCheck,
    WorkTone.accent || WorkTone.neutral => ArcaneIcon.info,
  };

  Widget _words(String text) => _cuts
      ? StyledBox(
          styles: const [_place],
          children: [
            ArcaneTooltip(
              text: text,
              position: FloatingPosition.bottomStart,
              child: StyledBox(
                tag: BoxTag.span,
                tabIndex: 0,
                semantics: BoxSemantics(role: BoxRole.note, label: text),
                styles: const [_cut],
                children: [TextRun(text)],
              ),
            ),
          ],
        )
      : StyledBox.text(text, styles: const [_text]);

  Widget _notice(WorkNotice notice, WorkColors c, {Widget? others}) => WorkFade(
    key: ValueKey<String>(notice.id),
    show: notice.id,
    child: StyledBox(
      semantics: BoxSemantics(
        role: notice.tone == WorkTone.problem ? BoxRole.alert : BoxRole.status,
      ),
      onFocus: (bool within) {
        if (within) {
          _within = notice.id;
          _worked = null;
        } else if (_within == notice.id) {
          _within = null;
          if (notice.actions.any((action) => action.busy)) _worked = notice.id;
        }
      },
      styles: [
        _line,
        if (_cuts) _folds,
        BoxStyle(
          background: c.groundOf(notice.tone),
          border: BoxLines.only(bottom: BoxLine(1, c.divider)),
        ),
      ],
      children: [
        Icon.catalogue(
          _icon(notice.tone),
          size: IconSize.sm,
          tint: c.inkOf(notice.tone),
        ),
        _words(notice.text),
        StyledBox(
          styles: [_tools, if (_cuts) _folds],
          children: [
            for (final (int index, WorkAction action) in notice.actions.indexed)
              Button(
                label: action.label,
                size: ButtonSize.sm,
                variant: index == 0
                    ? ButtonVariant.outline
                    : ButtonVariant.ghost,
                loading: action.busy,
                // The words stay, so nothing beside them moves.
                loadingLabel: action.label,
                onPressed: action.onPressed,
              ),
            ?others,
            if (notice.onDismiss case final VoidCallback dismiss)
              IconButton(
                icon: ArcaneIcon.x(size: IconSize.sm),
                tooltip: widget.dismiss,
                size: ButtonSize.iconSm,
                onPressed: dismiss,
              ),
          ],
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final bool leaves = widget.notices.isEmpty;
    if (leaves && !_slide.moves) return const SizedBox.shrink();
    _stop ??= PageWindow.of(context).onResize(_onResize);
    _cuts = _narrow;
    final WorkColors c = WorkColors.of(context);
    final int others = _shown.length - 1;
    return StyledBox(
      id: _slide.id,
      inert: leaves,
      styles: [
        const BoxStyle(shrink: 0),
        if (_slide.moves) ...[
          WorkSlide.high,
          BoxStyle(height: Length.px(_height), on: const [WorkSlide.still]),
        ],
      ],
      children: [
        StyledBox(
          id: _linesId,
          styles: const [
            BoxStyle(display: BoxDisplay.flex, direction: FlexDirection.column),
          ],
          children: [
            for (final (int index, WorkNotice notice)
                in _shown.take(_all ? _shown.length : 1).indexed)
              _notice(
                notice,
                c,
                others: index > 0 || others == 0
                    ? null
                    : Button(
                        label: _all ? widget.less : widget.more(others),
                        size: ButtonSize.sm,
                        variant: ButtonVariant.ghost,
                        onPressed: _unfold,
                      ),
              ),
          ],
        ),
      ],
    );
  }
}
