import 'dart:math' as math;

import 'package:arcane_ui/src/typography.dart';
import 'package:meta/meta.dart';

/// The measures that a relative [Length] is worked out from, in pixels.
@immutable
class LengthScale {
  /// What a percentage refers to. Null where the box has no definite size.
  final double? whole;
  final double viewportWidth, viewportHeight;

  /// The font size of the page and of the element, and the width of its zero.
  final double rem, em, ch;

  /// The size inside the nearest container. Null where there is none.
  final double? containerWidth, containerHeight;
  const LengthScale({
    this.whole,
    required this.viewportWidth,
    required this.viewportHeight,
    this.rem = 16,
    this.em = 16,
    double? ch,
    this.containerWidth,
    this.containerHeight,
  }) : ch = ch ?? em / 2;

  LengthScale of(double? whole) => LengthScale(
    whole: whole,
    viewportWidth: viewportWidth,
    viewportHeight: viewportHeight,
    rem: rem,
    em: em,
    ch: ch,
    containerWidth: containerWidth,
    containerHeight: containerHeight,
  );
}

String _number(double value) {
  if (value == value.roundToDouble() && value.abs() < 1e15) {
    return '${value.toInt()}';
  }
  return '$value';
}

enum LengthUnit {
  px('px'),
  percent('%'),
  rem('rem'),
  em('em'),
  ch('ch'),
  vw('vw'),
  vh('vh'),
  dvh('dvh'),
  cqw('cqw'),
  cqh('cqh');

  final String css;
  const LengthUnit(this.css);
}

/// A distance that follows the page, the text or the box around it.
@immutable
sealed class Length {
  const Length();

  const factory Length.px(double value) = _Measure.px;
  const factory Length.percent(double value) = _Measure.percent;
  const factory Length.rem(double value) = _Measure.rem;
  const factory Length.em(double value) = _Measure.em;
  const factory Length.ch(double value) = _Measure.ch;
  const factory Length.vw(double value) = _Measure.vw;
  const factory Length.vh(double value) = _Measure.vh;

  /// The height that stays free when a mobile browser shows its bars.
  const factory Length.dvh(double value) = _Measure.dvh;

  /// Hundredths of the width inside the nearest box around this one with a
  /// [BoxStyle.container], or of the window without one.
  const factory Length.cqw(double value) = _Measure.cqw;

  /// The same of the height, which takes [BoxStyle.containsHeight].
  const factory Length.cqh(double value) = _Measure.cqh;
  const factory Length.clamp(Length min, Length value, Length max) = _Clamp;
  const factory Length.min(List<Length> of) = _Least;
  const factory Length.max(List<Length> of) = _Most;
  const factory Length.sum(List<Length> of) = _Sum;
  const factory Length.times(Length of, double factor) = _Times;

  static const Length zero = _Measure.px(0);
  static const Length full = _Measure.percent(100);

  /// The size that the layout around the box gives it.
  static const Length auto = LengthKeyword._('auto');
  static const Length minContent = LengthKeyword._('min-content');
  static const Length maxContent = LengthKeyword._('max-content');
  static const Length fitContent = LengthKeyword._('fit-content');

  /// Lifts a limit such as a maximum width that an earlier style has set.
  static const Length none = LengthKeyword._('none');

  String get css => _term;

  /// How the length reads inside a calculation.
  String get _term;

  /// Pixels, or null for a keyword and for a share of an unknown whole.
  double? resolve(LengthScale scale);
}

final class _Measure extends Length {
  final double value;
  final LengthUnit unit;
  const _Measure.px(this.value) : unit = LengthUnit.px;
  const _Measure.percent(this.value) : unit = LengthUnit.percent;
  const _Measure.rem(this.value) : unit = LengthUnit.rem;
  const _Measure.em(this.value) : unit = LengthUnit.em;
  const _Measure.ch(this.value) : unit = LengthUnit.ch;
  const _Measure.vw(this.value) : unit = LengthUnit.vw;
  const _Measure.vh(this.value) : unit = LengthUnit.vh;
  const _Measure.dvh(this.value) : unit = LengthUnit.dvh;
  const _Measure.cqw(this.value) : unit = LengthUnit.cqw;
  const _Measure.cqh(this.value) : unit = LengthUnit.cqh;

