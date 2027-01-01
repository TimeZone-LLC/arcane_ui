import 'package:arcane_ui/src/box_style.dart';
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/typography.dart';

/// A color with a second value for a page whose `StyledPage.dark` is set. A
/// style that holds one stays constant and follows the page.
final class DuoColor extends Color {
  final int dark;
  const DuoColor(super.light, this.dark);
  @override
  Color withAlpha(int a) =>
      DuoColor(super.withAlpha(a).value, Color(dark).withAlpha(a).value);
  @override
  bool operator ==(Object other) =>
      other is DuoColor && value == other.value && dark == other.dark;
  @override
  int get hashCode => Object.hash(value, dark);
}

/// The plain color of a [DuoColor] on such a page.
extension LitColor on Color {
  Color lit({required bool dark}) => switch (this) {
    final DuoColor duo => Color(dark ? duo.dark : duo.value),
    _ => this,
  };
}

/// A style with the plain colors of its page, for a platform without variables.
extension LitStyle on BoxStyle {
  /// The changes in [on] stay out.
  BoxStyle lit({required bool dark}) {
    Color? ink(Color? color) => color?.lit(dark: dark);
    BoxLine? line(BoxLine? of) =>
        of == null ? null : BoxLine(of.width, ink(of.color)!, of.style);
    List<Shade>? shades(List<Shade>? of) => of == null
        ? null
        : [
            for (final Shade shade in of)
              Shade(
                ink(shade.color)!,
                x: shade.x,
                y: shade.y,
                blur: shade.blur,
                spread: shade.spread,
                inset: shade.inset,
              ),
          ];
    final BoxLines? border = this.border;
    return under(
      BoxStyle(
        background: ink(background),
        color: ink(color),
        decorationColor: ink(decorationColor),
        markerColor: ink(markerColor),
        outline: line(outline),
        border: border == null
            ? null
            : BoxLines.only(
                top: line(border.top),
                right: line(border.right),
                bottom: line(border.bottom),
                left: line(border.left),
              ),
        shadows: shades(shadows),
        textShadows: shades(textShadows),
        fills: fills?.map((BoxFill fill) => _fill(fill, dark: dark)).toList(),
      ),
    );
  }

  static BoxFill _fill(BoxFill fill, {required bool dark}) {
    List<ColorStop> stops(List<ColorStop> of) => [
      for (final ColorStop stop in of)
        ColorStop(stop.color.lit(dark: dark), stop.at),
    ];
    return switch (fill) {
      LinearFill() => LinearFill(
        fill.degrees,
        stops(fill.stops),
        place: fill.place,
      ),
      RadialFill() => RadialFill(
        stops(fill.stops),
        circle: fill.circle,
        x: fill.x,
        y: fill.y,
        width: fill.width,
        height: fill.height,
        place: fill.place,
      ),
      DrawingFill() => DrawingFill(
        fill.paths,
        grid: fill.grid,
        stroke: fill.stroke,
        color: fill.color.lit(dark: dark),
        place: fill.place,
      ),
      PictureFill(dark: final String other) when dark => PictureFill(
        other,
        place: fill.place,
      ),
      PictureFill() => PictureFill(fill.source, place: fill.place),
    };
  }
}
