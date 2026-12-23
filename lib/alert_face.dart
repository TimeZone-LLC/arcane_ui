import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';

typedef _AlertMetrics = ({
  double x,
  double y,
  double gap,
  double titleGap,
  double titleSize,
  double titleHeight,
  int titleWeight,
  double tracking,
  double bodySize,
  double bodyHeight,
  double mark,
  double markTop,
  double markLine,
});

/// Panel, text and glyph metrics for every alert style.
class AlertFace extends Skin {
  final ArcaneAlert alert;

  /// Neon, Shadcn and Studio set the actions of a toast on one line with its
  /// message.
  final bool raisedLine;
  const AlertFace._(super.theme, this.alert, this.raisedLine);

  static AlertFace? resolve(ArcaneTheme theme, AlertBody body) =>
      Skin.covers(theme)
      ? AlertFace._(
          theme,
          body.alert,
          body.floating &&
              const {
                ButtonStyleId.neon,
                ButtonStyleId.shadcn,
                ButtonStyleId.studio,
              }.contains(theme.controls.buttonStyle),
        )
      : null;

  ThemePalette get p => palette;
  bool get accent => alert.variant == AlertStyle.accent;
  bool get outline => alert.variant == AlertStyle.outline;
  bool get solid => alert.variant == AlertStyle.solid;

  /// Win95 panels are raised from the page unless they are only outlined.
  bool get raised => classic && !outline;

  _AlertMetrics get _m => switch (style) {
    ButtonStyleId.ascii => (
      x: 25.6,
      y: 25.6,
      gap: 16,
      titleGap: 0,
      titleSize: 16,
      titleHeight: 1.6,
      titleWeight: 700,
      tracking: 0,
      bodySize: 16,
      bodyHeight: 1.6,
      mark: 16,
      markTop: 0,
      markLine: 1.6,
    ),
    ButtonStyleId.minimalism => (
      x: 12,
      y: 12,
      gap: 12,
      titleGap: 2,
      titleSize: 14,
      titleHeight: 20 / 14,
      titleWeight: 600,
      tracking: 0,
      bodySize: 14,
      bodyHeight: 20 / 14,
      mark: 16,
      markTop: 2,
      markLine: 1,
    ),
    ButtonStyleId.win95 => (
      x: 12,
      y: 12,
      gap: 12,
      titleGap: 0,
      titleSize: 14,
      titleHeight: 16 / 14,
      titleWeight: 700,
      tracking: 0,
      bodySize: 14,
      bodyHeight: 20 / 14,
      mark: 32,
      markTop: 0,
      markLine: 1,
    ),
    ButtonStyleId.neon => (
      x: 16,
      y: 14,
      gap: 12,
      titleGap: 2,
      titleSize: 15,
      titleHeight: 1.45,
      titleWeight: 600,
      tracking: 0,
      bodySize: 14,
      bodyHeight: 1.55,
      mark: 20,
      markTop: 1,
      markLine: 1,
    ),
    ButtonStyleId.shadcn => (
      x: 16,
      y: 12,
      gap: 12,
      titleGap: 2,
      titleSize: 14,
      titleHeight: 20 / 14,
      titleWeight: 500,
      tracking: -.14,
      bodySize: 14,
      bodyHeight: 20 / 14,
      mark: 16,
      markTop: 2,
      markLine: 1,
    ),
    ButtonStyleId.neucomic => (
      x: 16,
      y: 14,
      gap: 12,
      titleGap: 2,
      titleSize: 16,
      titleHeight: 1.35,
      titleWeight: 700,
      tracking: 0,
      bodySize: 15,
      bodyHeight: 1.5,
      mark: 36,
      markTop: 0,
      markLine: 1,
    ),
    ButtonStyleId.neubrutalism => (
      x: 18,
      y: 16,
      gap: 12,
      titleGap: 4,
      titleSize: 17,
      titleHeight: 1.2,
      titleWeight: 700,
      tracking: 0,
      bodySize: 15,
      bodyHeight: 1.5,
      mark: 32,
      markTop: 0,
      markLine: 1,
    ),
    ButtonStyleId.knowledgeBase => (
      x: 18,
      y: 14,
      gap: 12,
      titleGap: 2,
      titleSize: 17,
      titleHeight: 1.4,
      titleWeight: 600,
      tracking: 0,
      bodySize: 16,
      bodyHeight: 1.5,
      mark: 16,
      markTop: 4,
      markLine: 1,
    ),
    ButtonStyleId.arcane => (
      x: theme.gap,
      y: theme.gap * .875,
      gap: 12,
      titleGap: 2,
      titleSize: theme.bodySize,
      titleHeight: 1.4,
      titleWeight: 600,
      tracking: 0,
      bodySize: controls.fontSize,
      bodyHeight: 1.5,
      mark: 20,
      markTop: theme.bodySize * .7 - 10,
      markLine: 1,
    ),
    ButtonStyleId.studio => (
      x: denseInset,
      y: theme.gap,
      gap: theme.gap,
      titleGap: 2,
      titleSize: theme.bodySize,
      titleHeight: 1.4,
      titleWeight: 600,
      tracking: 0,
      bodySize: denseText,
      bodyHeight: 1.4,
      mark: 16,
      // In the middle of the first line.
      markTop: ((theme.bodySize * 1.4 - 16) / 2).roundToDouble(),
      markLine: 1,
    ),
  };

