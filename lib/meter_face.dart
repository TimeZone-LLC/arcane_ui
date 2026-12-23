import 'dart:convert' show base64Decode;
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/pixel_icon.dart';
import 'package:arcane_ui/src/pixel_art.dart';
import 'package:arcane_ui/src/pixel_pie.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/text_width.dart';
import 'package:arcane_ui/studio_face.dart';

export 'package:arcane_ui/src/pixel_art.dart';
export 'package:arcane_ui/src/pixel_pie.dart';

typedef _RailMetrics = ({
  double height,
  double track,
  double trackStroke,
  double thumb,
  double thumbHeight,
  double thumbStroke,
});

/// Geometry and colors of progress bars, rings, spinners and sliders.
class MeterFace extends Skin {
  final ComponentSize size;
  final int? _tone, _ink, _track;
  final double? _diameter, _height;
  final ArcaneCircularProgress? _ring;
  const MeterFace._(
    super.theme, {
    this.size = ComponentSize.md,
    this._tone,
    this._ink,
    this._track,
    this._diameter,
    this._height,
    this._ring,
  });

  static MeterFace? resolve(ArcaneTheme theme) =>
      Skin.covers(theme) ? MeterFace._(theme) : null;

  static MeterFace? slider(ArcaneTheme theme, ArcaneSlider slider) {
    if (!Skin.covers(theme)) return null;
    final ThemePalette p = Skin(theme).glass;
    return MeterFace._(
      theme,
      size: slider.size,
      tone: switch (slider.variant) {
        SliderVariant.primary => null,
        SliderVariant.success => p.success,
        SliderVariant.warning => p.warning,
        SliderVariant.error => p.destructive,
      },
    );
  }

  static MeterFace? progress(ArcaneTheme theme, ArcaneProgressBar bar) {
    if (!Skin.covers(theme)) return null;
    final ThemePalette p = Skin(theme).glass;
    return MeterFace._(
      theme,
      size: bar.size,
      ink: bar.indicatorColor?.value,
      track: bar.trackColor?.value,
      tone: switch (bar.variant) {
        ProgressVariant.primary => null,
        ProgressVariant.success => p.success,
        ProgressVariant.warning => p.warning,
        ProgressVariant.error => p.destructive,
        ProgressVariant.info => p.info,
      },
    );
  }

  static MeterFace? bar(ArcaneTheme theme, ProgressBar bar) =>
      Skin.covers(theme)
      ? MeterFace._(
          theme,
          ink: bar.indicatorColor,
          track: bar.trackColor,
          height: bar.height,
        )
      : null;

  static MeterFace? circle(ArcaneTheme theme, ArcaneCircularProgress ring) =>
      Skin.covers(theme)
      ? MeterFace._(
          theme,
          ink: ring.fillColor?.value,
          track: ring.trackColor?.value,
          ring: ring,
        )
      : null;

  static MeterFace? spinner(ArcaneTheme theme, ArcaneLoadingSpinner spinner) =>
      Skin.covers(theme)
      ? MeterFace._(theme, ink: spinner.color?.value, diameter: spinner.size)
      : null;

  ThemePalette get p => palette;
  bool get paused => theme.reducedMotion;
  String get font => bold || minimal ? fonts.controlOrSans : fonts.sans;
  String get valueFont => neon || studio ? fonts.mono : font;

  double get line => switch (style) {
    ButtonStyleId.neucomic => 1.5,
    ButtonStyleId.neubrutalism => 1.7,
    ButtonStyleId.win95 => 16 / 14,
    ButtonStyleId.studio => denseLeading,
    _ => 1.6,
  };

  /// Type size of the character meters, which grow with [size].
  double get textSize => switch (size) {
    ComponentSize.sm => 14,
    ComponentSize.md => 16,
    ComponentSize.lg => 20,
  };

  int get ink {
    if (_ink case final color?) return color;
    if (neon) return Skin.visible(glass, _tone ?? glass.ring, [barTrack]);
    if (_tone case final tone?) {
      // Ink lines close a printed fill, so it keeps its pure color.
      if (bold) return tone;
      // The ruler of Minimalism runs beside its blocks, not under them.
      return Skin.visible(p, tone, [
        minimal ? p.card : Skin.over(barTrack, p.card),
        p.background,
      ]);
    }
    if (arcane) return p.mark;
    if (studio) return p.ring;
    return classic && dark ? Skin.visible(p, p.accent, [p.card]) : p.primary;
  }

  /// Segment of a Neon meter that is switched off.
  int get unlit => PaletteGenerator.blendColors(ink, barTrack, dark ? .24 : .3);

