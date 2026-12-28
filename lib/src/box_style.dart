import 'package:arcane_ui/src/cards.dart' show BoxFit;
import 'package:arcane_ui/src/style_values.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:meta/meta.dart';

part 'box_when.dart';

enum BoxDisplay {
  block('block'),
  inline('inline'),
  inlineBlock('inline-block'),
  flex('flex'),
  inlineFlex('inline-flex'),
  grid('grid'),

  /// Only its children take part in the layout, in the box around it.
  contents('contents'),
  none('none');

  final String css;
  const BoxDisplay(this.css);
}

enum BoxAlign {
  start('flex-start'),
  end('flex-end'),
  center('center'),
  stretch('stretch'),
  baseline('baseline'),
  spaceBetween('space-between'),
  spaceAround('space-around'),
  spaceEvenly('space-evenly');

  final String css;
  const BoxAlign(this.css);
}

enum BoxPosition { flow, relative, absolute, fixed, sticky }

enum BoxOverflow { visible, hidden, clip, auto, scroll }

/// How the words of a paragraph are spread over its lines.
enum LineFilling { greedy, balance, pretty }

/// Whether a word that is wider than its line may break.
enum WordBreaking { normal, breakWord, anywhere }

/// Where an inline box sits in its line, or the content of a cell in its row.
enum LineSeat {
  baseline('baseline'),
  top('top'),
  middle('middle'),
  bottom('bottom'),

  /// Above the baseline, as the 2 in a square metre. In a cell this and
  /// [lowered] are the [baseline].
  raised('super'),

  /// Below the baseline, as the 2 in the formula of water.
  lowered('sub');

  final String css;
  const LineSeat(this.css);
}

enum BoxCursor {
  normal,
  pointer,
  text,
  grab,
  grabbing,
  notAllowed,
  zoomIn,
  zoomOut,

  /// Over something that can go anywhere on its ground.
  move,

  /// Over a ground where a press sets a point.
  crosshair,

  /// Over the edge between two columns, or between two rows.
  resizeColumn,
  resizeRow,

  /// Over a corner: the top left and the bottom right one, or the other two.
  resizeFalling,
  resizeRising,
}

enum TextPicking { auto, none, all }

/// The drags that the page keeps for itself on a touch screen.
enum TouchPanning { auto, vertical, horizontal, none }

enum TableLines { separate, collapse }

/// A sign or a line that belongs to the look of a box and not to what it says.
/// Nobody can select or copy it.
@immutable
class BoxPiece {
  /// Null keeps the text of an earlier style. Without any the piece is empty.
  final String? text;

  /// The changes in [BoxStyle.on] follow the box that the piece belongs to.
  final BoxStyle style;
  const BoxPiece(this.style, {this.text});

  /// This piece with [other] over it.
  BoxPiece under(BoxPiece? other) => other == null
      ? this
      : BoxPiece(style.under(other.style), text: other.text ?? text);

  @override
  bool operator ==(Object other) =>
      other is BoxPiece && text == other.text && style == other.style;
  @override
  int get hashCode => Object.hash(text, style);
}

/// The look of a [StyledBox]. A null field leaves the value to an earlier
/// style, to the text around the box, or to the plain box itself.
///
/// The changes in [on] apply after the fields of the style, in their order.
/// A style that comes later in [StyledBox.styles] wins over both.
@immutable
class BoxStyle {
  static const String controlFont = 'control';

  final BoxDisplay? display;
  final FlexDirection? direction;

  /// Lets a flex row continue on the next line.
  final bool? wrap;

  /// Placement of the children across the main direction, or in the rows of a
  /// grid.
  final BoxAlign? align;

  /// Placement along the main direction, or of the columns of a grid.
  final BoxAlign? justify;
  final BoxAlign? alignContent;
  final BoxAlign? justifyItems;
  final BoxAlign? alignSelf;
  final BoxAlign? justifySelf;
  final Length? rowGap;
  final Length? columnGap;
  final double? grow;
  final double? shrink;
  final Length? basis;
  final int? order;
  final List<Track>? columns;
  final List<Track>? rows;

  /// Names the cells of each row, such as `['name name', 'state uptime']`.
  final List<String>? areas;
  final String? area;
  final GridSpan? column;
  final GridSpan? row;

  /// Fills a grid column by column.
  final bool? fillByColumn;
  final Track? autoColumns;
  final Track? autoRows;

  /// Flows the children down one column and on to the next.
  final int? newspaperColumns;

