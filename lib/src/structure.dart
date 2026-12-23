import 'dart:math' as math;

import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/ascii_panel.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/glyph.dart';
import 'package:arcane_ui/src/runtime.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';
import 'package:arcane_ui/src/widgets.dart';
import 'package:arcane_ui_theme/arcane_ui_theme.dart';

int _asciiRule(Palette colors) =>
    PaletteGenerator.blendColors(colors.accent, colors.background, .56);

enum SkeletonShape { rectangle, circle, text }

/// A decorative loading placeholder. Announce the operation once on the
/// surrounding screen.
class ArcaneSkeleton extends Widget {
  final SkeletonShape shape;
  final double? width, height, widthFactor;
  final bool animate;

  const ArcaneSkeleton({
    this.shape = SkeletonShape.rectangle,
    this.width,
    this.height,
    this.widthFactor,
    this.animate = true,
    super.key,
  }) : assert(width == null || (width > 0 && width < double.infinity)),
       assert(height == null || (height > 0 && height < double.infinity)),
       assert(
         widthFactor == null ||
             (width == null &&
                 shape != SkeletonShape.circle &&
                 widthFactor > 0 &&
                 widthFactor <= 1),
       ),
       assert(
         shape != SkeletonShape.circle ||
             width == null ||
             height == null ||
             width == height,
       );

  const ArcaneSkeleton.circle({double? height, bool animate = true, Key? key})
    : this(
        shape: SkeletonShape.circle,
        height: height,
        animate: animate,
        key: key,
      );
  const ArcaneSkeleton.line({
    double? width,
    double? widthFactor,
    bool animate = true,
    Key? key,
  }) : this(
         shape: SkeletonShape.text,
         width: width,
         widthFactor: widthFactor,
         animate: animate,
         key: key,
       );

  bool get circle => shape == SkeletonShape.circle;
  double get extent =>
      height ??
      switch (shape) {
        SkeletonShape.circle => width ?? 40,
        SkeletonShape.rectangle => 20,
        SkeletonShape.text => 16,
      };
  double? get fixedWidth => circle ? extent : width;
  double radius(ArcaneTheme theme) {
    final style = theme.controls.buttonStyle;
    if (style == ButtonStyleId.ascii || style == ButtonStyleId.win95) return 0;
    if (circle) return extent / 2;
    return switch (style) {
      ButtonStyleId.neon => 4.0,
      ButtonStyleId.shadcn => 6.0,
      ButtonStyleId.neucomic => 2.0,
      ButtonStyleId.arcane || ButtonStyleId.studio => theme.corners.xs,
      _ => 0.0,
    }.clamp(0, extent / 2);
  }

  /// The original skeletons breathe at different rates. Duration measures
  /// one direction of the cycle, from the first opacity to the second.
  ({double start, double end, int milliseconds, int steps})? pulse(
    ArcaneTheme theme,
  ) {
    if (!animate || theme.reducedMotion) return null;
    return switch (theme.controls.buttonStyle) {
      ButtonStyleId.win95 ||
      ButtonStyleId.neucomic ||
      ButtonStyleId.studio => null,
      ButtonStyleId.neubrutalism => (
        start: .55,
        end: .85,
        milliseconds: 700,
        steps: 0,
      ),
      ButtonStyleId.minimalism => (
        start: .45,
        end: .9,
        milliseconds: 900,
        steps: 0,
      ),
      ButtonStyleId.ascii => (start: .4, end: 1.0, milliseconds: 950, steps: 4),
      ButtonStyleId.knowledgeBase => (
        start: 1.0,
        end: .6,
        milliseconds: 1400,
        steps: 0,
      ),
      _ => (start: 1.0, end: .5, milliseconds: 1000, steps: 0),
    };
  }

  double restingOpacity(ArcaneTheme theme) =>
      theme.controls.buttonStyle == ButtonStyleId.neubrutalism
      ? (animate ? .7 : .55)
      : 1;