  double get x => _m.x;
  double get y => _m.y;
  double get gap => _m.gap;
  double get titleGap => _m.titleGap;

  /// Without a title the message of a Shadcn toast carries it alone.
  int get bodyWeight =>
      brutal || shadcn && raisedLine && alert.title == null ? 500 : 400;
  double get titleSize => _m.titleSize;
  double get titleHeight => _m.titleHeight;
  int get titleWeight => _m.titleWeight;
  double get tracking => _m.tracking;
  double get bodySize => _m.bodySize;
  double get bodyHeight => _m.bodyHeight;
  double get markSize => _m.mark;

  /// The mark is taller than the line of a small title.
  double get markTop => math.max(0, _m.markTop);
  double get markLineHeight => _m.markLine;

  int get tone => switch (alert.color) {
    ColorVariant.info => ascii ? p.primary : p.info,
    ColorVariant.success => p.success,
    ColorVariant.warning => p.warning,
    ColorVariant.destructive => p.destructive,
    ColorVariant.primary => studio ? p.ring : p.primary,
    ColorVariant.secondary => p.mutedForeground,
  };

  (int, int) get _solid => switch (alert.color) {
    ColorVariant.info =>
      ascii ? (p.primary, p.primaryForeground) : (p.info, p.infoForeground),
    ColorVariant.success => (p.success, p.successForeground),
    ColorVariant.warning => (p.warning, p.warningForeground),
    ColorVariant.destructive => (p.destructive, p.destructiveForeground),
    ColorVariant.primary => (p.primary, p.primaryForeground),
    ColorVariant.secondary => (p.secondary, p.secondaryForeground),
  };

  int get _tint => Color(tone).withAlpha(26).value;

  /// The container of a status: printed paper in a narration box.
  int get _paper => switch (alert.color) {
    ColorVariant.info => p.infoContainer,
    ColorVariant.success => p.successContainer,
    ColorVariant.warning => p.warningContainer,
    ColorVariant.destructive => p.destructiveContainer,
    ColorVariant.primary => p.primaryContainer,
    ColorVariant.secondary => p.secondaryContainer,
  };

  int get fill => solid
      ? _solid.$1
      : outline
      ? 0
      : raisedLine
      ? p.popover
      : !accent
      ? p.card
      : switch (style) {
          ButtonStyleId.ascii => p.card,
          ButtonStyleId.minimalism => _tint,
          ButtonStyleId.win95 => p.card,
          ButtonStyleId.neon => Skin.over(_tint, p.card),
          ButtonStyleId.shadcn => _tint,
          ButtonStyleId.neucomic => _paper,
          ButtonStyleId.neubrutalism => p.card,
          ButtonStyleId.knowledgeBase => p.card,
          ButtonStyleId.arcane => _tint,
          ButtonStyleId.studio => _paper,
        };

  int get border => switch (style) {
    ButtonStyleId.ascii => solid ? _solid.$2 : tone,
    ButtonStyleId.minimalism => tone,
    ButtonStyleId.win95 => tone,
    ButtonStyleId.neon => _plain ? p.controlLine : tone,
    ButtonStyleId.shadcn =>
      _plain
          ? p.border
          : accent
          ? PaletteGenerator.blendColors(tone, p.background, .35)
          : tone,
    ButtonStyleId.neucomic => outlineInk,
    ButtonStyleId.neubrutalism => solid ? keyInk(fill) : outlineInk,
    ButtonStyleId.knowledgeBase => _plain ? p.border : tone,
    ButtonStyleId.arcane => _plain ? outlineInk : tone,
    ButtonStyleId.studio => _plain ? outlineInk : tone,
  };
  bool get _plain => alert.variant == AlertStyle.subtle;

