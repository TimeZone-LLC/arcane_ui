import 'package:arcane_ui/arcane_ui.dart';

/// The panel that replaces a plain frame, or null in the other families.
ComicDecoration? comicPanel(ArcaneTheme theme, {int? fill}) {
  final ComicPrint? print = ComicPrint.of(theme);
  return print == null ? null : ComicDecoration.panel(print, fill: fill);
}

/// The outline of a box on the NeuComic page.
enum ComicEdge {
  /// Paper without a line of its own.
  none,

  /// A ruled panel. Its lines swell and thin out along each side.
  panel,

  /// A control, inked heavier on the right and below.
  control,

  /// The cut edge of a paper stamp.
  stamp,

  /// A burst that fills the box.
  burst,

  /// A speech balloon. No two of its corners are the same.
  balloon,

  /// The tail below a [balloon]. It covers the line between its feet.
  tail,
}

/// Dots printed over the fill of a box.
enum ComicDots {
  none,

  /// Even rows, the tone of a meter.
  even,

  /// Rows that grow towards the lower edge, the tone of a chosen item.
  rising,
}

/// A box drawn with the inks of [ComicPrint]. The border keeps the layout
/// width of the line, and the hosts draw its real shape.
class ComicDecoration extends BoxDecoration {
  final ComicEdge edge;
  final ComicDots dots;

  /// Color of the [dots].
  final int dot;

  /// Degrees by which the box and its content lean around the left edge.
  final double turn;

  ComicDecoration({
    required int fill,
    required int line,
    double weight = 2,
    this.edge = ComicEdge.control,
    this.dots = ComicDots.none,
    this.dot = 0,
    this.turn = 0,
    super.borderRadius,
  }) : super(
         color: Color(fill),
         border: Border(
           color: Color(line),
           width: edge == ComicEdge.none ? 0 : weight,
         ),
       );

  /// A panel of the page, such as a card or a list.
  ComicDecoration.panel(ComicPrint print, {int? fill, double weight = 3})
    : this(
        fill: fill ?? print.palette.card,
        line: print.line,
        weight: weight,
        edge: ComicEdge.panel,
      );

  /// A narration box behind a short heading.
  ComicDecoration.caption(
    ComicPrint print, {
    double weight = 2,
    double turn = 0,
  }) : this(fill: print.caption, line: print.line, weight: weight, turn: turn);

  /// The chosen item of a set.
  ComicDecoration.chosen(ComicPrint print, {double weight = 2})
    : this(
        fill: print.tone,
        line: print.line,
        weight: weight,
        dots: ComicDots.rising,
        dot: print.dot,
      );
}

/// The heading of a group in a narration box.
Widget comicCaption(ArcaneTheme theme, String text) {
  final ComicPrint print = ComicPrint.of(theme)!;
  return Align(
    alignment: Alignment.centerLeft,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 2),
      decoration: ComicDecoration.caption(print, weight: 1.5, turn: -1),
      child: Text(
        text,
        heading: true,
        size: FontSize.sm,
        style: TextStyle(color: Color(print.captionInk)),
      ),
    ),
  );
}

/// Words in a speech balloon. The tail points at the speaker below.
class ComicBalloon extends StatelessWidget {
  final ComicPrint print;
  final int? line;
  final Widget child;
  const ComicBalloon({
    required this.print,
    required this.child,
    this.line,
    super.key,
  });

  static const double _weight = 3;
  static const double _drop = ComicPrint.tailHeight * ComicPrint.quoteTail;

  ComicDecoration _box(ComicEdge edge) => ComicDecoration(
    fill: print.palette.card,
    line: line ?? print.line,
    weight: _weight,
    edge: edge,
  );

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Padding(
        padding: const EdgeInsets.only(bottom: _drop),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          decoration: _box(ComicEdge.balloon),
          child: child,
        ),
      ),
      Positioned(
        left: 28,
        bottom: 0,
        child: Container(
          width: ComicPrint.tailWidth * ComicPrint.quoteTail,
          height: _drop + _weight,
          decoration: _box(ComicEdge.tail),
        ),
      ),
    ],
  );
}

/// The symbol of a card, printed in red or shouted from a burst.
Widget comicSymbol(ComicPrint print, ArcaneGlyph icon, {bool burst = false}) {
  final Widget symbol = Icon.catalogue(
    ({IconSize size = IconSize.md}) => icon.sized(size),
    size: burst ? IconSize.xl : icon.size,
    tint: Color(burst ? print.captionInk : print.palette.primary),
  );
  if (!burst) return symbol;
  return Container(
    width: 76,
    height: 76,
    alignment: Alignment.center,
    decoration: ComicDecoration(
      fill: print.caption,
      line: print.line,
      edge: ComicEdge.burst,
    ),
    child: symbol,
  );
}

/// A row of drawn stars. The first [filled] are inked in yellow.
class InkStars extends Icon {
  final int filled, count;
  const InkStars({
    required this.filled,
    required this.count,
    required super.label,
    required double super.size,
  }) : super('');

  /// Width and height of one star.
  double get cell => size! * 1.3;

  /// Outline of one star around the origin.
  static List<(double, double)> get outline =>
      ComicPrint.burst(points: 5, inner: .5);
}
