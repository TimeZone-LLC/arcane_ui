import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/skin.dart';

export 'package:arcane_ui/src/bevel.dart' show Bevel;

/// Shape of a status mark: a round dot, a square, the crumbled [PixelArt.dot]
/// or the diamond of a printer.
enum LabelMark { dot, square, pixels, diamond }

/// Logical dimensions for inline status labels and keycaps. Colors a widget
/// sets itself replace those of the face. High-contrast themes keep their own
/// palette resolution.
class LabelFace {
  final int ink, fill, border, weight, mark;
  final String font;
  final String? symbol;
  final double size,
      lineHeight,
      separatorSize,
      separatorHeight,
      x,
      y,
      stroke,
      radius,
      gap,
      diameter,
      dotStroke,
      tracking,
      shadow,
      minWidth,
      minHeight;
  final bool uppercase, bracketed;
  final LabelMark shape;

  /// Win95 raises keycaps and sinks status panes.
  final Bevel? bevel;

  /// Size of a leading icon. Null keeps the size the caller picked.
  final double? glyph;

  /// Extra depth of the lower line, as on the cap of a key.
  final double base;

  /// Cut like a paper stamp instead of framed.
  final bool stamp;
  final ThemePalette palette;

  const LabelFace._(
    this.palette,
    this.ink,
    this.size,
    this.lineHeight, {
    required this.font,
    this.separatorSize = 12,
    this.separatorHeight = 1.6,
    this.fill = 0,
    this.border = 0,
    this.stroke = 0,
    this.radius = 0,
    this.x = 0,
    this.y = 0,
    this.gap = 6,
    this.weight = 400,
    this.tracking = 0,
    this.diameter = 0,
    this.dotStroke = 0,
    this.shadow = 0,
    this.uppercase = false,
    this.base = 0,
    this.stamp = false,
    this.symbol,
    this.bevel,
    this.bracketed = false,
    this.shape = LabelMark.dot,
    this.minWidth = 0,
    this.minHeight = 0,
    this.glyph,
    int? mark,
  }) : mark = mark ?? ink;

  ClassicEdges get edges => ClassicEdges.of(palette);

  /// The black outline of a colored slab would vanish on a dark page.
  int get shadowInk => palette.border;
  bool get monospace => const {
    'Hack',
    'ArcaneMono',
    'ArcanePixelMono',
    'Space Mono',
  }.contains(font);

  LabelFace _with({
    double scale = 1,
    int? ink,
    int? fill,
    int? border,
    int? mark,
    double? stroke,
    double? shadow,
    bool flat = false,
    bool? bracketed,
    double? x,
  }) => LabelFace._(
    palette,
    ink ?? this.ink,
    // Small labels stop shrinking before they become hard to read.
    crispSize(
      font,
      scale < 1 ? math.max(math.min(size, 11), size * scale) : size * scale,
    ),
    lineHeight,
    font: font,
    separatorSize: separatorSize,
    separatorHeight: separatorHeight,
    fill: fill ?? this.fill,
    border: border ?? this.border,
    stroke: stroke ?? this.stroke,
    radius: radius,
    x: _whole((x ?? this.x) * scale),
    y: _whole(y * scale),
    gap: _whole(gap * scale),
    weight: weight,
    tracking: tracking,
    diameter: _whole(diameter * scale),
    dotStroke: dotStroke,
    shadow: shadow ?? this.shadow,
    uppercase: uppercase,
    // A hairline keeps its weight at every size.
    base: stroke != null
        ? 0
        : base > 1
        ? base * scale
        : base,
    stamp: stamp,
    symbol: symbol,
    bevel: flat ? null : bevel,
    bracketed: bracketed ?? this.bracketed,
    shape: shape,
    minWidth: minWidth * scale,
    minHeight: minHeight * scale,
    glyph: glyph,
    mark: mark ?? this.mark,
  );

  double _whole(double value) =>
      isBitmapFace(font) ? value.roundToDouble() : value;

  static double _scale(ComponentSize size) => switch (size) {
    ComponentSize.sm => .875,
    ComponentSize.md => 1,
    ComponentSize.lg => 1.2,
  };

  static LabelFace? badge(ArcaneTheme theme, ArcaneStatusBadge badge) {
    if (!Skin.covers(theme)) return null;
    final p = theme.colors.roles!;
    final base = _badge(theme, p, badge);
    final background = badge.background?.value;
    final label =
        badge.labelColor?.value ??
        (background == null
            ? null
            : Skin.readable(base.ink, Skin.over(background, p.background)));
    return base._with(
      scale: _scale(badge.size),
      fill: background,
      ink: label,
      border: badge.borderColor?.value,
      stroke: badge.borderColor == null ? null : math.max(1, base.stroke),
    );
  }