  /// Never splits the box between two newspaper columns.
  final bool? keepWhole;
  final BoxPosition? position;
  final Length? top;
  final Length? right;
  final Length? bottom;
  final Length? left;

  /// The sides where a line of text begins and ends, which change places on a
  /// page that reads from right to left. They win over [left] and [right]
  /// unless a later style sets both of those.
  final Length? start, end;

  /// Boxes with a higher layer cover the others.
  final int? layer;
  final Length? width;
  final Length? height;
  final Length? minWidth;
  final Length? minHeight;
  final Length? maxWidth;
  final Length? maxHeight;
  final double? aspectRatio;
  final Insets? margin;
  final Insets? padding;
  final BoxOverflow? overflowX;
  final BoxOverflow? overflowY;

  /// False hides the bars of a box that scrolls.
  final bool? scrollbars;

  /// Keeps the page still when a scroll in this direction reaches the end of
  /// the box, or when the box has nothing to scroll.
  final bool? holdsScrollX, holdsScrollY;

  /// False leaves the scroll of the box as it is while something above the part
  /// in sight changes. A browser otherwise moves it along with what shows.
  final bool? anchorsScroll;
  final Insets? scrollMargin;
  final Insets? scrollPadding;

  /// Takes the place of an [animation] and a [mask], until a later style sets
  /// one of them. A renderer that cannot follow the scroll position leaves it
  /// out.
  final ScrollFade? scrollFade;
  final Color? background;

  /// Pictures and gradients over [background]. The first one is on top.
  final List<BoxFill>? fills;

  /// How far [background] and [fills] go below the border and the padding.
  final BoxReach? groundReach;
  final BoxLines? border;
  final BoxCorners? corners;
  final List<Shade>? shadows;
  final BoxLine? outline;

  /// Pixels between the box and its outline.
  final double? outlineGap;
  final double? opacity;

  /// False hides the box and keeps its place.
  final bool? visible;
  final BoxFilter? filter;
  final BoxFilter? backdrop;
  final BoxBlend? blend;

  /// Shows the box only where every picture is opaque.
  final List<BoxFill>? mask;
  final List<BoxTransform>? transform;

  /// Moves the box apart from [transform], which can then change on its own.
  final Shift? shift;

  /// The point that a turn or zoom leaves in place.
  final Alignment? pivot;

  /// Hides the box from sight and keeps it for screen readers.
  final bool? clipped;

  /// Cuts the box to a shape. The later one of it and [clipped] counts, and in
  /// one style this one.
  final BoxClip? clip;

  /// How a picture fills its box.
  final BoxFit? fit;

  /// The point of the picture that stays in sight when [fit] cuts it.
  final Shift? fitPoint;
  final Color? color;

  /// The first one that is there wins. [controlFont] alone gives a field the
  /// font of the platform's own controls.
  final List<String>? fonts;
  final Length? fontSize;

  /// From 100 to 900.
  final int? weight;
  final FontStyle? slant;

  /// Line height as a multiple of the font size.
  final double? leading;

  /// Line height that the boxes inside keep with letters of another size. The
  /// later one of it and [leading] counts.
  final Length? lineHeight;
  final Length? tracking;
  final bool? tabularFigures;

  /// Behind the letters, the first one on top. [Shade.spread] and
  /// [Shade.inset] have no effect there.
  final List<Shade>? textShadows;
  final TextAlign? textAlign;
  final TextTransform? textTransform;
  final WhiteSpace? whiteSpace;
  final LineFilling? lineFilling;
  final WordBreaking? wordBreaking;
  final bool? ellipsis;
  final int? maxLines;
  final TextDecoration? decoration;
  final Color? decorationColor;

  /// The distance between the text and its underline.
  final Length? decorationGap;
  final double? decorationWidth;
  final LineSeat? lineSeat;
  final BoxCursor? cursor;
  final TextPicking? textPicking;
  final bool? catchesPointer;

  /// Keeps the colors and fills of the box and of what is in it when the reader
  /// has the platform show other ones. This is for a color that is itself the
  /// content, such as one to choose.
  final bool? keepsColors;
  final TouchPanning? touchPanning;
  final List<BoxTransition>? transitions;
  final BoxAnimation? animation;
  final BoxFold? fold;

  /// Names the box for [BoxWhen.boxAtLeast] and [BoxWhen.boxAtMost]. An empty
  /// name serves any query that gives none.
  final String? container;