  int surface(ArcaneTheme theme) {
    final palette = theme.colors.roles;
    if (palette == null) return fill(theme.colors);
    return switch (theme.controls.buttonStyle) {
      ButtonStyleId.ascii => _asciiRule(theme.colors),
      ButtonStyleId.neon => PaletteGenerator.blendColors(
        palette.ring,
        palette.card,
        palette.isDark ? .18 : .3,
      ),
      ButtonStyleId.neucomic => palette.muted,
      ButtonStyleId.neubrutalism => palette.card,
      ButtonStyleId.minimalism => palette.accentHover,
      ButtonStyleId.shadcn || ButtonStyleId.studio => palette.secondary,
      ButtonStyleId.knowledgeBase => palette.muted,
      ButtonStyleId.arcane => palette.accent,
      _ => fill(theme.colors),
    };
  }

  int fill(Palette colors) => (colors.ink & 0xffffff) | 0x30000000;
}

class ArcaneSkeletonText extends StatelessWidget {
  final int lines;
  final double? lineHeight;
  final bool animate;
  const ArcaneSkeletonText({
    this.lines = 3,
    this.lineHeight,
    this.animate = true,
    super.key,
  }) : assert(lines >= 0),
       assert(
         lineHeight == null || (lineHeight > 0 && lineHeight < double.infinity),
       );

  @override
  Widget build(BuildContext context) =>
      _lines(lines, lineHeight ?? 16, .7, animate);
}

Widget _lines(int count, double height, double last, bool animate) => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  mainAxisSize: MainAxisSize.min,
  spacing: 8,
  children: [
    for (var i = 0; i < count; i++)
      ArcaneSkeleton(
        shape: SkeletonShape.text,
        height: height,
        widthFactor: i == count - 1 ? last : 1,
        animate: animate,
      ),
  ],
);

class ArcaneSkeletonCard extends StatelessWidget {
  final int lines;
  final bool showAvatar, animate;
  const ArcaneSkeletonCard({
    this.showAvatar = true,
    this.lines = 3,
    this.animate = true,
    super.key,
  }) : assert(lines >= 0);
  @override
  Widget build(BuildContext context) {
    final theme = context.theme;
    final style = theme.controls.buttonStyle;
    final palette = theme.colors.roles;
    final double room = style == ButtonStyleId.studio
        ? Skin(theme).denseInset
        : 24;
    final EdgeInsets padding = EdgeInsets.all(room);
    final body = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: room,
      children: [
        if (showAvatar)
          Row(
            spacing: 16,
            children: [
              ArcaneSkeleton.circle(height: 48, animate: animate),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 8,
                  children: [
                    ArcaneSkeleton.line(widthFactor: .4, animate: animate),
                    ArcaneSkeleton(
                      shape: SkeletonShape.text,
                      widthFactor: .6,
                      height: 14,
                      animate: animate,
                    ),
                  ],
                ),
              ),
            ],
          ),
        if (lines > 0) _lines(lines, 16, .8, animate),
      ],
    );
    if (palette == null) {
      return Card(padding: padding, child: body);
    }
    if (style == ButtonStyleId.neucomic) {
      return Container(
        padding: padding,
        decoration: ComicDecoration.panel(ComicPrint(palette)),
        child: body,
      );
    }
    if (style == ButtonStyleId.ascii) return asciiPanel(theme, body);
    if (style == ButtonStyleId.win95) {
      return beveled(palette, Bevel.raised, padding: padding, child: body);
    }
    // These placeholders use a flat surface even in elevated card themes.
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: Color(palette.card),
        border: Skin(theme).panelBorder(palette.border),
        borderRadius: switch (style) {
          ButtonStyleId.arcane ||
          ButtonStyleId.shadcn ||
          ButtonStyleId.studio ||
          ButtonStyleId.neon ||
          ButtonStyleId.knowledgeBase => Radius.md,
          _ => Radius.none,
        },
      ),
      child: body,
    );
  }
}

enum SeparatorVariant { standard, subtle, bold }

enum SeparatorOrientation { horizontal, vertical }

class ArcaneSeparator extends Widget {
  final SeparatorOrientation orientation;
  final SeparatorVariant variant;
  final String? label;
  final ArcaneGlyph? icon;
  final Color? color;
  final bool dashed;
  final bool decorative;
  final double? margin;
  final double? height;