  static LabelFace _badge(
    ArcaneTheme theme,
    ThemePalette p,
    ArcaneStatusBadge badge,
  ) {
    final fonts = theme.typefaces;
    final variant = badge.variant;
    final status = variant == BadgeVariant.status;
    final custom = badge.accentColor?.value;
    final tone =
        custom ??
        switch (badge.status) {
          StatusType.online || StatusType.success => p.success,
          StatusType.away || StatusType.warning => p.warning,
          StatusType.busy || StatusType.error => p.destructive,
          StatusType.offline => p.mutedForeground,
          StatusType.info => p.info,
        };
    // Null for the variants each family draws its own way.
    final (int, int)? solid = switch (variant) {
      BadgeVariant.primary => (p.primary, p.primaryForeground),
      BadgeVariant.successSolid => (p.success, p.successForeground),
      BadgeVariant.warningSolid => (p.warning, p.warningForeground),
      BadgeVariant.errorSolid => (p.destructive, p.destructiveForeground),
      BadgeVariant.infoSolid => (p.info, p.infoForeground),
      _ => null,
    };
    final outline = variant == BadgeVariant.outline;
    switch (theme.controls.buttonStyle) {
      case ButtonStyleId.arcane:
        final int fill = status
            ? Color(tone).withAlpha(31).value
            : outline
            ? 0
            : solid?.$1 ?? p.accent;
        return LabelFace._(
          p,
          status
              ? Skin.legible(p, tone, fill)
              : outline
              ? p.foreground
              : solid?.$2 ?? p.inkOn(p.accent),
          theme.controls.fontSize - 2,
          1.4,
          font: fonts.controlOrSans,
          weight: 600,
          fill: fill,
          border: status
              ? Color(tone).withAlpha(115).value
              : outline
              ? p.input
              : solid?.$1 ??
                    PaletteGenerator.blendColors(p.primary, p.accent, .2),
          stroke: 1,
          radius: theme.corners.xs,
          x: 7,
          y: 1.5,
          gap: 5,
          shape: LabelMark.pixels,
          diameter: 8,
          mark: custom ?? (status ? tone : null),
        );
      case ButtonStyleId.studio:
        final int fill = status
            ? Color(tone).withAlpha(31).value
            : outline
            ? 0
            : solid?.$1 ?? p.secondary;
        final double text = theme.controls.fontSize - 2;
        return LabelFace._(
          p,
          status
              ? Skin.legible(p, tone, fill)
              : outline
              ? p.foreground
              : solid?.$2 ?? p.secondaryForeground,
          text,
          (text * 1.45).roundToDouble() / text,
          font: fonts.controlOrSans,
          weight: 500,
          fill: fill,
          border: status
              ? Color(tone).withAlpha(115).value
              : outline
              ? p.input
              : fill,
          stroke: 1,
          radius: theme.corners.xs,
          x: 6,
          gap: 5,
          diameter: 6,
          glyph: 12,
          mark: custom ?? (status ? tone : null),
        );
      case ButtonStyleId.ascii:
        final symbol = switch (badge.status) {
          StatusType.success => '[√]',
          StatusType.warning => '[!]',
          StatusType.error => '[×]',
          _ => '●',
        };
        if (status) {
          return LabelFace._(
            p,
            symbol == '●' ? p.foreground : Skin.legible(p, tone, 0),
            14,
            1.6,
            font: fonts.sans,
            gap: 4.21436,
            symbol: symbol,
            mark: custom ?? (symbol == '●' ? tone : null),
          );
        }
        // Solid statuses print in reverse video.
        if (solid != null && variant != BadgeVariant.primary) {
          return LabelFace._(
            p,
            solid.$2,
            14,
            1.6,
            font: fonts.sans,
            fill: solid.$1,
            x: 8.43,
            gap: 4.21436,
            mark: custom,
          );
        }
        return LabelFace._(
          p,
          variant == BadgeVariant.primary ? p.primary : p.foreground,
          14,
          1.6,
          font: fonts.sans,
          gap: 4.21436,
          bracketed: true,
          mark: custom ?? (outline ? p.mutedForeground : p.secondaryForeground),
        );
      case ButtonStyleId.minimalism:
        return LabelFace._(
          p,
          status
              ? Skin.legible(p, tone, 0)
              : outline
              ? p.foreground
              : solid?.$2 ?? p.foreground,
          11,
          16 / 11,
          font: fonts.controlOrSans,
          fill: status || outline ? 0 : solid?.$1 ?? p.secondary,
          border: status
              ? Skin.legible(p, tone, 0)
              : outline
              ? p.foreground
              : solid?.$1 ?? p.input,
          stroke: 1,
          x: 6,
          y: 1,
          gap: 6,
          diameter: 6,
          shape: LabelMark.square,
          glyph: 12 * _scale(badge.size),
          mark: custom ?? (status ? tone : null),
        );
      case ButtonStyleId.shadcn:
        final fill = status
            ? Color(tone).withAlpha(26).value
            : outline
            ? 0
            : solid?.$1 ?? p.secondary;
        return LabelFace._(
          p,
          status
              ? Skin.legible(p, tone, fill)
              : outline
              ? p.foreground
              : solid?.$2 ?? p.secondaryForeground,
          12,
          4 / 3,
          font: fonts.sans,
          weight: 500,
          gap: status ? 6 : 4,
          fill: fill,
          border: status
              ? Color(tone).withAlpha(64).value
              : outline
              ? p.input
              : 0,
          stroke: 1,
          radius: theme.corners.sm,
          x: 8,
          y: 2,
          diameter: 6,
          glyph: 12,
          mark: custom ?? (status ? tone : null),
        );
      case ButtonStyleId.win95:
        return LabelFace._(
          p,
          solid?.$2 ?? p.foreground,
          14,
          16 / 14,
          font: fonts.sans,
          fill: solid?.$1 ?? (outline ? 0 : p.card),
          // A state sits in a status bar pane, and a filled label reads as
          // selected text.
          bevel: status
              ? Bevel.pane
              : solid == null && !outline
              ? Bevel.band
              : null,
          border: outline ? p.foreground : 0,
          stroke: outline ? 1 : 0,
          x: 6,
          y: 2,
          gap: 6,
          diameter: 8,
          mark: custom ?? (status ? tone : null),
        );
      case ButtonStyleId.neon:
        final fill = status
            ? Color(tone).withAlpha(41).value
            : outline
            ? 0
            : solid?.$1 ?? p.secondary;
        return LabelFace._(
          p,
          status
              ? Skin.legible(p, tone, fill)
              : outline
              ? p.glow
              : solid?.$2 ?? p.secondaryForeground,
          11,
          1.6,
          font: fonts.mono,
          weight: 700,
          fill: fill,
          border: status
              ? Color(tone).withAlpha(115).value
              : outline
              ? PaletteGenerator.blendColors(p.ring, p.controlLine, .6)
              : solid?.$1 ?? p.controlLine,
          radius: 2,
          stroke: 1,
          x: 8,
          y: 2,
          gap: 7,
          diameter: 7,
          tracking: .22,
          uppercase: true,
          mark: custom ?? (status ? tone : null),
        );
      case ButtonStyleId.neucomic:
        return LabelFace._(
          p,
          solid?.$2 ?? p.foreground,
          13,
          1.3,
          font: fonts.controlOrSans,
          weight: 700,
          fill: status
              ? p.card
              : outline
              ? 0
              : solid?.$1 ?? p.secondary,
          border: p.border,
          stroke: 2,
          radius: 2,
          x: solid == null ? 7 : 10,
          y: solid == null ? 2 : 4,
          gap: status ? 7 : 6,
          diameter: 10,
          dotStroke: 1.5,
          mark: tone,
          tracking: .26,
          stamp: solid != null,
        );
      case ButtonStyleId.neubrutalism:
        return LabelFace._(
          p,
          solid?.$2 ?? p.foreground,
          12,
          1.5,
          font: fonts.controlOrSans,
          weight: 700,
          fill: status || outline ? p.card : solid?.$1 ?? p.secondary,
          border: status || outline || solid == null ? p.border : 0xff000000,
          stroke: 2,
          x: 10,
          y: 3,
          gap: status ? 7 : 6,
          diameter: 10,
          dotStroke: 2,
          mark: tone,
          tracking: .5,
          uppercase: true,
          shadow: outline ? 0 : 2,
        );
      case ButtonStyleId.knowledgeBase:
        final fill = status || outline ? 0 : solid?.$1 ?? p.secondary;
        return LabelFace._(
          p,
          status
              ? Skin.legible(p, tone, fill)
              : outline
              ? p.foreground
              : solid?.$2 ?? p.secondaryForeground,
          13,
          1.4,
          font: fonts.sans,
          weight: 600,
          fill: fill,
          border: status
              ? Color(tone).withAlpha(140).value
              : outline
              ? p.input
              : solid?.$1 ?? p.border,
          stroke: 1,
          x: 8,
          y: 2,
          gap: 7,
          diameter: 7,
          shape: LabelMark.diamond,
          mark: custom ?? (status ? tone : null),
        );
    }
  }