  /// The tone runs above and below the message. Only an outlined alert closes
  /// its sides.
  bool get ruled => minimal && !outline && !solid;

  double get stroke => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => accent ? 2 : 1,
    ButtonStyleId.win95 => outline ? 1 : 0,
    ButtonStyleId.neon => 1,
    ButtonStyleId.shadcn => 1,
    ButtonStyleId.neucomic => 3,
    ButtonStyleId.neubrutalism => 3,
    ButtonStyleId.knowledgeBase => 1,
    ButtonStyleId.arcane => math.max(1, theme.borderWidth),
    ButtonStyleId.studio => math.max(1, theme.borderWidth),
  };

  /// Width of the column a marginal note keeps for its mark.
  double get margin => book ? 44 : 0;
  int get marginFill => solid || outline ? 0 : Skin.over(_tint, p.card);
  int get marginRule =>
      solid ? PaletteGenerator.blendColors(_solid.$2, _solid.$1, .45) : border;

  double get shadow => brutal && !outline ? 5 : 0;

  double get radius => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => 0,
    ButtonStyleId.neon => 4,
    ButtonStyleId.shadcn => cornerMd,
    ButtonStyleId.neucomic => 0,
    ButtonStyleId.neubrutalism => 0,
    ButtonStyleId.knowledgeBase => 0,
    ButtonStyleId.arcane => cornerMd,
    ButtonStyleId.studio => cornerMd,
  };

  int get titleInk => solid
      ? _solid.$2
      : switch (style) {
          ButtonStyleId.ascii => Skin.legible(p, tone, fill),
          ButtonStyleId.minimalism => p.cardForeground,
          ButtonStyleId.win95 => p.foreground,
          ButtonStyleId.neon => p.foreground,
          ButtonStyleId.shadcn => p.cardForeground,
          ButtonStyleId.neucomic => p.foreground,
          ButtonStyleId.neubrutalism => p.foreground,
          ButtonStyleId.knowledgeBase => p.cardForeground,
          ButtonStyleId.arcane => p.cardForeground,
          ButtonStyleId.studio => p.cardForeground,
        };

  int get bodyInk => solid
      ? _solid.$2
      : switch (style) {
          ButtonStyleId.ascii => p.foreground,
          ButtonStyleId.minimalism => Skin.legible(p, p.mutedForeground, fill),
          ButtonStyleId.win95 => p.foreground,
          ButtonStyleId.neon =>
            alert.title == null
                ? p.foreground
                : Skin.legible(p, p.mutedForeground, fill),
          ButtonStyleId.shadcn =>
            raisedLine && alert.title == null
                ? p.popoverForeground
                : Skin.legible(p, p.mutedForeground, fill),
          ButtonStyleId.neucomic => p.foreground,
          ButtonStyleId.neubrutalism => p.foreground,
          ButtonStyleId.knowledgeBase => p.cardForeground,
          ButtonStyleId.arcane => Skin.legible(p, p.mutedForeground, fill),
          ButtonStyleId.studio =>
            alert.title == null
                ? p.cardForeground
                : Skin.legible(p, p.mutedForeground, fill),
        };

  /// Fill of the burst or tile behind the glyph in the print families.
  int get markFill => solid ? p.card : tone;
  int get markInk {
    if (bold) return Skin.readable(0xff171717, markFill);
    if (solid) return _solid.$2;
    return neon ? Skin.legible(p, tone, fill) : tone;
  }

  /// Shadcn and Studio line the actions up with the text beside the glyph.
  double get actionInset =>
      (shadcn || studio) && alert.mark != null ? markSize + gap : 0;
  String get font => fonts.sans;
  String get titleFont => bold ? fonts.controlOrSans : font;

  String? get symbol {
    if (alert.icon != null || !ascii && !comic) return null;
    if (ascii) {
      return switch (alert.color) {
        ColorVariant.success => '[√]',
        ColorVariant.destructive => '[×]',
        ColorVariant.warning => '[!]',
        _ => '[i]',
      };
    }
    return switch (alert.color) {
      ColorVariant.success => '✓',
      ColorVariant.destructive => 'X',
      ColorVariant.warning => '!',
      _ => 'ℹ\uFE0E',
    };
  }

  Widget get glyph {
    return alert.mark!.sized(
      simple || book || ascii || studio
          ? IconSize.sm
          : bold || neon || arcane
          ? IconSize.md
          : IconSize.xl,
    );
  }
}