  const ArcaneSeparator({
    this.orientation = SeparatorOrientation.horizontal,
    this.variant = SeparatorVariant.standard,
    this.label,
    this.icon,
    this.color,
    this.dashed = false,
    this.decorative = true,
    this.margin,
    this.height,
    super.key,
  }) : assert(margin == null || (margin >= 0 && margin < double.infinity)),
       assert(height == null || (height > 0 && height < double.infinity));

  /// Creates a vertical separator.
  const ArcaneSeparator.vertical({
    this.variant = SeparatorVariant.standard,
    this.color,
    this.dashed = false,
    this.decorative = true,
    this.margin,
    this.height,
    super.key,
  }) : assert(margin == null || (margin >= 0 && margin < double.infinity)),
       assert(height == null || (height > 0 && height < double.infinity)),
       orientation = SeparatorOrientation.vertical,
       label = null,
       icon = null;

  /// Creates a separator with a text label in the middle.
  const ArcaneSeparator.withLabel({
    required String this.label,
    this.variant = SeparatorVariant.standard,
    this.color,
    this.dashed = false,
    this.margin,
    super.key,
  }) : assert(margin == null || (margin >= 0 && margin < double.infinity)),
       orientation = SeparatorOrientation.horizontal,
       icon = null,
       decorative = false,
       height = null;

  /// Creates a separator with an icon in the middle.
  const ArcaneSeparator.withIcon({
    required ArcaneGlyph this.icon,
    this.variant = SeparatorVariant.standard,
    this.color,
    this.dashed = false,
    this.margin,
    super.key,
  }) : assert(margin == null || (margin >= 0 && margin < double.infinity)),
       orientation = SeparatorOrientation.horizontal,
       label = null,
       decorative = false,
       height = null;

  /// Creates a dashed separator.
  const ArcaneSeparator.dashed({
    this.orientation = SeparatorOrientation.horizontal,
    this.variant = SeparatorVariant.standard,
    this.label,
    this.icon,
    this.color,
    this.margin,
    this.height,
    super.key,
  }) : assert(margin == null || (margin >= 0 && margin < double.infinity)),
       assert(height == null || (height > 0 && height < double.infinity)),
       dashed = true,
       decorative = true;

  /// Creates a subtle (muted) separator.
  const ArcaneSeparator.subtle({
    this.orientation = SeparatorOrientation.horizontal,
    this.label,
    this.icon,
    this.color,
    this.dashed = false,
    this.margin,
    this.height,
    super.key,
  }) : assert(margin == null || (margin >= 0 && margin < double.infinity)),
       assert(height == null || (height > 0 && height < double.infinity)),
       variant = SeparatorVariant.subtle,
       decorative = true;

  /// Creates a bold (thicker) separator.
  const ArcaneSeparator.bold({
    this.orientation = SeparatorOrientation.horizontal,
    this.label,
    this.icon,
    this.color,
    this.dashed = false,
    this.margin,
    this.height,
    super.key,
  }) : assert(margin == null || (margin >= 0 && margin < double.infinity)),
       assert(height == null || (height > 0 && height < double.infinity)),
       variant = SeparatorVariant.bold,
       decorative = true;

  bool get vertical => orientation == SeparatorOrientation.vertical;
  double get thickness => variant == SeparatorVariant.bold ? 2 : 1;
  String? get caption => vertical ? null : label?.trim();
  String? get semantics {
    if (caption?.isNotEmpty ?? false) return caption;
    if (decorative) return null;
    return vertical ? 'Vertical separator' : icon?.description ?? 'Separator';
  }

  /// Side of the lozenge a printed rule carries at its centre, or 0 for none.
  double ornament(ArcaneTheme theme) =>
      theme.controls.buttonStyle != ButtonStyleId.knowledgeBase ||
          vertical ||
          dashed ||
          variant == SeparatorVariant.subtle ||
          icon != null ||
          (caption?.isNotEmpty ?? false)
      ? 0
      : variant == SeparatorVariant.bold
      ? 7
      : 5;

