import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

/// Colors, typefaces and corners a component face reads from its theme.
/// Only build one after [covers] confirms that skins apply. High contrast
/// turns them off.
class Skin {
  final ArcaneTheme theme;
  const Skin(this.theme);

  static bool covers(ArcaneTheme theme) => theme.colors.roles != null;

  ButtonStyleId get style => theme.controls.buttonStyle;
  ControlConfig get controls => theme.controls;
  ThemePalette get palette => theme.colors.roles!;
  FontConfig get fonts => theme.typefaces;
  bool get dark => palette.isDark;

  bool get ascii => style == ButtonStyleId.ascii;
  bool get minimal => style == ButtonStyleId.minimalism;
  bool get classic => style == ButtonStyleId.win95;
  bool get neon => style == ButtonStyleId.neon;
  bool get shadcn => style == ButtonStyleId.shadcn;
  bool get comic => style == ButtonStyleId.neucomic;
  bool get brutal => style == ButtonStyleId.neubrutalism;
  bool get book => style == ButtonStyleId.knowledgeBase;
  bool get arcane => style == ButtonStyleId.arcane;
  bool get studio => style == ButtonStyleId.studio;
  bool get simple => shadcn || minimal;
  bool get bold => comic || brutal;

  /// Size of a default glyph beside the small labels of tabs and lists. Null
  /// keeps the size the glyph came with.
  double? get listGlyph => minimal || studio ? 16 : null;

  /// Style of a short remark inside a control, such as a counter or a prompt.
  /// Null keeps the running text.
  static TextStyle? remark(ArcaneTheme theme) {
    final double? size = switch (theme.controls.buttonStyle) {
      ButtonStyleId.minimalism => 12,
      ButtonStyleId.studio => theme.controls.fontSize - 1,
      _ => null,
    };
    return size == null
        ? null
        : TextStyle(
            color: Color(theme.colors.muted),
            fontFamily: theme.typefaces.controlOrSans,
            fontSize: size,
            height: 16 / 12,
          );
  }

  /// Inks of the NeuComic page.
  ComicPrint get inks => ComicPrint(palette);

  double get cornerXs => theme.corners.xs;
  double get cornerSm => theme.corners.sm;
  double get cornerMd => theme.corners.md;

  /// The lip under a panel of the house family, in the color of its [edge],
  /// and the shadow of one that floats over the page. A flat theme has no lip,
  /// and Studio has neither.
  List<BoxShadow> lift({bool floating = false, int? edge}) {
    if (studio) return const <BoxShadow>[];
    final double lip = theme.elevation.clamp(0, 3).toDouble();
    return <BoxShadow>[
      if (lip > 0) BoxShadow(color: Color(edge ?? outlineInk), offsetY: lip),
      if (floating)
        BoxShadow(
          color: dark ? const Color(0x73000000) : Color(theme.shadowColor),
          offsetY: 10,
          blurRadius: 28,
        ),
    ];
  }

  /// Outline of a panel that only holds content. Minimalism rules it off above
  /// and below instead of closing its sides.
  Border panelBorder(int edge) => minimal
      ? Border.ruled(
          color: Color(palette.foreground),
          foot: Color(palette.border),
        )
      : Border.all(color: Color(edge), width: rule(theme));

  /// Corner of a Shadcn control, halfway between a menu row and a panel.
  double get cornerControl => (cornerSm + cornerMd) / 2;

  /// Outline shared by the panels of each family.
  int get outlineInk => switch (style) {
    ButtonStyleId.arcane => theme.borderColor,
    ButtonStyleId.minimalism => palette.input,
    _ => palette.border,
  };

  /// Width of a character cell of ArcaneMono, by type size.
  static const double cellWidth = .60205;

  /// Width of an incidental rule. Nothing in Neubrutalism is thinner than
  /// the outline of its panels.
  static double rule(ArcaneTheme theme) => slabs(theme) ? 3 : 1;

  /// Neubrutalism builds its parts out of printed slabs.
  static bool slabs(ArcaneTheme theme) => covers(theme) && Skin(theme).brutal;

  /// Outline of a panel or control filled with [fill].
  int keyInk(int fill) => brutal ? palette.slabLine(fill) : outlineInk;

  /// Edges of a Win95 bevel on the face color of the scheme.
  ClassicEdges get edges => ClassicEdges.of(palette);

  /// Shadcn sets its segments into one filled track and raises the chosen
  /// one. Toggles, tabs and other segmented rows share the three colors.
  int get segmentTrack => dark ? palette.muted : palette.secondary;
  int get segmentFill => dark ? palette.input : palette.background;
  int get segmentEdge => dark
      ? PaletteGenerator.blendColors(palette.foreground, palette.input, .12)
      : palette.input;

  /// Neon meters keep their dark glass in daylight.
  ThemePalette get glass =>
      neon && !dark ? theme.darkColors.roles ?? palette : palette;

  /// Shift [tone] toward the page ink until its text reads on [fill] over
  /// the page, a card and a popup. Statuses keep their hue this way.
  static int legible(ThemePalette p, int tone, int fill) {
    final fills = [
      for (final int panel in {p.background, p.card, p.popover})
        over(fill, panel),
    ];
    for (int step = 0; step < 10; step++) {
      final candidate = PaletteGenerator.blendColors(
        p.foreground,
        tone,
        step / 10,
      );
      if (fills.every((under) => contrastRatio(candidate, under) >= 4.5)) {
        return candidate;
      }
    }
    return p.foreground;
  }

  /// The same for marks and fills, which need a 3:1 step from [surfaces].
  static int visible(ThemePalette p, int tone, Iterable<int> surfaces) {
    for (int step = 0; step < 10; step++) {
      final candidate = PaletteGenerator.blendColors(
        p.foreground,
        tone,
        step / 10,
      );
      if (surfaces.every((under) => contrastRatio(candidate, under) >= 3)) {
        return candidate;
      }
    }
    return p.foreground;
  }

  /// Black or white, whichever reads on a fill the caller picked.
  static int readable(int preferred, int fill) {
    if (contrastRatio(preferred, fill) >= 4.5) return preferred;
    return contrastRatio(0xffffffff, fill) >= 4.5 ? 0xffffffff : 0xff000000;
  }

  /// Flatten a translucent paint onto an opaque surface.
  static int over(int color, int surface) =>
      PaletteGenerator.blendColors(color, surface, (color >>> 24) / 255);
}