  /// Lets the box measure its height as well, for [Length.cqh]. It then takes
  /// none from what is in it.
  final bool? containsHeight;

  /// The mark of a box with the tag [BoxTag.li], in the margin on its left.
  /// The boxes inside inherit it.
  final BoxMarker? marker;
  final Color? markerColor;
  final TableLines? tableLines;
  final bool? fixedColumns;

  /// Drawn at the start and at the end of the box, before and behind its
  /// children.
  final BoxPiece? before, after;

  final List<BoxOn> on;

  const BoxStyle({
    this.display,
    this.direction,
    this.wrap,
    this.align,
    this.justify,
    this.alignContent,
    this.justifyItems,
    this.alignSelf,
    this.justifySelf,
    this.rowGap,
    this.columnGap,
    this.grow,
    this.shrink,
    this.basis,
    this.order,
    this.columns,
    this.rows,
    this.areas,
    this.area,
    this.column,
    this.row,
    this.fillByColumn,
    this.autoColumns,
    this.autoRows,
    this.newspaperColumns,
    this.keepWhole,
    this.position,
    this.top,
    this.right,
    this.bottom,
    this.left,
    this.start,
    this.end,
    this.layer,
    this.width,
    this.height,
    this.minWidth,
    this.minHeight,
    this.maxWidth,
    this.maxHeight,
    this.aspectRatio,
    this.margin,
    this.padding,
    this.overflowX,
    this.overflowY,
    this.scrollbars,
    this.holdsScrollX,
    this.holdsScrollY,
    this.anchorsScroll,
    this.scrollMargin,
    this.scrollPadding,
    this.scrollFade,
    this.background,
    this.fills,
    this.groundReach,
    this.border,
    this.corners,
    this.shadows,
    this.outline,
    this.outlineGap,
    this.opacity,
    this.visible,
    this.filter,
    this.backdrop,
    this.blend,
    this.mask,
    this.transform,
    this.shift,
    this.pivot,
    this.clipped,
    this.clip,
    this.fit,
    this.fitPoint,
    this.color,
    this.fonts,
    this.fontSize,
    this.weight,
    this.slant,
    this.leading,
    this.lineHeight,
    this.tracking,
    this.tabularFigures,
    this.textShadows,
    this.textAlign,
    this.textTransform,
    this.whiteSpace,
    this.lineFilling,
    this.wordBreaking,
    this.ellipsis,
    this.maxLines,
    this.decoration,
    this.decorationColor,
    this.decorationGap,
    this.decorationWidth,
    this.lineSeat,
    this.cursor,
    this.textPicking,
    this.catchesPointer,
    this.keepsColors,
    this.touchPanning,
    this.transitions,
    this.animation,
    this.fold,
    this.container,
    this.containsHeight,
    this.marker,
    this.markerColor,
    this.tableLines,
    this.fixedColumns,
    this.before,
    this.after,
    this.on = const [],
  });

  /// Hidden from sight and still read aloud.
  static const BoxStyle spokenOnly = BoxStyle(
    position: BoxPosition.absolute,
    width: Length.px(1),
    height: Length.px(1),
    overflowX: BoxOverflow.hidden,
    overflowY: BoxOverflow.hidden,
    clipped: true,
    whiteSpace: WhiteSpace.nowrap,
  );

  /// This style with [other] over it, as if one came after the other in
  /// [StyledBox.styles].
  BoxStyle under(BoxStyle other) => _under(
    other,
    on: [
      for (final BoxOn change in on)
        BoxOn(change.when, change.style.under(const BoxStyle()._under(other))),
      ...other.on,
    ],
  );