  @override
  String get css => value == 0 && unit == LengthUnit.px ? '0' : _term;

  @override
  String get _term => '${_number(value)}${unit.css}';

  @override
  double? resolve(LengthScale scale) => switch (unit) {
    LengthUnit.px => value,
    LengthUnit.percent => switch (scale.whole) {
      final double whole => whole * value / 100,
      null => null,
    },
    LengthUnit.rem => value * scale.rem,
    LengthUnit.em => value * scale.em,
    LengthUnit.ch => value * scale.ch,
    LengthUnit.vw => value * scale.viewportWidth / 100,
    LengthUnit.vh || LengthUnit.dvh => value * scale.viewportHeight / 100,
    LengthUnit.cqw =>
      value * (scale.containerWidth ?? scale.viewportWidth) / 100,
    LengthUnit.cqh =>
      value * (scale.containerHeight ?? scale.viewportHeight) / 100,
  };

  @override
  bool operator ==(Object other) =>
      other is _Measure && value == other.value && unit == other.unit;
  @override
  int get hashCode => Object.hash(value, unit);
}

final class LengthKeyword extends Length {
  final String word;
  const LengthKeyword._(this.word);
  @override
  String get _term => word;
  @override
  double? resolve(LengthScale scale) => null;
}

List<double>? _resolved(List<Length> parts, LengthScale scale) {
  final List<double> values = [];
  for (final Length part in parts) {
    final double? value = part.resolve(scale);
    if (value == null) return null;
    values.add(value);
  }
  return values;
}

final class _Clamp extends Length {
  final Length min, value, max;
  const _Clamp(this.min, this.value, this.max);
  @override
  String get _term => 'clamp(${min._term}, ${value._term}, ${max._term})';
  @override
  double? resolve(LengthScale scale) {
    final List<double>? parts = _resolved([min, value, max], scale);
    if (parts == null) return null;
    return math.max(parts[0], math.min(parts[1], parts[2]));
  }

  @override
  bool operator ==(Object other) =>
      other is _Clamp &&
      min == other.min &&
      value == other.value &&
      max == other.max;
  @override
  int get hashCode => Object.hash(min, value, max);
}

abstract final class _Several extends Length {
  final List<Length> of;
  const _Several(this.of);

  double _join(double a, double b);

  @override
  double? resolve(LengthScale scale) => _resolved(of, scale)?.reduce(_join);

  @override
  bool operator ==(Object other) =>
      other is _Several &&
      other.runtimeType == runtimeType &&
      sameItems(of, other.of);
  @override
  int get hashCode => Object.hash(runtimeType, Object.hashAll(of));
}

final class _Least extends _Several {
  const _Least(super.of);
  @override
  String get _term => 'min(${of.map((part) => part._term).join(', ')})';
  @override
  double _join(double a, double b) => math.min(a, b);
}

final class _Most extends _Several {
  const _Most(super.of);
  @override
  String get _term => 'max(${of.map((part) => part._term).join(', ')})';
  @override
  double _join(double a, double b) => math.max(a, b);
}

final class _Sum extends _Several {
  const _Sum(super.of);
  @override
  String get css => 'calc(${of.map((part) => part._term).join(' + ')})';
  @override
  String get _term => '(${of.map((part) => part._term).join(' + ')})';
  @override
  double _join(double a, double b) => a + b;
}

final class _Times extends Length {
  final Length of;
  final double factor;
  const _Times(this.of, this.factor);
  @override
  String get css => 'calc($_product)';
  @override
  String get _term => '($_product)';
  String get _product => '${of._term} * ${_number(factor)}';
  @override
  double? resolve(LengthScale scale) => switch (of.resolve(scale)) {
    final double value => value * factor,
    null => null,
  };
  @override
  bool operator ==(Object other) =>
      other is _Times && of == other.of && factor == other.factor;
  @override
  int get hashCode => Object.hash(of, factor);
}