  TextStyle? labelStyle(ArcaneTheme theme) {
    if (caption == null) return null;
    final ButtonStyleId id = theme.controls.buttonStyle;
    final bool comic = id == ButtonStyleId.neucomic;
    final bool brutal = id == ButtonStyleId.neubrutalism;
    final bool minimal = id == ButtonStyleId.minimalism;
    final bool book = id == ButtonStyleId.knowledgeBase;
    return TextStyle(
      fontSize: switch (id) {
        ButtonStyleId.ascii => 16,
        ButtonStyleId.minimalism => 12,
        ButtonStyleId.neucomic => 15,
        ButtonStyleId.knowledgeBase => 16,
        ButtonStyleId.arcane ||
        ButtonStyleId.studio => theme.controls.fontSize - 1,
        _ => 14,
      },
      fontFamily: minimal || brutal || comic
          ? theme.typefaces.controlOrSans
          : theme.typefaces.sans,
      height: switch (id) {
        ButtonStyleId.neucomic => 1.5,
        ButtonStyleId.neubrutalism => 1.4,
        _ => 1.6,
      },
      color: Color(comic || brutal ? theme.colors.ink : theme.colors.muted),
      fontWeight: comic || brutal ? FontWeight.bold : FontWeight.normal,
      smallCaps: book ? true : null,
      letterSpacing: book ? .6 : 0,
    );
  }

  bool _heavy(ArcaneTheme theme) =>
      color == null &&
      variant != SeparatorVariant.subtle &&
      switch (theme.controls.buttonStyle) {
        ButtonStyleId.neucomic => caption != null,
        ButtonStyleId.neubrutalism => true,
        _ => false,
      };

  /// Rules in the print families are as heavy as their frames. NeuComic keeps
  /// that for the captioned ones.
  int ruleColor(ArcaneTheme theme) {
    final ThemePalette? roles = theme.colors.roles;
    if (color == null && roles != null) {
      switch (theme.controls.buttonStyle) {
        case ButtonStyleId.minimalism:
          return switch (variant) {
            SeparatorVariant.standard => roles.input,
            SeparatorVariant.subtle => roles.border,
            SeparatorVariant.bold => roles.foreground,
          };
        case ButtonStyleId.neon:
          return switch (variant) {
            SeparatorVariant.subtle => roles.border & 0xffffff | 0x99000000,
            SeparatorVariant.standard => roles.border,
            SeparatorVariant.bold => roles.controlLine,
          };
        case ButtonStyleId.shadcn:
          return switch (variant) {
            SeparatorVariant.standard => roles.border,
            SeparatorVariant.subtle => PaletteGenerator.blendColors(
              roles.border,
              roles.background,
              .6,
            ),
            SeparatorVariant.bold => roles.input,
          };
        case ButtonStyleId.studio:
          return variant == SeparatorVariant.bold ? roles.input : roles.border;
        default:
      }
    }
    if (color != null || variant == SeparatorVariant.subtle) {
      return stroke(theme.colors);
    }
    if (theme.controls.buttonStyle == ButtonStyleId.ascii) {
      return _asciiRule(theme.colors);
    }
    if (_heavy(theme)) {
      return theme.colors.roles?.foreground ?? theme.colors.ink;
    }
    if (ComicPrint.of(theme) case final ComicPrint print) return print.rule;
    if (caption != null || theme.controls.buttonStyle == ButtonStyleId.arcane) {
      return theme.colors.roles?.border ?? stroke(theme.colors);
    }
    return stroke(theme.colors);
  }

  double ruleWidth(ArcaneTheme theme) => switch (theme.controls.buttonStyle) {
    ButtonStyleId.neubrutalism => switch (variant) {
      SeparatorVariant.subtle => 1,
      SeparatorVariant.standard => 3,
      SeparatorVariant.bold => 6,
    },
    ButtonStyleId.neucomic when _heavy(theme) => math.max(thickness, 2),
    ButtonStyleId.ascii when !dashed => thickness * 1.5,
    _ => thickness,
  };

  /// Room between the caption or the icon and the line on either side.
  double labelGap(ArcaneTheme theme) => switch (theme.controls.buttonStyle) {
    _ when caption == null => 8,
    ButtonStyleId.ascii => 16 * Skin.cellWidth,
    ButtonStyleId.win95 => 6,
    ButtonStyleId.studio => 8,
    _ => 16,
  };

  int stroke(Palette colors) {
    if (color != null) return color!.value;
    if (variant == SeparatorVariant.subtle) {
      return (colors.muted & 0xffffff) | 0x80000000;
    }
    return colors.muted;
  }
}