  static LabelFace? keycap(ArcaneTheme theme, ArcaneKbd key) {
    if (!Skin.covers(theme)) return null;
    final p = theme.colors.roles!;
    final face = _keycap(theme, p)._with(scale: _scale(key.size));
    return switch (key.variant) {
      KbdStyle.raised => face,
      KbdStyle.flat when face.bracketed => face._with(mark: p.mutedForeground),
      KbdStyle.flat => face._with(
        fill: switch (theme.controls.buttonStyle) {
          ButtonStyleId.win95 => p.input,
          _ => p.muted,
        },
        stroke: 0,
        shadow: 0,
        flat: true,
      ),
      // A key without brackets prints in reverse video.
      KbdStyle.outline when face.bracketed => face._with(
        bracketed: false,
        fill: p.primaryContainer,
        x: 8.43,
      ),
      KbdStyle.outline => face._with(
        fill: 0,
        border: face.stroke == 0 || p.isDark ? p.mutedForeground : face.border,
        stroke: math.max(1, face.stroke),
        shadow: 0,
        flat: true,
      ),
    };
  }

  static LabelFace _keycap(ArcaneTheme theme, ThemePalette p) {
    final fonts = theme.typefaces;
    switch (theme.controls.buttonStyle) {
      case ButtonStyleId.arcane:
        return LabelFace._(
          p,
          p.foreground,
          theme.controls.fontSize - 2,
          1.2,
          font: fonts.mono,
          weight: 500,
          fill: p.popover,
          border: p.input,
          stroke: 1,
          radius: theme.corners.xs,
          minWidth: 24,
          minHeight: 24,
          x: 6,
          y: 2,
          gap: 5,
        );
      case ButtonStyleId.studio:
        return LabelFace._(
          p,
          p.mutedForeground,
          theme.controls.fontSize - 2,
          1,
          font: fonts.mono,
          fill: p.popover,
          border: p.border,
          stroke: 1,
          radius: theme.corners.xs,
          minWidth: 17,
          minHeight: 17,
          x: 4,
          gap: 3,
        );
      case ButtonStyleId.ascii:
        return LabelFace._(
          p,
          p.foreground,
          14,
          1.6,
          font: fonts.mono,
          bracketed: true,
          mark: p.secondaryForeground,
        );
      case ButtonStyleId.minimalism:
        return LabelFace._(
          p,
          p.foreground,
          11,
          1,
          font: fonts.controlOrSans,
          fill: p.card,
          border: p.input,
          stroke: 1,
          minWidth: 22,
          minHeight: 22,
          x: 5,
          gap: 4,
        );
      case ButtonStyleId.shadcn:
        return LabelFace._(
          p,
          p.mutedForeground,
          12,
          1,
          font: fonts.sans,
          fill: p.muted,
          weight: 500,
          minWidth: 20,
          minHeight: 20,
          x: 4,
          gap: 4,
          radius: theme.corners.xs,
        );
      case ButtonStyleId.win95:
        return LabelFace._(
          p,
          p.foreground,
          14,
          16 / 14,
          font: fonts.sans,
          fill: p.card,
          x: 6,
          y: 3,
          minWidth: 22,
          separatorSize: 14,
          separatorHeight: 16 / 14,
          bevel: Bevel.raised,
        );
      case ButtonStyleId.neon:
        return LabelFace._(
          p,
          p.foreground,
          12,
          1.5,
          font: fonts.mono,
          fill: p.secondary,
          border: p.controlLine,
          stroke: 1,
          radius: 2,
          minWidth: 24,
          x: 6,
          y: 2,
        );
      case ButtonStyleId.neucomic:
        return LabelFace._(
          p,
          p.foreground,
          13,
          1.2,
          font: fonts.controlOrSans,
          weight: 700,
          fill: p.card,
          minWidth: 26,
          separatorHeight: 1.5,
          border: p.border,
          radius: 3,
          stroke: 1.5,
          base: 2.5,
          x: 7,
          y: 2,
        );
      case ButtonStyleId.neubrutalism:
        return LabelFace._(
          p,
          p.foreground,
          13,
          1,
          font: fonts.mono,
          weight: 600,
          fill: p.card,
          tracking: .52,
          minWidth: 26,
          separatorHeight: 1.7,
          border: p.border,
          stroke: 2,
          shadow: 3,
          x: 8,
          y: 3,
        );
      case ButtonStyleId.knowledgeBase:
        return LabelFace._(
          p,
          p.foreground,
          13,
          1.2,
          font: fonts.sans,
          weight: 600,
          fill: p.popover,
          border: p.input,
          stroke: 1,
          base: 1,
          minWidth: 24,
          minHeight: 24,
          x: 6,
          y: 2,
          gap: 5,
        );
    }
  }
}