/// Whether two lists hold equal items in the same order.
bool sameItems<T>(List<T>? a, List<T>? b) {
  if (identical(a, b)) return true;
  if (a == null || b == null || a.length != b.length) return false;
  for (int i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The color of the text inside the box.
final class TextInk extends Color {
  const TextInk() : super(0x00000001);
  @override
  bool operator ==(Object other) => other is TextInk;
  @override
  int get hashCode => 0x7e47;
}

/// A color with an exact opacity. [Color] rounds it to one of 256 steps, which
/// can shift the blended result by one.
final class Tint extends Color {
  final double opacity;

  /// [rgb] is written as `0xRRGGBB`.
  const Tint(int rgb, this.opacity)
    : super(((opacity * 255 + .5) ~/ 1) << 24 | rgb);
  @override
  bool operator ==(Object other) =>
      other is Tint && value == other.value && opacity == other.opacity;
  @override
  int get hashCode => Object.hash(value, opacity);
}

/// Space on each side of a box. A side without a value keeps what an earlier
/// style has set.
@immutable
class Insets {
  final Length? top, right, bottom, left;

  /// The sides where a line of text begins and ends, which change places on a
  /// page that reads from right to left. They win over [left] and [right]
  /// unless a later style sets both of those.
  final Length? start, end;
  const Insets.only({
    this.top,
    this.right,
    this.bottom,
    this.left,
    this.start,
    this.end,
  });
  const Insets.all(Length value)
    : this.only(top: value, right: value, bottom: value, left: value);
  const Insets.symmetric({Length? vertical, Length? horizontal})
    : this.only(
        top: vertical,
        right: horizontal,
        bottom: vertical,
        left: horizontal,
      );
  static const Insets zero = Insets.all(Length.zero);

  Insets merge(Insets? other) {
    if (other == null) return this;
    final bool sides = other.left != null && other.right != null;
    return Insets.only(
      top: other.top ?? top,
      right: other.right ?? right,
      bottom: other.bottom ?? bottom,
      left: other.left ?? left,
      start: sides ? other.start : other.start ?? start,
      end: sides ? other.end : other.end ?? end,
    );
  }

  /// The same with [start] and [end] as the sides that they are in a text of
  /// that direction.
  Insets facing({required bool rightToLeft}) => start == null && end == null
      ? this
      : Insets.only(
          top: top,
          right: (rightToLeft ? start : end) ?? right,
          bottom: bottom,
          left: (rightToLeft ? end : start) ?? left,
        );

  @override
  bool operator ==(Object other) =>
      other is Insets &&
      top == other.top &&
      right == other.right &&
      bottom == other.bottom &&
      left == other.left &&
      start == other.start &&
      end == other.end;
  @override
  int get hashCode => Object.hash(top, right, bottom, left, start, end);
}

enum LineStyle { none, solid, dashed, dotted }

/// One side of a border, or an outline.
@immutable
class BoxLine {
  final double width;
  final Color color;
  final LineStyle style;
  const BoxLine(this.width, this.color, [this.style = LineStyle.solid]);
  static const BoxLine none = BoxLine(0, TextInk(), LineStyle.none);

  @override
  bool operator ==(Object other) =>
      other is BoxLine &&
      width == other.width &&
      color == other.color &&
      style == other.style;
  @override
  int get hashCode => Object.hash(width, color, style);
}

@immutable
class BoxLines {
  final BoxLine? top, right, bottom, left;
  const BoxLines.only({this.top, this.right, this.bottom, this.left});
  const BoxLines.all(BoxLine line)
    : this.only(top: line, right: line, bottom: line, left: line);
  static const BoxLines none = BoxLines.all(BoxLine.none);

  BoxLines merge(BoxLines? other) => other == null
      ? this
      : BoxLines.only(
          top: other.top ?? top,
          right: other.right ?? right,
          bottom: other.bottom ?? bottom,
          left: other.left ?? left,
        );

  @override
  bool operator ==(Object other) =>
      other is BoxLines &&
      top == other.top &&
      right == other.right &&
      bottom == other.bottom &&
      left == other.left;
  @override
  int get hashCode => Object.hash(top, right, bottom, left);
}

@immutable
class BoxCorners {
  final Length? topLeft, topRight, bottomRight, bottomLeft;
  const BoxCorners.only({
    this.topLeft,
    this.topRight,
    this.bottomRight,
    this.bottomLeft,
  });
  const BoxCorners.all(Length value)
    : this.only(
        topLeft: value,
        topRight: value,
        bottomRight: value,
        bottomLeft: value,
      );
  static const BoxCorners square = BoxCorners.all(Length.zero);

  /// An ellipse, or a circle when the box is a square.
  static const BoxCorners round = BoxCorners.all(Length.percent(50));

  BoxCorners merge(BoxCorners? other) => other == null
      ? this
      : BoxCorners.only(
          topLeft: other.topLeft ?? topLeft,
          topRight: other.topRight ?? topRight,
          bottomRight: other.bottomRight ?? bottomRight,
          bottomLeft: other.bottomLeft ?? bottomLeft,
        );

  @override
  bool operator ==(Object other) =>
      other is BoxCorners &&
      topLeft == other.topLeft &&
      topRight == other.topRight &&
      bottomRight == other.bottomRight &&
      bottomLeft == other.bottomLeft;
  @override
  int get hashCode => Object.hash(topLeft, topRight, bottomRight, bottomLeft);
}

@immutable
class Shade {
  final double x, y, blur, spread;
  final Color color;
  final bool inset;
  const Shade(
    this.color, {
    this.x = 0,
    this.y = 0,
    this.blur = 0,
    this.spread = 0,
    this.inset = false,
  });
  @override
  bool operator ==(Object other) =>
      other is Shade &&
      x == other.x &&
      y == other.y &&
      blur == other.blur &&
      spread == other.spread &&
      color == other.color &&
      inset == other.inset;
  @override
  int get hashCode => Object.hash(x, y, blur, spread, color, inset);
}

@immutable
class ColorStop {
  final Color color;
  final Length? at;
  const ColorStop(this.color, [this.at]);
  @override
  bool operator ==(Object other) =>
      other is ColorStop && color == other.color && at == other.at;
  @override
  int get hashCode => Object.hash(color, at);
}

/// How a picture or gradient is laid out behind a box.
@immutable
class FillPlace {
  /// Null leaves a side to the proportions of the picture.
  final Length? width, height;
  final FillFit fit;

  /// A percentage aligns that point of the picture with that point of the box.
  final Length x, y;
  final bool repeat;

  /// Stays with the window while the page scrolls.
  final bool pinned;
  const FillPlace({
    this.width,
    this.height,
    this.fit = FillFit.sized,
    this.x = Length.zero,
    this.y = Length.zero,
    this.repeat = true,
    this.pinned = false,
  });
  const FillPlace.contain()
    : this(
        fit: FillFit.contain,
        x: const Length.percent(50),
        y: const Length.percent(50),
        repeat: false,
      );
  const FillPlace.cover()
    : this(
        fit: FillFit.cover,
        x: const Length.percent(50),
        y: const Length.percent(50),
        repeat: false,
      );
  @override
  bool operator ==(Object other) =>
      other is FillPlace &&
      width == other.width &&
      height == other.height &&
      fit == other.fit &&
      x == other.x &&
      y == other.y &&
      repeat == other.repeat &&
      pinned == other.pinned;
  @override
  int get hashCode => Object.hash(width, height, fit, x, y, repeat, pinned);
}

enum FillFit { sized, contain, cover }

/// A picture painted over the color of a box, or used as its mask.
@immutable
sealed class BoxFill {
  final FillPlace place;
  const BoxFill(this.place);
}

final class LinearFill extends BoxFill {
  /// Clockwise from upwards, so 90 runs to the right and 180 down.
  final double degrees;
  final List<ColorStop> stops;
  const LinearFill(
    this.degrees,
    this.stops, {
    FillPlace place = const FillPlace(),
  }) : super(place);
  @override
  bool operator ==(Object other) =>
      other is LinearFill &&
      degrees == other.degrees &&
      place == other.place &&
      sameItems(stops, other.stops);
  @override
  int get hashCode => Object.hash(degrees, place, Object.hashAll(stops));
}

/// Runs outwards from a point of the box.
final class RadialFill extends BoxFill {
  final bool circle;
  final List<ColorStop> stops;

  /// The center. A percentage refers to the size of the box.
  final Length x, y;

  /// How far the last stop is from the center. Without them it lies on the
  /// farthest corner.
  final Length? width, height;
  const RadialFill(
    this.stops, {
    this.circle = true,
    this.x = const Length.percent(50),
    this.y = const Length.percent(50),
    this.width,
    this.height,
    FillPlace place = const FillPlace(),
  }) : assert((width == null) == (height == null)),
       super(place);
  @override
  bool operator ==(Object other) =>
      other is RadialFill &&
      circle == other.circle &&
      x == other.x &&
      y == other.y &&
      width == other.width &&
      height == other.height &&
      place == other.place &&
      sameItems(stops, other.stops);
  @override
  int get hashCode =>
      Object.hash(circle, x, y, width, height, place, Object.hashAll(stops));
}

final class PictureFill extends BoxFill {
  final String source;

  /// Takes the place of [source] on a page whose `StyledPage.dark` is set.
  final String? dark;
  const PictureFill(
    this.source, {
    this.dark,
    FillPlace place = const FillPlace(),
  }) : super(place);
  @override
  bool operator ==(Object other) =>
      other is PictureFill &&
      source == other.source &&
      dark == other.dark &&
      place == other.place;
  @override
  int get hashCode => Object.hash(source, dark, place);
}

/// A line drawing, like a [StyledDrawing] behind the content of a box.
final class DrawingFill extends BoxFill {
  /// The outlines in the notation of an SVG path.
  final List<String> paths;

  /// The side of the square that [paths] are drawn in.
  final double grid;
  final double stroke;
  final Color color;
  const DrawingFill(
    this.paths, {
    this.grid = 24,
    this.stroke = 2,
    this.color = const Color(0xff000000),
    FillPlace place = const FillPlace.contain(),
  }) : super(place);
  @override
  bool operator ==(Object other) =>
      other is DrawingFill &&
      sameItems(paths, other.paths) &&
      grid == other.grid &&
      stroke == other.stroke &&
      color == other.color &&
      place == other.place;
  @override
  int get hashCode =>
      Object.hash(Object.hashAll(paths), grid, stroke, color, place);
}

@immutable
class BoxFilter {
  final double blur, brightness, contrast, grayscale, saturation;
  const BoxFilter({
    this.blur = 0,
    this.brightness = 1,
    this.contrast = 1,
    this.grayscale = 0,
    this.saturation = 1,
  });
  static const BoxFilter none = BoxFilter();
  @override
  bool operator ==(Object other) =>
      other is BoxFilter &&
      blur == other.blur &&
      brightness == other.brightness &&
      contrast == other.contrast &&
      grayscale == other.grayscale &&
      saturation == other.saturation;
  @override
  int get hashCode =>
      Object.hash(blur, brightness, contrast, grayscale, saturation);
}

/// How the colors of a box mix with what lies behind it.
enum BoxBlend {
  normal('normal'),

  /// Leaves white out, such as the paper around a drawing.
  multiply('multiply'),

  /// Leaves black out.
  screen('screen'),
  overlay('overlay'),
  darken('darken'),
  lighten('lighten'),
  difference('difference');

  final String css;
  const BoxBlend(this.css);
}

/// The part of a box that shows. The rest is out of sight and out of reach of
/// the pointer, and keeps its place.
@immutable
sealed class BoxClip {
  const BoxClip();

  /// A rectangle, this far inside the sides of the box. A side without a value
  /// stays whole. A shape has no start and no end, only a left and a right side.
  const factory BoxClip.inset(Insets sides) = InsetClip;

  /// The shape between these points of the box.
  const factory BoxClip.polygon(List<Shift> points) = PolygonClip;

  /// Shows a box again that an earlier style has cut.
  static const BoxClip none = NoClip();
}

final class NoClip extends BoxClip {
  const NoClip();
}

final class InsetClip extends BoxClip {
  final Insets sides;
  const InsetClip(this.sides);

  /// [sides] with a length for each of the four.
  Insets get edges {
    if (sides.start != null || sides.end != null) {
      throw ArgumentError(
        'A clip has a left and a right side, no start or end',
      );
    }
    return Insets.zero.merge(sides);
  }

  @override
  bool operator ==(Object other) => other is InsetClip && sides == other.sides;
  @override
  int get hashCode => sides.hashCode;
}

final class PolygonClip extends BoxClip {
  /// From the upper left corner. A percentage refers to the size of the box.
  final List<Shift> points;
  const PolygonClip(this.points);
  @override
  bool operator ==(Object other) =>
      other is PolygonClip && sameItems(points, other.points);
  @override
  int get hashCode => Object.hashAll(points);
}

@immutable
sealed class BoxTransform {
  const BoxTransform();
}

/// Moves the box. A percentage refers to its own size.
final class Shift extends BoxTransform {
  final Length x, y;
  const Shift({this.x = Length.zero, this.y = Length.zero});
  @override
  bool operator ==(Object other) =>
      other is Shift && x == other.x && y == other.y;
  @override
  int get hashCode => Object.hash(x, y);
}

/// Turns the box clockwise.
final class Turn extends BoxTransform {
  final double degrees;
  const Turn(this.degrees);
  @override
  bool operator ==(Object other) => other is Turn && degrees == other.degrees;
  @override
  int get hashCode => degrees.hashCode;
}

final class Zoom extends BoxTransform {
  final double x, y;
  const Zoom(double factor) : x = factor, y = factor;
  const Zoom.axes(this.x, this.y);
  @override
  bool operator ==(Object other) =>
      other is Zoom && x == other.x && y == other.y;
  @override
  int get hashCode => Object.hash(x, y);
}

/// The two handles of the curve that a change follows over time.
@immutable
class BoxCurve {
  final double x1, y1, x2, y2;
  const BoxCurve(this.x1, this.y1, this.x2, this.y2);
  static const BoxCurve linear = BoxCurve(0, 0, 1, 1);
  static const BoxCurve ease = BoxCurve(.25, .1, .25, 1);
  static const BoxCurve easeIn = BoxCurve(.42, 0, 1, 1);
  static const BoxCurve easeOut = BoxCurve(0, 0, .58, 1);
  static const BoxCurve easeInOut = BoxCurve(.42, 0, .58, 1);
  String get css => this == linear
      ? 'linear'
      : 'cubic-bezier(${_number(x1)}, ${_number(y1)}, ${_number(x2)}, ${_number(y2)})';
  @override
  bool operator ==(Object other) =>
      other is BoxCurve &&
      x1 == other.x1 &&
      y1 == other.y1 &&
      x2 == other.x2 &&
      y2 == other.y2;
  @override
  int get hashCode => Object.hash(x1, y1, x2, y2);
}

/// What a transition follows.
enum BoxChange {
  all('all'),
  color('color'),
  background('background-color'),
  border('border-color'),
  shadow('box-shadow'),
  transform('transform'),
  shift('translate'),
  opacity('opacity'),
  visibility('visibility'),
  filter('filter'),
  backdrop('backdrop-filter'),
  width('width'),
  height('height'),
  top('top'),
  right('right'),
  bottom('bottom'),
  left('left'),
  clip('clip-path'),
  decoration('text-decoration-color'),
  decorationWidth('text-decoration-thickness'),
  outline('outline-color');

  final String css;
  const BoxChange(this.css);
}

@immutable
class BoxTransition {
  final List<BoxChange> of;
  final Duration duration, delay;
  final BoxCurve curve;
  const BoxTransition(
    this.of, {
    required this.duration,
    this.curve = BoxCurve.ease,
    this.delay = Duration.zero,
  });
  @override
  bool operator ==(Object other) =>
      other is BoxTransition &&
      sameItems(of, other.of) &&
      duration == other.duration &&
      delay == other.delay &&
      curve == other.curve;
  @override
  int get hashCode => Object.hash(Object.hashAll(of), duration, delay, curve);
}

/// How far the ground of a box reaches.
enum BoxReach {
  /// Below the border as well, as it does by itself.
  border('border-box'),
  padding('padding-box'),
  content('content-box');

  final String css;
  const BoxReach(this.css);
}

/// Lets the lower end of a box that scrolls run out softly for as long as more
/// lies below it.
@immutable
class ScrollFade {
  /// How many pixels it takes.
  final double length;

  /// How much of the way down it stays whole, from 0 up to less than 1. From
  /// there it goes away, until nothing of it is left at the end.
  final double until;
  const ScrollFade(this.length, {this.until = .85})
    : assert(length >= 0, 'A fade has a length of 0 pixels or more.'),
      assert(until >= 0 && until < 1, 'A fade ends on its way down.');

  /// Stops a fade that an earlier style has set.
  static const ScrollFade none = ScrollFade(0);
  @override
  bool operator ==(Object other) =>
      other is ScrollFade && length == other.length && until == other.until;
  @override
  int get hashCode => Object.hash(length, until);
}

/// How a box with the tag `details` opens and closes its content.
@immutable
class BoxFold {
  final Duration duration;
  final BoxCurve curve;
  const BoxFold(this.duration, {this.curve = BoxCurve.ease});

  /// Shows and hides the content at once.
  static const BoxFold none = BoxFold(Duration.zero);
  @override
  bool operator ==(Object other) =>
      other is BoxFold && duration == other.duration && curve == other.curve;
  @override
  int get hashCode => Object.hash(duration, curve);
}

@immutable
sealed class Track {
  const Track();

  /// A share of the free space, never narrower than [min].
  const factory Track.share(double share, {Length min}) = ShareTrack;
  const factory Track.sized(Length size) = SizedTrack;
  const factory Track.between(Length min, Length max) = BetweenTrack;

  /// As many equal columns as fit, each at least [min] wide. A row with fewer
  /// boxes stretches them, or [keepsEmpty] leaves the rest of it free.
  const factory Track.fitting(Length min, {bool keepsEmpty}) = FittingTrack;
  static const Track auto = SizedTrack(Length.auto);

  /// Equal shares, such as three cards in a row.
  static const List<Track> one = [ShareTrack(1)];
  static const List<Track> two = [ShareTrack(1), ShareTrack(1)];
  static const List<Track> three = [
    ShareTrack(1),
    ShareTrack(1),
    ShareTrack(1),
  ];
  static const List<Track> four = [
    ShareTrack(1),
    ShareTrack(1),
    ShareTrack(1),
    ShareTrack(1),
  ];

  String get css;
}

final class ShareTrack extends Track {
  final double share;
  final Length min;
  const ShareTrack(this.share, {this.min = Length.zero});
  @override
  String get css => min == Length.auto
      ? '${_number(share)}fr'
      : 'minmax(${min.css}, ${_number(share)}fr)';
  @override
  bool operator ==(Object other) =>
      other is ShareTrack && share == other.share && min == other.min;
  @override
  int get hashCode => Object.hash(share, min);
}

final class SizedTrack extends Track {
  final Length size;
  const SizedTrack(this.size);
  @override
  String get css => size.css;
  @override
  bool operator ==(Object other) => other is SizedTrack && size == other.size;
  @override
  int get hashCode => size.hashCode;
}

final class BetweenTrack extends Track {
  final Length min, max;
  const BetweenTrack(this.min, this.max);
  @override
  String get css => 'minmax(${min.css}, ${max.css})';
  @override
  bool operator ==(Object other) =>
      other is BetweenTrack && min == other.min && max == other.max;
  @override
  int get hashCode => Object.hash(min, max);
}

final class FittingTrack extends Track {
  final Length min;
  final bool keepsEmpty;
  const FittingTrack(this.min, {this.keepsEmpty = false});
  @override
  String get css =>
      'repeat(${keepsEmpty ? 'auto-fill' : 'auto-fit'}, minmax(${min.css}, 1fr))';
  @override
  bool operator ==(Object other) =>
      other is FittingTrack &&
      min == other.min &&
      keepsEmpty == other.keepsEmpty;
  @override
  int get hashCode => Object.hash(min, keepsEmpty);
}

/// The cells that a box takes in one direction of a grid. Lines count from 1,
/// and negative ones from the end.
@immutable
class GridSpan {
  final int? line, end;
  final int cells;
  const GridSpan(this.cells) : line = null, end = null;
  const GridSpan.at(int this.line, [this.cells = 1]) : end = null;
  const GridSpan.lines(int this.line, int this.end) : cells = 1;
  static const GridSpan full = GridSpan.lines(1, -1);
  static const GridSpan auto = GridSpan(1);
  String get css => switch ((line, end)) {
    (null, _) => cells == 1 ? 'auto' : 'span $cells',
    (final int line, final int end) => '$line / $end',
    (final int line, null) => cells == 1 ? '$line' : '$line / span $cells',
  };
  @override
  bool operator ==(Object other) =>
      other is GridSpan &&
      line == other.line &&
      end == other.end &&
      cells == other.cells;
  @override
  int get hashCode => Object.hash(line, end, cells);
}

/// The mark in front of a list item.
enum BoxMarker { none, disc, circle, square, number }