  /// Width of a Neon segment and of the gap behind it.
  static const double tick = 3, tickGap = 2;

  /// The print families outline their meters in ink instead of the border.
  int get edge => bold ? outlineInk : (dark ? 0xff080808 : 0xff000000);
  double get shadow => brutal ? 3 : 0;

  /// The hard end of a filled run.
  double get seam => brutal ? 3 : 0;

  /// A character meter of [columns] cells. The cell after the solid run is
  /// half toned, so a value between two cells never leaves a gap.
  static String blocks(double value, int columns) {
    final double fraction = value.clamp(0.0, 1.0);
    final int full = (fraction * columns).floor();
    final int edge = fraction > 0 && full < columns ? 1 : 0;
    return '${'█' * full}${'▒' * edge}${'░' * (columns - full - edge)}';
  }

  double get barHeight {
    if (_height case final height?) {
      return math.max(height, 2 * barStroke + 2);
    }
    final (double small, double medium, double large) = switch (style) {
      ButtonStyleId.ascii => (6, 8, 10),
      ButtonStyleId.minimalism => (6, 10, 14),
      ButtonStyleId.win95 => (14, 18, 22),
      ButtonStyleId.neon => (12, 18, 26),
      ButtonStyleId.shadcn => (4, 6, 10),
      ButtonStyleId.neucomic => (10, 16, 24),
      ButtonStyleId.neubrutalism => (14, 20, 28),
      ButtonStyleId.knowledgeBase => (8, 12, 18),
      ButtonStyleId.arcane => (4, 8, 12),
      ButtonStyleId.studio => (2, 4, 6),
    };
    return switch (size) {
      ComponentSize.sm => small,
      ComponentSize.md => medium,
      ComponentSize.lg => large,
    };
  }

  /// The Win95 blocks fill the well up to a clear pixel inside its edge.
  double get blockHeight => math.max(2, barHeight - 4);
  double get blockWidth => (blockHeight * 2 / 3).roundToDouble();

  /// Distance from one block to the next.
  double get blockPitch => blockWidth + 2;

  double get barStroke => switch (style) {
    ButtonStyleId.neon => 1,
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.neubrutalism => 3,
    _ => 0,
  };

  int get barTrack =>
      _track ??
      switch (style) {
        ButtonStyleId.ascii => 0,
        ButtonStyleId.minimalism => p.input,
        ButtonStyleId.win95 => p.card,
        ButtonStyleId.neon => PaletteGenerator.blendColors(
          0xff000000,
          glass.background,
          .4,
        ),
        ButtonStyleId.shadcn => switch (_tone ?? _ink) {
          final color? => Color(color).withAlpha(dark ? 56 : 38).value,
          null => p.accentHover,
        },
        ButtonStyleId.neucomic => p.card,
        ButtonStyleId.neubrutalism => p.card,
        ButtonStyleId.knowledgeBase => p.muted,
        ButtonStyleId.arcane => p.accent,
        ButtonStyleId.studio => p.accentHover,
      };

