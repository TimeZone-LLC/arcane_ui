import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/styled_box.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui/src/workbench/colors.dart';
import 'package:arcane_ui/src/workbench/page.dart';

double _shareOf(double share) => share.isNaN ? 0 : share.clamp(0, 1).toDouble();

/// The full part of a bar. It is drawn as a line, since a reader's own colors
/// leave out every ground.
class _Fill extends StatelessWidget {
  final double share, height;
  final Color color;
  const _Fill(this.share, {required this.height, required this.color});

  static const BoxStyle _grows = BoxStyle(
    shrink: 0,
    transitions: [
      BoxTransition(
        [BoxChange.width],
        duration: WorkMotion.calm,
        curve: WorkMotion.curve,
      ),
    ],
    on: [BoxOn(BoxWhen.reducedMotion, BoxStyle(transitions: []))],
  );

  /// The first thousandth already shows.
  static const BoxStyle _begun = BoxStyle(minWidth: Length.px(2));

  static final Map<int, BoxStyle> _widths = {};

  /// In quarters of a percent. Each width costs a host a rule, and the share
  /// of a long download goes through any number of them.
  static BoxStyle _widthOf(double share) {
    final int quarters = (share * 400).floor();
    return _widths[quarters] ??= BoxStyle(width: Length.percent(quarters / 4));
  }

  static final Map<(Color, double), BoxStyle> _lines = {};

  /// A line that is drawn in the colors of any reader.
  static BoxStyle line(Color color, double height) =>
      _lines[(color, height)] ??= BoxStyle(
        border: BoxLines.only(top: BoxLine(height, color)),
      );

  @override
  Widget build(BuildContext context) => StyledBox(
    styles: [
      _grows,
      _widthOf(_shareOf(share)),
      if (share > 0) _begun,
      line(color, height),
    ],
  );
}

/// A thin bar for a share between 0 and 1, at the end of a row or in the value
/// of a setting.
class WorkMeter extends StatelessWidget {
  final double share;

  /// In pixels. An endless one takes the room that is left.
  final double width;
  final WorkTone tone;

  /// What it measures, for a screen reader. Leave it out beside words that say
  /// the same.
  final String? label;

  /// Read instead of the percentage, such as `12 of 20 MB`.
  final String? value;
  final BoxRole _role;
  const WorkMeter(
    this.share, {
    this.width = 48,
    this.tone = WorkTone.accent,
    this.label,
    this.value,
    super.key,
  }) : _role = BoxRole.meter;

  /// How much of a piece of work is done, such as one of several uploads.
  const WorkMeter.progress(
    this.share, {
    this.width = 48,
    this.tone = WorkTone.accent,
    this.label,
    this.value,
    super.key,
  }) : _role = BoxRole.progressbar;

  static const double _height = 4;
  static const BoxStyle _track = BoxStyle(
    display: BoxDisplay.flex,
    height: Length.px(_height),
    corners: BoxCorners.all(Length.px(_height / 2)),
    overflowX: BoxOverflow.hidden,
    overflowY: BoxOverflow.hidden,
    on: [
      BoxOn(
        BoxWhen.forcedColors,
        BoxStyle(
          height: Length.px(_height + 2),
          border: BoxLines.all(BoxLine(1, Color(0xff000000))),
        ),
      ),
    ],
  );
  static const BoxStyle _rest = BoxStyle(
    width: Length.full,
    minWidth: Length.px(24),
  );

  @override
  Widget build(BuildContext context) {
    final WorkColors c = WorkColors.of(context);
    return StyledBox(
      semantics: label == null
          ? BoxSemantics.decoration
          : BoxSemantics(
              role: _role,
              label: label,
              range: BoxRange(
                (_shareOf(share) * 100).roundToDouble(),
                text: value ?? '${(_shareOf(share) * 100).round()}%',
              ),
            ),
      styles: [
        _track,
        if (width.isFinite)
          BoxStyle(width: Length.px(width), shrink: 0)
        else
          _rest,
        BoxStyle(background: c.divider),
      ],
      children: [
        _Fill(
          share,
          height: _height,
          color: tone == WorkTone.accent ? c.ring : c.inkOf(tone),
        ),
      ],
    );
  }
}

/// A line that shows that work runs, for [WorkFrame.progress] or the edge of a
/// part. It waits a moment, so that a short wait does not flash.
class WorkProgress extends StatelessWidget {
  /// What runs, such as `Saving`. Only a screen reader reads it.
  final String label;

  /// How much is done, from 0 to 1. Null while nobody knows.
  final double? share;
  final Duration after;
  const WorkProgress(
    this.label, {
    this.share,
    this.after = const Duration(milliseconds: 200),
    super.key,
  });

  static const double _height = 2;
  static const BoxStyle _line = BoxStyle(
    display: BoxDisplay.flex,
    height: Length.px(_height),
    overflowX: BoxOverflow.clip,
    overflowY: BoxOverflow.clip,
    shrink: 0,
  );

  /// A piece that runs along the line. Without motion it is the whole line.
  static BoxStyle _runs({required bool mirrored}) => BoxStyle(
    width: const Length.percent(30),
    shrink: 0,
    animation: BoxAnimation(
      [
        BoxFrame(
          0,
          BoxStyle(shift: Shift(x: Length.percent(mirrored ? 100 : -100))),
        ),
        BoxFrame(
          1,
          BoxStyle(shift: Shift(x: Length.percent(mirrored ? -334 : 334))),
        ),
      ],
      duration: const Duration(milliseconds: 1300),
      curve: BoxCurve.easeInOut,
      count: null,
    ),
    on: const [
      BoxOn(
        BoxWhen.reducedMotion,
        BoxStyle(width: Length.full, animation: BoxAnimation.none),
      ),
    ],
  );
  static final BoxStyle _toRight = _runs(mirrored: false);
  static final BoxStyle _toLeft = _runs(mirrored: true);

  static const List<BoxFrame> _appears = [
    BoxFrame(0, BoxStyle(opacity: 0)),
    BoxFrame(1, BoxStyle(opacity: 1)),
  ];
  static final Map<Duration, BoxStyle> _appearing = {};
  static BoxStyle _appearsAfter(Duration wait) => BoxStyle(
    animation: BoxAnimation(
      _appears,
      duration: WorkMotion.calm,
      delay: wait,
      holdsStart: true,
    ),
    on: [
      BoxOn(
        BoxWhen.reducedMotion,
        BoxStyle(
          animation: BoxAnimation(_appears, delay: wait, holdsStart: true),
        ),
      ),
    ],
  );

  @override
  Widget build(BuildContext context) {
    final Color color = WorkColors.of(context).ring;
    return StyledBox(
      semantics: BoxSemantics(
        role: BoxRole.progressbar,
        label: label,
        range: switch (share) {
          final double share => BoxRange(
            (_shareOf(share) * 100).roundToDouble(),
          ),
          null => null,
        },
      ),
      styles: [_line, _appearing[after] ??= _appearsAfter(after)],
      children: [
        if (share case final double share)
          _Fill(share, height: _height, color: color)
        else
          StyledBox(
            styles: [
              WorkReading.isRightToLeft(context) ? _toLeft : _toRight,
              _Fill.line(color, _height),
            ],
          ),
      ],
    );
  }
}