  /// The fields of [other] over those of this style.
  BoxStyle _under(BoxStyle other, {List<BoxOn> on = const []}) => BoxStyle(
    display: other.display ?? display,
    direction: other.direction ?? direction,
    wrap: other.wrap ?? wrap,
    align: other.align ?? align,
    justify: other.justify ?? justify,
    alignContent: other.alignContent ?? alignContent,
    justifyItems: other.justifyItems ?? justifyItems,
    alignSelf: other.alignSelf ?? alignSelf,
    justifySelf: other.justifySelf ?? justifySelf,
    rowGap: other.rowGap ?? rowGap,
    columnGap: other.columnGap ?? columnGap,
    grow: other.grow ?? grow,
    shrink: other.shrink ?? shrink,
    basis: other.basis ?? basis,
    order: other.order ?? order,
    columns: other.columns ?? columns,
    rows: other.rows ?? rows,
    areas: other.areas ?? areas,
    area: other.area ?? area,
    column: other.column ?? column,
    row: other.row ?? row,
    fillByColumn: other.fillByColumn ?? fillByColumn,
    autoColumns: other.autoColumns ?? autoColumns,
    autoRows: other.autoRows ?? autoRows,
    newspaperColumns: other.newspaperColumns ?? newspaperColumns,
    keepWhole: other.keepWhole ?? keepWhole,
    position: other.position ?? position,
    top: other.top ?? top,
    right: other.right ?? right,
    bottom: other.bottom ?? bottom,
    left: other.left ?? left,
    start: other._setsSides ? other.start : other.start ?? start,
    end: other._setsSides ? other.end : other.end ?? end,
    layer: other.layer ?? layer,
    width: other.width ?? width,
    height: other.height ?? height,
    minWidth: other.minWidth ?? minWidth,
    minHeight: other.minHeight ?? minHeight,
    maxWidth: other.maxWidth ?? maxWidth,
    maxHeight: other.maxHeight ?? maxHeight,
    aspectRatio: other.aspectRatio ?? aspectRatio,
    margin: margin?.merge(other.margin) ?? other.margin,
    padding: padding?.merge(other.padding) ?? other.padding,
    overflowX: other.overflowX ?? overflowX,
    overflowY: other.overflowY ?? overflowY,
    scrollbars: other.scrollbars ?? scrollbars,
    holdsScrollX: other.holdsScrollX ?? holdsScrollX,
    holdsScrollY: other.holdsScrollY ?? holdsScrollY,
    anchorsScroll: other.anchorsScroll ?? anchorsScroll,
    scrollMargin: scrollMargin?.merge(other.scrollMargin) ?? other.scrollMargin,
    scrollPadding:
        scrollPadding?.merge(other.scrollPadding) ?? other.scrollPadding,
    scrollFade:
        other.scrollFade ??
        (other.mask == null && other.animation == null ? scrollFade : null),
    background: other.background ?? background,
    fills: other.fills ?? fills,
    groundReach: other.groundReach ?? groundReach,
    border: border?.merge(other.border) ?? other.border,
    corners: corners?.merge(other.corners) ?? other.corners,
    shadows: other.shadows ?? shadows,
    outline: other.outline ?? outline,
    outlineGap: other.outlineGap ?? outlineGap,
    opacity: other.opacity ?? opacity,
    visible: other.visible ?? visible,
    filter: other.filter ?? filter,
    backdrop: other.backdrop ?? backdrop,
    blend: other.blend ?? blend,
    mask: other.mask ?? (_fadesUnder(other) ? null : mask),
    transform: other.transform ?? transform,
    shift: other.shift ?? shift,
    pivot: other.pivot ?? pivot,
    clipped: other.clipped ?? (other.clip == null ? clipped : null),
    clip: other.clip ?? (other.clipped == null ? clip : null),
    fit: other.fit ?? fit,
    fitPoint: other.fitPoint ?? fitPoint,
    color: other.color ?? color,
    fonts: other.fonts ?? fonts,
    fontSize: other.fontSize ?? fontSize,
    weight: other.weight ?? weight,
    slant: other.slant ?? slant,
    leading: other.leading ?? (other.lineHeight == null ? leading : null),
    lineHeight: other.lineHeight ?? (other.leading == null ? lineHeight : null),
    tracking: other.tracking ?? tracking,
    tabularFigures: other.tabularFigures ?? tabularFigures,
    textShadows: other.textShadows ?? textShadows,
    textAlign: other.textAlign ?? textAlign,
    textTransform: other.textTransform ?? textTransform,
    whiteSpace: other.whiteSpace ?? whiteSpace,
    lineFilling: other.lineFilling ?? lineFilling,
    wordBreaking: other.wordBreaking ?? wordBreaking,
    ellipsis: other.ellipsis ?? ellipsis,
    maxLines: other.maxLines ?? maxLines,
    decoration: other.decoration ?? decoration,
    decorationColor: other.decorationColor ?? decorationColor,
    decorationGap: other.decorationGap ?? decorationGap,
    decorationWidth: other.decorationWidth ?? decorationWidth,
    lineSeat: other.lineSeat ?? lineSeat,
    cursor: other.cursor ?? cursor,
    textPicking: other.textPicking ?? textPicking,
    catchesPointer: other.catchesPointer ?? catchesPointer,
    keepsColors: other.keepsColors ?? keepsColors,
    touchPanning: other.touchPanning ?? touchPanning,
    transitions: other.transitions ?? transitions,
    animation: other.animation ?? (_fadesUnder(other) ? null : animation),
    fold: other.fold ?? fold,
    container: other.container ?? container,
    containsHeight: other.containsHeight ?? containsHeight,
    marker: other.marker ?? marker,
    markerColor: other.markerColor ?? markerColor,
    tableLines: other.tableLines ?? tableLines,
    fixedColumns: other.fixedColumns ?? fixedColumns,
    before: before?.under(other.before) ?? other.before,
    after: after?.under(other.after) ?? other.after,
    on: on,
  );