  double get barRadius => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => 0,
    ButtonStyleId.neon => 3,
    ButtonStyleId.shadcn => 999,
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.neubrutalism => 0,
    ButtonStyleId.knowledgeBase => 0,
    ButtonStyleId.arcane => math.min(cornerXs, barHeight / PixelArt.edge.rows),
    ButtonStyleId.studio => math.min(cornerXs, barHeight / 2),
  };

  double ringStroke(ArcaneCircularProgress w) {
    final double stroke =
        (brutal ? w.strokeWidth * 2 : w.strokeWidth) +
        (shadcn || studio ? 0 : 2);
    // The heavy ring leaves a figure and a label 52px where it can.
    final double most = brutal && w.label != null
        ? math.max((w.size - 52) / 2, w.size * .175).roundToDouble()
        : w.size / 2;
    return math.min(stroke, most);
  }

  /// The type size [most] of [text] in a Neubrutalism ring. With a label it
  /// takes up to [share] of the opening, and stays clear of the ring.
  double _ringType(double most, double share, String? text) {
    final ArcaneCircularProgress? ring = _ring;
    if (text == null || ring?.label == null) return most;
    final double opening = ring!.size - 2 * ringStroke(ring);
    final double width = textWidth(
      text,
      TextStyle(fontFamily: font, fontSize: 1, fontWeight: FontWeight.w700),
    );
    final double fit = opening * math.min(share, .88 / width);
    return fit.clamp(math.min(9, most), most);
  }

  /// Ink line along both sides of the ring.
  double get ringLine => brutal ? 3 : 0;
  int get ringTrack => neon
      ? unlit
      : _track ??
            switch (style) {
              ButtonStyleId.win95 ||
              ButtonStyleId.neucomic ||
              ButtonStyleId.neubrutalism => p.card,
              ButtonStyleId.minimalism => p.input,
              ButtonStyleId.arcane => p.accent,
              ButtonStyleId.shadcn || ButtonStyleId.studio => barTrack,
              _ => p.muted,
            };

  /// Win95 shows a share as a pie, with its figure below.
  PixelPie pie(ArcaneCircularProgress w) => PixelPie(
    width: w.size.round(),
    amount: w.amount,
    ink: ink,
    rest: p.input,
    line: edges.dark,
  );

  /// Distance from the edge of a Neon dial to its segments.
  static const double dialInset = 4;

  /// Share of a tick that a finished block fills in Minimalism.
  static const double block = .72;

  /// Ticks around the dial, about one every 7px and always a multiple of 4 so
  /// the quarters fall on one. Minimalism stops at 120.
  int ringTicks(ArcaneCircularProgress w) {
    final int quarter = math.max(3, (math.pi * w.size / 28).round());
    return 4 * (minimal ? math.min(quarter, 30) : quarter);
  }

  double get percentSize => switch (style) {
    ButtonStyleId.ascii => 16,
    ButtonStyleId.minimalism => 20,
    ButtonStyleId.win95 => 14,
    ButtonStyleId.neon => 15,
    ButtonStyleId.shadcn => 16,
    ButtonStyleId.neucomic => 18,
    ButtonStyleId.neubrutalism => _ringType(18, .35, _ring?.percentage),
    ButtonStyleId.knowledgeBase => 18,
    ButtonStyleId.arcane => theme.bodySize + 2,
    ButtonStyleId.studio => theme.bodySize + 1,
  };
  double get labelSize => switch (style) {
    ButtonStyleId.ascii => 16,
    ButtonStyleId.minimalism => 12,
    ButtonStyleId.win95 => 14,
    ButtonStyleId.neon => 11,
    ButtonStyleId.shadcn => 12,
    ButtonStyleId.neucomic => 12,
    ButtonStyleId.neubrutalism => _ringType(12, .3, _ring?.label),
    ButtonStyleId.knowledgeBase => 14,
    ButtonStyleId.arcane => controls.fontSize,
    ButtonStyleId.studio => denseNote,
  };
  double get percentHeight => switch (style) {
    ButtonStyleId.neon => 1.2,
    ButtonStyleId.minimalism => 1.2,
    ButtonStyleId.shadcn => 1.2,
    ButtonStyleId.win95 => 16 / 14,
    ButtonStyleId.neubrutalism => 1.2,
    ButtonStyleId.neucomic => 1.2,
    ButtonStyleId.knowledgeBase => 1.2,
    ButtonStyleId.arcane => 1.2,
    ButtonStyleId.studio => 1.2,
    _ => line,
  };
  double get labelHeight => switch (style) {
    ButtonStyleId.neon => 1.3,
    ButtonStyleId.minimalism => 1.4,
    ButtonStyleId.shadcn => 16 / 12,
    ButtonStyleId.win95 => 16 / 14,
    ButtonStyleId.neubrutalism => 1.2,
    ButtonStyleId.neucomic => 1.2,
    ButtonStyleId.knowledgeBase => 1.3,
    ButtonStyleId.arcane => 1.3,
    ButtonStyleId.studio => 1.3,
    _ => line,
  };

  /// Diameter of the spinner. The hourglass is a 26px drawing that only grows
  /// by whole multiples.
  double get spinnerSize => classic
      ? 26.0 * glasses
      : _diameter ??
            (comic
                ? 28
                : studio
                ? 16
                : 24);
  int get glasses => math.max(1, ((_diameter ?? 24) / 26 + .25).floor());

  int get spinnerInk =>
      _ink ??
      (ascii || minimal
          ? p.foreground
          : neon
          ? p.glow
          : ink);
  int get spinnerBase => switch (style) {
    ButtonStyleId.ascii => edge,
    ButtonStyleId.minimalism => edge,
    ButtonStyleId.win95 => edge,
    ButtonStyleId.neon => _ink ?? p.glow,
    ButtonStyleId.shadcn => Color(spinnerInk).withAlpha(56).value,
    ButtonStyleId.neucomic => edge,
    ButtonStyleId.neubrutalism => edge,
    ButtonStyleId.knowledgeBase => p.border,
    ButtonStyleId.arcane => p.accent,
    ButtonStyleId.studio => p.accentHover,
  };
  double get spinnerStroke => switch (style) {
    ButtonStyleId.ascii => 3,
    ButtonStyleId.minimalism => 3,
    ButtonStyleId.win95 => 3,
    ButtonStyleId.neon => 6,
    ButtonStyleId.shadcn => math.max(1.5, spinnerSize / 10),
    ButtonStyleId.neucomic => 1.5,
    ButtonStyleId.neubrutalism => 3,
    ButtonStyleId.knowledgeBase => 2,
    ButtonStyleId.arcane => 3,
    ButtonStyleId.studio => 2,
  };
  String get glyphs => ascii ? '⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏' : '+x:=';
  int get interval => switch (style) {
    ButtonStyleId.ascii => 1000,
    ButtonStyleId.minimalism => 800,
    ButtonStyleId.win95 => hourglassEnds.last,
    ButtonStyleId.neubrutalism => 1000,
    ButtonStyleId.neon => 960,
    ButtonStyleId.knowledgeBase => 1200,
    ButtonStyleId.arcane => 960,
    _ => 750,
  };

  _RailMetrics get _rail => switch (style) {
    ButtonStyleId.ascii => (
      height: 44,
      track: 16,
      trackStroke: 0,
      thumb: 22.4,
      thumbHeight: 40,
      thumbStroke: 0,
    ),
    ButtonStyleId.minimalism => (
      height: 28,
      track: 9,
      trackStroke: 0,
      thumb: 8,
      thumbHeight: 22,
      thumbStroke: 0,
    ),
    ButtonStyleId.win95 => (
      height: 36,
      track: 8,
      trackStroke: 0,
      thumb: 13,
      thumbHeight: 25,
      thumbStroke: 0,
    ),
    ButtonStyleId.neon => (
      height: 36,
      track: 12,
      trackStroke: 1,
      thumb: 14,
      thumbHeight: 28,
      thumbStroke: 1,
    ),
    ButtonStyleId.shadcn => (
      height: 24,
      track: 6,
      trackStroke: 0,
      thumb: 16,
      thumbHeight: 16,
      thumbStroke: 1,
    ),
    ButtonStyleId.neucomic => (
      height: 40,
      track: 10,
      trackStroke: 2,
      thumb: 28,
      thumbHeight: 28,
      thumbStroke: 1.5,
    ),
    ButtonStyleId.neubrutalism => (
      height: 44,
      track: 16,
      trackStroke: 3,
      thumb: 28,
      thumbHeight: 28,
      thumbStroke: 3,
    ),
    ButtonStyleId.knowledgeBase => (
      height: 36,
      track: 6,
      trackStroke: 1,
      thumb: 14,
      thumbHeight: 24,
      thumbStroke: 1,
    ),
    ButtonStyleId.arcane => (
      height: 32,
      track: 8,
      trackStroke: 0,
      thumb: 20,
      thumbHeight: 24,
      thumbStroke: 2,
    ),
    ButtonStyleId.studio => (
      height: controls.heightMd,
      track: 4,
      trackStroke: 0,
      thumb: 14,
      thumbHeight: 14,
      thumbStroke: 0,
    ),
  };

  /// The bracketed thumb keeps its drawn size.
  double _grip(double value) => ascii
      ? value
      : minimal
      ? value + size.index * 2 - 2
      : switch (size) {
          ComponentSize.sm => value - (shadcn || studio ? 2 : 4),
          ComponentSize.md => value,
          ComponentSize.lg => value + (studio ? 2 : 4),
        };

  double get sliderHeight => studio
      ? size.buttonSize.pick(
          controls.heightSm,
          controls.heightMd,
          controls.heightLg,
        )
      : size == ComponentSize.lg
      ? math.max(44, _rail.height)
      : _rail.height;

  /// Half of the three cells of a character grip, or the whole pixels left
  /// of a drawn one.
  double get sliderInset => ascii
      ? 1.5 * cell
      : classic
      ? (thumbWidth / 2).floorToDouble()
      : 0;

  /// Advance of one character of the meters.
  double get cell => textSize * Skin.cellWidth;
  double get trackHeight {
    if (ascii) return textSize;
    final track = _rail.track;
    return switch (size) {
      ComponentSize.sm => track - 2,
      ComponentSize.md => track,
      ComponentSize.lg => track + (shadcn || studio ? 2 : 4),
    };
  }

  double get trackStroke => _rail.trackStroke;
  double get thumbWidth => _grip(_rail.thumb);
  double get thumbHeight => _grip(_rail.thumbHeight);
  double get thumbStroke => _rail.thumbStroke;

  /// The groove of a plain Win95 trackbar stays empty. A range fills its part
  /// of it, and so does a slider that carries a status.
  bool filled(ArcaneSlider slider) =>
      !classic || slider.isRange || slider.variant != SliderVariant.primary;

  /// The Win95 grip: a raised slab that comes to a point over its tick.
  List<PixelRun> get grip {
    final ClassicEdges e = edges;
    final int width = thumbWidth.toInt(), height = thumbHeight.toInt();
    final int slab = height - width ~/ 2 - 1;
    return <PixelRun>[
      for (int y = 0; y < height; y++)
        ..._gripRow(e, width, y, math.max(0, y - slab)),
    ];
  }

  Iterable<PixelRun> _gripRow(
    ClassicEdges e,
    int width,
    int y,
    int inset,
  ) sync* {
    final int left = inset, right = width - 1 - inset;
    final int inner = right - left - 3;
    if (y == 0) {
      yield (x: 0, y: 0, width: right, color: e.highlight);
    } else {
      if (left < right) yield (x: left, y: y, width: 1, color: e.highlight);
      if (inner >= 0) {
        yield (x: left + 1, y: y, width: 1, color: e.light);
        if (inner > 0) {
          yield (
            x: left + 2,
            y: y,
            width: inner,
            color: y == 1 ? e.light : p.card,
          );
        }
      }
      if (right - left > 1) {
        yield (x: right - 1, y: y, width: 1, color: e.shade);
      }
    }
    yield (x: right, y: y, width: 1, color: e.dark);
  }

  int get thumbFill => switch (style) {
    ButtonStyleId.ascii => p.background,
    ButtonStyleId.minimalism => ink,
    ButtonStyleId.win95 => p.card,
    ButtonStyleId.neon => dark ? p.accent : p.popover,
    ButtonStyleId.shadcn => p.background,
    ButtonStyleId.neucomic => p.accent,
    ButtonStyleId.neubrutalism => p.card,
    ButtonStyleId.knowledgeBase => ink,
    ButtonStyleId.arcane => ink,
    ButtonStyleId.studio => ink,
  };

  /// The pixel grip on the thumb.
  int get gripInk => Skin.readable(p.primaryForeground, thumbFill);
  double get trackRadius =>
      math.min(cornerXs, trackHeight / (studio ? 2 : PixelArt.edge.rows));
  int get sliderFrame => switch (style) {
    ButtonStyleId.arcane => p.card,
    ButtonStyleId.minimalism => ink,
    ButtonStyleId.shadcn => ink,
    ButtonStyleId.knowledgeBase => ink,
    ButtonStyleId.studio => ink,
    ButtonStyleId.neon => p.controlLine,
    _ => p.border,
  };

  /// Lit line across the cap of a Neon fader.
  int get thumbMark => Skin.visible(p, _tone ?? p.ring, [thumbFill]);
  int get sliderFill => ink;
  int get sliderTrack => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => p.input,
    ButtonStyleId.win95 => p.card,
    ButtonStyleId.neon => barTrack,
    ButtonStyleId.shadcn => p.accentHover,
    ButtonStyleId.neucomic => p.card,
    ButtonStyleId.neubrutalism => p.card,
    ButtonStyleId.knowledgeBase => p.muted,
    ButtonStyleId.arcane => p.accent,
    ButtonStyleId.studio => p.accentHover,
  };
  int get focus => switch (style) {
    ButtonStyleId.ascii => p.secondaryForeground,
    ButtonStyleId.win95 => p.foreground,
    _ => p.ring,
  };
  int get asciiRule =>
      PaletteGenerator.blendColors(p.primary, p.background, .56);
  double get focusInset => switch (style) {
    ButtonStyleId.win95 => -3,
    ButtonStyleId.neon => 2,
    ButtonStyleId.neubrutalism => 2,
    ButtonStyleId.knowledgeBase => 2,
    ButtonStyleId.arcane => 1,
    ButtonStyleId.studio => 2,
    _ => 3,
  };
  double get sliderGap => simple || brutal
      ? 8
      : classic || studio
      ? 4
      : 12;

  /// Intervals of the scale drawn along a ruled track. A slider without steps
  /// of its own is graduated in tenths.
  int scale(ArcaneSlider slider) {
    final int divisions = marks(slider);
    return divisions > 0 && divisions <= 50 ? divisions : 10;
  }

  /// Marks under the track, or none when they would run together. The Win95
  /// trackbar always stands on its ticks.
  int marks(ArcaneSlider slider) {
    final divisions = slider.divisions;
    if (classic) {
      return divisions == null || divisions > 25 ? 10 : divisions;
    }
    return slider.showSteps && divisions != null && divisions <= 100
        ? divisions
        : 0;
  }

  (double, FontWeight) get _labelType => switch (style) {
    ButtonStyleId.minimalism => (12, FontWeight.w400),
    ButtonStyleId.shadcn => (14, FontWeight.w500),
    ButtonStyleId.neucomic => (15, FontWeight.w700),
    ButtonStyleId.neubrutalism => (14, FontWeight.w700),
    ButtonStyleId.knowledgeBase => (15, FontWeight.w600),
    ButtonStyleId.win95 => (14, FontWeight.w400),
    ButtonStyleId.arcane => (controls.fontSize, FontWeight.w600),
    ButtonStyleId.studio => (denseText, FontWeight.w400),
    ButtonStyleId.neon => (14, FontWeight.w600),
    _ => (16, FontWeight.w400),
  };

  (double, FontWeight, int) get _valueType => switch (style) {
    ButtonStyleId.ascii => (16, FontWeight.w400, ink),
    ButtonStyleId.minimalism => (13, FontWeight.w400, p.foreground),
    ButtonStyleId.win95 => (14, FontWeight.w400, p.foreground),
    ButtonStyleId.neon => (
      13,
      FontWeight.w700,
      _tone == null ? p.glow : Skin.legible(p, _tone, 0),
    ),
    ButtonStyleId.shadcn => (14, FontWeight.w500, p.mutedForeground),
    ButtonStyleId.neucomic => (15, FontWeight.w700, p.foreground),
    ButtonStyleId.neubrutalism => (14, FontWeight.w700, p.foreground),
    ButtonStyleId.knowledgeBase => (15, FontWeight.w400, p.mutedForeground),
    ButtonStyleId.arcane => (
      controls.fontSize,
      FontWeight.w500,
      p.mutedForeground,
    ),
    ButtonStyleId.studio => (denseNote, FontWeight.w400, p.foreground),
  };

  Widget sliderLayout(ArcaneSlider s) {
    final value = s.showValue
        ? s.isRange
              ? '${s.format(s.effectiveMin)} – ${s.format(s.effectiveMax)}'
              : s.format(s.effectiveValue)
        : s.showBounds && s.label == null
        ? '${s.format(s.min)} – ${s.format(s.max)}'
        : null;
    final (labelText, labelWeight) = _labelType;
    final (valueText, valueWeight, valueInk) = _valueType;
    final bool locked =
        (neon || ascii) &&
        (s.disabled ||
            (s.isRange ? s.onRangeChanged == null : s.onChanged == null));
    return Collection(
      gap: sliderGap,
      children: [
        if (s.label != null || value != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (s.label != null)
                Flexible(
                  child: Collection(
                    children: [
                      Text(
                        s.label!,
                        style: TextStyle(
                          fontSize: labelText,
                          fontFamily: font,
                          height: s.labelHeight ?? line,
                          letterSpacing: 0,
                          fontWeight: labelWeight,
                          color: Color(
                            locked ? p.mutedForeground : p.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (value != null)
                Text(
                  value,
                  ownDirection: true,
                  style: TextStyle(
                    fontSize: valueText,
                    fontFamily: valueFont,
                    height: s.labelHeight ?? line,
                    fontWeight: valueWeight,
                    tabularFigures: minimal ? true : null,
                    color: Color(locked ? p.mutedForeground : valueInk),
                  ),
                ),
            ],
          ),
        SliderTrack(s),
      ],
    );
  }
}

/// A progress bar drawn with [face]. Indeterminate bars keep the renderer's
/// own motion in the colors and height of the face.
class MeterBar extends ProgressBar {
  final MeterFace face;
  final bool showValue;
  MeterBar(
    this.face, {
    required this.showValue,
    required super.value,
    required super.label,
    super.indeterminate,
  }) : super(
         indicatorColor: face.ink,
         trackColor: face.barTrack,
         height: face.barHeight,
       );

  /// The family version of a plain [bar], or null when it is drawn as it is.
  static MeterBar? of(ArcaneTheme theme, ProgressBar bar) {
    if (bar is MeterBar) return null;
    final face = MeterFace.bar(theme, bar);
    return face == null || bar is ChartBar && !face.minimal && !face.arcane
        ? null
        : MeterBar(
            face,
            showValue: false,
            value: bar.value,
            label: bar.label,
            indeterminate: bar.indeterminate,
          );
  }

  String get percentage => '${(value * 100).round()}%';
}

// The Win95 hourglass uses 26 logical pixels at every density. Its spinning
// frames are drawn differently at 2x and 3x, so scaling the 1x strip won't do.
const hourglassEnds = [
  350,
  700,
  1100,
  1450,
  1800,
  2150,
  2450,
  2800,
  3150,
  3500,
  3850,
  4300,
  4400,
  4500,
  4650,
];

// Each strip packs the 15 composited frames of
// assets/loaders/apng/win98-hourglass_win98_{1,2,3}x.png left to right.
// A 2-bit palette preserves transparent, black and white pixels losslessly.
final Uint8List hourglassStrip = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAYYAAAAaAgMAAADOPRP6AAAADFBMVEUAAAAAAAD///8AAADF'
  'TF0nAAAAAXRSTlMAQObYZgAAAaNJREFUeNrVlktugzAQhrFUsu6iRSqncW7Aoo6U7LHkOQ2V'
  'kgWsgyXmlJ0ZHILVoLycRVlgf0o0v8fzIsv+3/MRkdL8zo35psUYoxNAZiKJvJI34p6WHQ46'
  'Aahj7MUxvRerNpJYORFCbGgpcUgBJei5RNkxqraVf7Ssr4ZBoHtUwsl+esAyKi9Lad0SgAD6'
  'GySUlz1fnOJIQ32Ug3ejF8M9sCCx6iT0xlCESEIByvEAWK/w/cOAAkhQgMjZQRdy49C3HIwd'
  'JxulHss/C5+jRxar3SgxFktRS2LJue4EO0I//fIGuH9niQOwxNrhjxSGHCXb6hRQ4sGwRI99'
  'Q/FwqJNL5AbIqkVEKoVR7+xn5PSNcOEK10B3w17UTbg1jpabh+4u8H9jn22w1xSLbduE2Mc5'
  '9zxQfVOeUkZt6iZkcJIeBQJ+EHOOqs1QXbRNqMNHrS7VPXlBPeNbqjt0kwVDfn48K+DhSisT'
  'IAkb7FZTTzxZ7S50onkPHhvy1xWgtZva+amzJx6sWe7OAynMp7SDNRqtp21yL6rzRDKv+cpR'
  'eumL53XPL0HRsIuuQptHAAAAAElFTkSuQmCC',
);
final Uint8List _hourglassStrip2x = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAwwAAAA0AgMAAABa0Fe1AAAADFBMVEUAAAAAAAD///8AAADF'
  'TF0nAAAAAXRSTlMAQObYZgAAAtpJREFUeNrtmrFu3DAMhiUg2jvE75OluwuYBqL9Bvt9pKG7'
  'CphPWVG2fKLPcntJ7koDFZDkGBsHfeBPSSSl1P/x8KEPn76dgsEcTVO3p2BojqZpuvU1oNGJ'
  'NNT6YRcQzsCgAQ4YALLSmhERp06kYYZDPwztCRia6ZBh7E6gpT4cask6+QzaulBfXLXt81Od'
  'nCfSMGM/1RdXM7r8VDBDM1msB0SDLgeEHmis3zAxI5qF8WyGPozoqgw9rgEhlyGGA2KWPGRR'
  'GcjhgD9zQOjRe3/9hg8Z6Msp+C9iiOHwBwZYAkIuA4XDqiVara5/Fi3BEhAkn3EqtPQ4404x'
  'Ujhc/bBlID8MS0CIZUjhsDJYi6FVJv4OBcMSELpHjy5/wz8ycMcwlj4uM75lUBYdQGhFMzRg'
  'C/9EBgQFePVDdNgQlh09nrKuRytBhoGRa2nDYNEPblmupDLoG4ZAnikZwC0phO69W09W0ZWl'
  '8cAn9deyMWuprTCYRAhKNsO3FNPw/TUzINBPYnj9ATbEkHpZ86GuTI7kGE1imDeEDUP8LzF0'
  'SjqDGaKWLrPmEwMxJS1p6N9pXWrFM5Qz5QwlnWyGpJg4767Qkk1aKlX23DDGe1+jyKUt72XD'
  'wKJdOEOxgs5rK4SkJbbqzpuKr243D3zi/2bDU5oCYoq6Lxn47ncWhjafNSxpyWwZKicuEUZx'
  'sisZ+GlQPIN6v8wn7Hz2Ji3xU7mUcozfN0hLlznTKRl4diSfIWecLBdlWepzZzrdm7/OJdeU'
  '+TMGVi0Qz6Dtr7kCw2ozrGrzFQ6nQk3d+FTZZ2ZIiT9jYNUz8QykJXtbr9xUMTczZQWUI4dX'
  '6pus8vlZg1eGy3oxryYLZzAXt1O/31T1RfdFUw6x00fZdFeEM6i9cNh2uST3FHnnkAdEdyaG'
  'Ya+dxbu+4rUEe21F3n2XztDst3cPb0GIuzrT3X8bRdqo3PA5vBUkbrx94HbWycZvloeQ+Twr'
  'yTgAAAAASUVORK5CYII=',
);
final Uint8List _hourglassStrip3x = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAABJIAAABOAgMAAAAGMNTLAAAADFBMVEUAAAAAAAD///8AAADF'
  'TF0nAAAAAXRSTlMAQObYZgAABK5JREFUeNrtnEtu2zAQhqUF997oPuoNFEBDoNpnEd6HWXTP'
  'AOIpy6fMx1imkhiJPSaCAnWmUfSV85OcB7vuOZ7jOT43TgdsR7KU5nbTfqIKqYd2WzZTpcSg'
  '3Y0GyPnGMSUWcTySmf2w3Y0gI0qJEsDc7pwZUUKUeg7Q7px/54yS0G6kj+D+IwWPZNaxRR6Y'
  'SwJoUhqEPKBLQo4kKYE+okuLmijqUs/XI7rE15kiJbYoLls3TMObmXkUKRlZyrxoX5Z0Lkws'
  'OHXqstGpH8rMvvjaKEw91zlSKpSsLGndKExs0SoTJiqUrCxp3ShMgzCrY4qUCa7sV/EI92H+'
  'myj7VZrdDSUrS+bvU6MsaZkJExVKVpa0bhOm3s66TJiIUPKylAlTfuxPAwZGlvRHJkxMrItc'
  'l+IR5hNZ/CZfMTP/NfV7VWa3pORl6RClVJiIUPKylHncZUre41JhIkLJy5JWGaW462TFnrQH'
  'RykRJic4vHoEtypU6tKPmH0LpShLK7RQYtx6XCpMNChFWdJtlKwuGaJnaxqUgixlumSfpm1g'
  'zoVe5FroklKJMDHrg976THmxorGm6vbbzXRt5hxszGQp21VepuR3lZAIEwlKPbx5m/a5pMzg'
  '248kQckIT3BBKCjZAKezTSmxxSNNAi8u+KmKJJ3IA6T3bmZCUAs+l1BKcS4lqSkKlMx65hW+'
  '0iWUUtSlZN0jQWkIlOq5tAZnRNY4le7OweyWiwy6E4Ti+Px7zNalNtP7P40Fj6t1CaPk90s6'
  'yyZQoNS/8CDI4zhNu5Sm6WTm5oelNM+0KHUjhPzcy0uUZE/JBiXdn4FSD/MMYI5xVsROeba3'
  'DOENXAGSFL5js0HExT36EU7JnVa4oyTHjhqlsAdylMYdSi5HtTiPg44cJRMVMMPMESnDdiBQ'
  '8nq1RF0C9fr6Kj7MyKO/NCjVr49SqmHSohRc6bwdQCnVjkmLUpBlt+qPpS7xqEu1yO8to42r'
  '7Y+YfW5fEZZ4f045XaCEbBhoUQrbRX9OmXFK2OaTGKWz6mjnTdve2/5rr0vYQWY7Ksq2E+Vv'
  'MTPxpU8diu0K9u6FySJFKGGHYnqUuiBM0n4DoYQFWOjOJRdeO8eXQHhdQoN1raH1BzErQ7U1'
  'JTTwS4+SmUvvW9jfUfqXzyUkiUCPks1UbimkNIcSdQlJSD1SLZyszdYlN/NzSW7pSIQSltyk'
  'R4m5kEhIbTsRyilhiXKClGyoNpZJIHUCWNHFfVD6tqoDX3Ijt5IbrJoCKeAhSIk7Sr5KAuBP'
  'RQkpBqNHyelSLAXEauGQwsJveK/S93GJkLWZLaLTty3AK802SqF6C6OEFKnSo+Q9Dm1HCXWV'
  'FwqeSVHqoKgqRboG0OL5C6+PFHK3F7k1VI8jReZK3NbMQ8grlLu6AwVtxKBFiS15tXtXtw2g'
  'TT20KPVcXumSQxvEKN0nEI67YrexCW02pEbJfGO/SQ5tXKVGqWhbxoUJkOsFqHTKYy3wuDDN'
  '1Cl1V2QJv5yB3lwScK1nVyJziZou/Z2vNVpiukSLUnFlEH71Evm5VEQC8Gu8yN4Jd+Eqs69e'
  'jPao4/q1eEcu2XvU0XDF4vyk1HBd5+kJ6TluMf4DncTudTU/fLkAAAAASUVORK5CYII=',
);

/// The strip whose pixels land on whole device pixels at [multiple] times 26.
Uint8List hourglassStripFor(double pixelRatio, {int multiple = 1}) {
  final int device = pixelRatio.ceil() * multiple;
  return device % 3 == 0
      ? _hourglassStrip3x
      : device.isEven
      ? _hourglassStrip2x
      : hourglassStrip;
}