  bool get _setsSides => left != null && right != null;

  /// Whether a fade has taken the place of the mask and the animation of this
  /// style by the time that [other] is over it.
  bool _fadesUnder(BoxStyle other) =>
      scrollFade != null || other.scrollFade != null;

  /// This style with [start] and [end] as the sides that they are in a text of
  /// that direction. The changes in [on] stay out.
  BoxStyle facing({required bool rightToLeft}) {
    final Insets? margin = this.margin?.facing(rightToLeft: rightToLeft);
    final Insets? padding = this.padding?.facing(rightToLeft: rightToLeft);
    if (start == null &&
        end == null &&
        identical(margin, this.margin) &&
        identical(padding, this.padding) &&
        scrollMargin?.start == null &&
        scrollMargin?.end == null &&
        scrollPadding?.start == null &&
        scrollPadding?.end == null) {
      return this;
    }
    return _under(
      BoxStyle(
        left: rightToLeft ? end : start,
        right: rightToLeft ? start : end,
        margin: margin,
        padding: padding,
        scrollMargin: scrollMargin?.facing(rightToLeft: rightToLeft),
        scrollPadding: scrollPadding?.facing(rightToLeft: rightToLeft),
      ),
    );
  }

  /// Every value in a fixed order, to compare styles and to name them.
  List<Object?> get values => [
    display,
    direction,
    wrap,
    align,
    justify,
    alignContent,
    justifyItems,
    alignSelf,
    justifySelf,
    rowGap,
    columnGap,
    grow,
    shrink,
    basis,
    order,
    columns,
    rows,
    areas,
    area,
    column,
    row,
    fillByColumn,
    autoColumns,
    autoRows,
    newspaperColumns,
    keepWhole,
    position,
    top,
    right,
    bottom,
    left,
    start,
    end,
    layer,
    width,
    height,
    minWidth,
    minHeight,
    maxWidth,
    maxHeight,
    aspectRatio,
    margin,
    padding,
    overflowX,
    overflowY,
    scrollbars,
    holdsScrollX,
    holdsScrollY,
    anchorsScroll,
    scrollMargin,
    scrollPadding,
    scrollFade,
    background,
    fills,
    groundReach,
    border,
    corners,
    shadows,
    outline,
    outlineGap,
    opacity,
    visible,
    filter,
    backdrop,
    blend,
    mask,
    transform,
    shift,
    pivot,
    clipped,
    clip,
    fit,
    fitPoint,
    color,
    fonts,
    fontSize,
    weight,
    slant,
    leading,
    lineHeight,
    tracking,
    tabularFigures,
    textShadows,
    textAlign,
    textTransform,
    whiteSpace,
    lineFilling,
    wordBreaking,
    ellipsis,
    maxLines,
    decoration,
    decorationColor,
    decorationGap,
    decorationWidth,
    lineSeat,
    cursor,
    textPicking,
    catchesPointer,
    keepsColors,
    touchPanning,
    transitions,
    animation,
    fold,
    container,
    containsHeight,
    marker,
    markerColor,
    tableLines,
    fixedColumns,
    before,
    after,
  ];

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! BoxStyle || !sameItems(on, other.on)) return false;
    final List<Object?> mine = values, theirs = other.values;
    for (int i = 0; i < mine.length; i++) {
      final Object? a = mine[i], b = theirs[i];
      if (a is List<Object?> && b is List<Object?>) {
        if (!sameItems(a, b)) return false;
      } else if (a != b) {
        return false;
      }
    }
    return true;
  }

  @override
  int get hashCode => Object.hash(
    Object.hashAll([
      for (final Object? value in values)
        value is List<Object?> ? Object.hashAll(value) : value,
    ]),
    Object.hashAll(on),
  );
}
