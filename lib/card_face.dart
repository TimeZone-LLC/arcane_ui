import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';

export 'package:arcane_ui/src/skin.dart';

/// Surface metrics for cards and other panels. The colors, outline and
/// corners a [card] sets itself replace that part of the face.
class CardFace extends Skin {
  final Card? card;
  const CardFace(super.theme, {this.card});

  static CardFace? resolve(ArcaneTheme theme, Card card) =>
      Skin.covers(theme) ? CardFace(theme, card: card) : null;

  ThemePalette get colors => palette;

  /// A flat Neon card is a fill, and an outlined one is a line.
  bool get _filled => neon && card?.variant == CardVariant.flat;
  bool get _bordered =>
      card == null ||
      card!.border &&
          card!.variant != CardVariant.ghost &&
          !(_filled && card!.borderColor == null);
  bool get _lifted => card?.castsShadow ?? true;

  /// Ascii draws its outline from box characters. A flat card is a tinted
  /// block instead, unless it names a line of its own.
  bool get framed =>
      ascii && _bordered && (!_tinted || card?.borderColor != null);

  bool get _tinted => ascii && card?.variant == CardVariant.flat;

  /// Win95 draws its outline as a two-step bevel, or as the groove of a group
  /// box where the card lies flat.
  bool get raised =>
      classic && _bordered && _lifted && card?.variant != CardVariant.outlined;
  bool get etched => classic && _bordered && !raised;

  /// A flat Shadcn card is a quiet fill without an outline.
  bool get _quiet => shadcn && card?.variant == CardVariant.flat;

  int get background {
    final custom = card?.backgroundColor;
    if (custom != null) return custom.value;
    if (_quiet) return colors.muted;
    return switch (card?.variant) {
      CardVariant.ghost => 0,
      CardVariant.outlined => colors.background,
      _ when _tinted => colors.primaryContainer,
      CardVariant.flat when comic || arcane || studio => colors.muted,
      CardVariant.flat when neon => colors.secondary,
      _ => colors.card,
    };
  }

  /// Fill under the pointer of a card that can be pressed.
  int get hoverBackground => classic && background >>> 24 == 0xff
      ? PaletteGenerator.blendColors(0xffffffff, background, dark ? .07 : .3)
      : studio && card?.backgroundColor == null
      ? colors.cardHover
      : background;

  /// Text color that reads on [background].
  int get ink => Skin.readable(
    colors.cardForeground,
    Skin.over(background, colors.background),
  );

  int get edge =>
      card?.borderColor?.value ?? (_quiet ? background : outlineInk);

  /// A panel hangs from an ink rule and closes with a hairline. A color or a
  /// corner of its own asks for the whole outline.
  bool get ruled =>
      minimal &&
      _bordered &&
      radius == 0 &&
      card?.borderColor == null &&
      card?.variant != CardVariant.outlined;
  int get head => colors.foreground;
  int get foot => colors.border;

  double get padding => switch (style) {
    ButtonStyleId.ascii => 25.6,
    ButtonStyleId.minimalism => 24,
    ButtonStyleId.win95 => 12,
    ButtonStyleId.neon => 20,
    ButtonStyleId.shadcn => 24,
    ButtonStyleId.neucomic => 24,
    ButtonStyleId.neubrutalism => 32,
    ButtonStyleId.knowledgeBase => 24,
    ButtonStyleId.arcane => theme.gap * 1.375,
    ButtonStyleId.studio => denseInset,
  };

  double get border {
    if (!_bordered) return 0;
    return switch (style) {
      ButtonStyleId.ascii => 0,
      ButtonStyleId.minimalism => 1,
      ButtonStyleId.win95 => card?.borderColor == null ? 0 : 1,
      ButtonStyleId.neon => 1,
      ButtonStyleId.shadcn => 1,
      ButtonStyleId.neucomic => card?.variant == CardVariant.flat ? 2 : 3,
      ButtonStyleId.neubrutalism => 3,
      ButtonStyleId.knowledgeBase => 1,
      ButtonStyleId.arcane => theme.borderWidth,
      ButtonStyleId.studio => math.max(1, theme.borderWidth),
    };
  }

  double get radius =>
      card?.borderRadius ??
      switch (style) {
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

  List<BoxShadow> get shadows {
    if (!_lifted) return const [];
    switch (style) {
      case ButtonStyleId.arcane:
        return _bordered ? lift(edge: edge) : const [];
      case ButtonStyleId.neubrutalism:
        if (!_bordered) return const [];
        return [BoxShadow(color: Color(outlineInk), offsetX: 5, offsetY: 5)];
      case ButtonStyleId.shadcn:
        return const [
          BoxShadow(color: Color(0x0d000000), offsetY: 1, blurRadius: 2),
        ];
      case ButtonStyleId.ascii:
      case ButtonStyleId.minimalism:
      case ButtonStyleId.win95:
      case ButtonStyleId.neon:
      case ButtonStyleId.neucomic:
      case ButtonStyleId.studio:
        return const [];
      case ButtonStyleId.knowledgeBase:
        return card == null || !_bordered ? const [] : stack(3);
    }
  }

  /// The edge of a second index card under this one.
  List<BoxShadow> stack(double offset) => [
    BoxShadow(color: Color(colors.muted), offsetX: offset, offsetY: offset),
    BoxShadow(
      color: Color(edge),
      offsetX: offset,
      offsetY: offset,
      spreadRadius: 1,
    ),
  ];

  Widget content(Card card) {
    if (card.child case final child?) return _text(child);
    final items = card.children ?? const <Widget>[];
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: !card.fillWidth && items.every((item) => item is Text)
          ? CrossAxisAlignment.start
          : CrossAxisAlignment.stretch,
      children: items.map(_text).toList(),
    );
  }

  Widget _text(Widget item) {
    if (shadcn && item is Align && item.child is Text) {
      return Align(
        key: item.key,
        alignment: item.alignment,
        child: _text(item.child),
      );
    }
    if (item is! Text ||
        item.style != null ||
        item.family != null ||
        item.letterSpacing != null ||
        item.maxLines != null ||
        item.decoration != null ||
        item.transform != null ||
        item.muted ||
        item.overflow != null ||
        !item.selectable ||
        item.fontStyle != null ||
        item.whiteSpace != null) {
      return item;
    }
    // Plain card labels inherit the card's foreground. Explicit text
    // colors and the typography components keep their own roles.
    if (shadcn &&
        item.role == TextRole.inline &&
        !item.heading &&
        item.color == null &&
        item.size == null) {
      return Text(
        item.data,
        key: item.key,
        weight: item.weight,
        textAlign: item.textAlign,
        softWrap: item.softWrap,
        lineHeight: item.lineHeight,
        style: TextStyle(
          color: Color(colors.cardForeground),
          height: item.lineHeight?.scale ?? 1.6,
        ),
      );
    }
    // Component typography uses the stylesheet's own baseline, independent of
    // the surrounding document's paragraph scale.
    final font = fonts.sans;
    if (item.role == TextRole.minorHeading &&
        item.size == FontSize.xl &&
        item.weight == FontWeight.w600 &&
        item.lineHeight == LineHeight.snug) {
      return Text.heading3(
        item.data,
        key: item.key,
        color: item.color,
        textAlign: item.textAlign,
        softWrap: item.softWrap,
        style: TextStyle(
          fontSize: comic
              ? 24
              : studio
              ? theme.bodySize + 1
              : 20,
          fontFamily: comic
              ? fonts.headingOrSans
              : brutal
              ? fonts.controlOrSans
              : font,
          fontWeight: comic ? FontWeight.normal : null,
          letterSpacing: switch (style) {
            ButtonStyleId.minimalism => -.6,
            ButtonStyleId.shadcn => -.5,
            ButtonStyleId.neucomic => .4,
            ButtonStyleId.neubrutalism => -.4,
            _ => 0,
          },
        ),
      );
    }
    if (item.role == TextRole.paragraph &&
        item.size == FontSize.base &&
        item.lineHeight == LineHeight.relaxed &&
        item.weight == null) {
      return Text.body(
        item.data,
        key: item.key,
        color: item.color,
        textAlign: item.textAlign,
        softWrap: item.softWrap,
        style: TextStyle(
          fontSize: studio ? theme.bodySize : 16,
          fontFamily: font,
          color: item.color == TextColor.muted
              ? Color(classic ? colors.foreground : colors.mutedForeground)
              : null,
        ),
      );
    }
    return item;
  }
}

/// The icon of an empty state in a frame of characters under a few stars.
Widget _asciiVignette(CardFace face, ArcaneGlyph? icon, double factor) {
  final Color line = Color(face.colors.primary);
  return Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.center,
    children: [
      Text(
        '✧ · ⋆',
        excludeSemantics: true,
        style: TextStyle(
          fontFamily: face.fonts.mono,
          fontSize: 16 * factor,
          height: 1,
          color: Color(face.colors.warning),
        ),
      ),
      AsciiFrame(
        cornerColor: line,
        horizontalPadding: 32 * factor,
        verticalPadding: 22 * factor,
        child: SizedBox(
          width: 24,
          height: 24,
          child: icon == null
              ? null
              : Center(
                  child: Icon.catalogue(
                    ({size = IconSize.md}) => icon.sized(size),
                    size: IconSize.lg,
                    tint: line,
                  ),
                ),
        ),
      ),
    ],
  );
}

typedef _EmptyMetrics = ({
  double inset,
  double gap,
  double heading,
  FontWeight weight,
  double tracking,
  double leading,
  double descriptionGap,
  double description,
  double descriptionLeading,
  double actionGap,
  double actionSpacing,
});

Widget? themedEmptyState(ArcaneEmptyState state, ArcaneTheme theme) {
  if (!Skin.covers(theme)) return null;
  final face = CardFace(theme);
  final palette = face.colors;
  final compact = state.variant == EmptyStateStyle.compact;
  final factor = switch (state.size) {
    EmptyStateSize.sm => .75,
    EmptyStateSize.md => 1.0,
    EmptyStateSize.lg => 1.25,
  };
  final _EmptyMetrics m = switch (face.style) {
    ButtonStyleId.ascii => (
      inset: 24,
      gap: 8,
      heading: 18.72,
      weight: FontWeight.bold,
      tracking: 0,
      leading: 1.6,
      descriptionGap: 0,
      description: 16,
      descriptionLeading: 1.6,
      actionGap: 12,
      actionSpacing: 8,
    ),
    ButtonStyleId.minimalism => (
      inset: 24,
      gap: 12,
      heading: 18,
      weight: FontWeight.w600,
      tracking: 0,
      leading: 1.6,
      descriptionGap: 12,
      description: 16,
      descriptionLeading: 1.6,
      actionGap: 20,
      actionSpacing: 8,
    ),
    ButtonStyleId.win95 => (
      inset: 24,
      gap: 8,
      heading: 14,
      weight: FontWeight.bold,
      tracking: 0,
      leading: 20 / 14,
      descriptionGap: 4,
      description: 14,
      descriptionLeading: 20 / 14,
      actionGap: 16,
      actionSpacing: 6,
    ),
    ButtonStyleId.neon => (
      inset: 32,
      gap: 0,
      heading: 18.72,
      weight: FontWeight.bold,
      tracking: 0,
      leading: 1.6,
      descriptionGap: 0,
      description: 16,
      descriptionLeading: 1.6,
      actionGap: 16,
      actionSpacing: 8,
    ),
    ButtonStyleId.shadcn => (
      inset: 24,
      gap: 16,
      heading: 18,
      weight: FontWeight.w600,
      tracking: -.45,
      leading: 1.5,
      descriptionGap: 4,
      description: 14,
      descriptionLeading: 1.55,
      actionGap: 20,
      actionSpacing: 8,
    ),
    ButtonStyleId.neucomic => (
      inset: 32,
      gap: 16,
      heading: 26,
      weight: FontWeight.normal,
      tracking: .4,
      leading: 1.2,
      descriptionGap: 6,
      description: 15,
      descriptionLeading: 1.5,
      actionGap: 24,
      actionSpacing: 12,
    ),
    ButtonStyleId.neubrutalism => (
      inset: 32,
      gap: 16,
      heading: 20,
      weight: FontWeight.w900,
      tracking: -.2,
      leading: 1.15,
      descriptionGap: 8,
      description: 14,
      descriptionLeading: 1.5,
      actionGap: 28,
      actionSpacing: 12,
    ),
    ButtonStyleId.knowledgeBase => (
      inset: 28,
      gap: 12,
      heading: 21,
      weight: FontWeight.w600,
      tracking: 0,
      leading: 1.35,
      descriptionGap: 6,
      description: 16,
      descriptionLeading: 1.55,
      actionGap: 20,
      actionSpacing: 10,
    ),
    ButtonStyleId.arcane => (
      inset: theme.gap * 1.75,
      gap: 12,
      heading: theme.bodySize + 4,
      weight: FontWeight.w600,
      tracking: -.3,
      leading: 1.35,
      descriptionGap: 6,
      description: theme.bodySize,
      descriptionLeading: 1.55,
      actionGap: 20,
      actionSpacing: 10,
    ),
    ButtonStyleId.studio => (
      inset: theme.gap * 2,
      gap: theme.gap,
      heading: theme.bodySize + 1,
      weight: FontWeight.w600,
      tracking: 0,
      leading: 1.4,
      descriptionGap: 2,
      description: face.denseNote,
      descriptionLeading: 1.4,
      actionGap: theme.gap * 1.5,
      actionSpacing: 6,
    ),
  };
  final inset = compact ? 0.0 : m.inset * factor;
  // Dense type has one size. Only the room around it follows the variant.
  final double type = face.studio ? 1 : factor;
  final actions = [?state.action, ?state.secondaryAction];
  // Keep both vertical gaps on the action row so a native renderer can
  // count the button's transparent tap area towards the same space.
  final padding = EdgeInsets.fromLTRB(
    inset,
    inset,
    inset,
    actions.isEmpty ? inset : 0,
  );
  final icon = state.icon;
  final align = compact ? TextAlign.start : TextAlign.center;
  final column = Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: compact
        ? CrossAxisAlignment.start
        : CrossAxisAlignment.center,
    children: [
      if (face.ascii && !compact) ...[
        _asciiVignette(face, icon, factor),
        SizedBox(height: m.gap * factor),
      ] else if (icon != null) ...[
        _emptyIcon(face, icon, factor),
        SizedBox(height: m.gap * factor),
      ],
      Text(
        state.title,
        heading: true,
        textAlign: align,
        style: TextStyle(
          fontFamily: face.comic
              ? face.fonts.headingOrSans
              : face.brutal
              ? face.fonts.controlOrSans
              : face.fonts.sans,
          fontSize: m.heading * type,
          color: Color(palette.foreground),
          fontWeight: m.weight,
          letterSpacing: m.tracking,
          height: m.leading,
        ),
      ),
      if (state.description case final description?) ...[
        SizedBox(height: m.descriptionGap * factor),
        Text(
          description,
          textAlign: align,
          style: TextStyle(
            fontFamily: face.fonts.sans,
            fontSize: m.description * type,
            fontWeight: face.brutal ? FontWeight.w500 : FontWeight.normal,
            color: Color(
              face.ascii || face.classic
                  ? palette.foreground
                  : palette.mutedForeground,
            ),
            height: m.descriptionLeading,
          ),
        ),
      ],
      if (actions.isNotEmpty)
        Padding(
          padding: EdgeInsets.only(top: m.actionGap * factor, bottom: inset),
          child: Wrap(
            alignment: compact ? WrapAlignment.start : WrapAlignment.center,
            spacing: m.actionSpacing,
            runSpacing: 8,
            children: actions,
          ),
        ),
    ],
  );
  if (state.variant == EmptyStateStyle.card ||
      !compact && (face.neon || face.classic)) {
    return Card(
      padding: padding,
      // Center fills the height of the row, Wrap stays at the top.
      child: compact
          ? column
          : face.shadcn
          ? Center(child: column)
          : Wrap(alignment: WrapAlignment.center, children: [column]),
    );
  }
  return Padding(padding: padding, child: column);
}

/// The icon of a card. Neubrutalism stamps it on a small yellow slab. NeuComic
/// prints it in red, and shouts it from a [burst] where the icon is the point.
Widget cardMark(
  ArcaneTheme theme,
  ArcaneGlyph icon, {
  double side = 44,
  bool danger = false,
  bool burst = false,
  IconSize? plain,
}) {
  final flat = plain == null ? icon : icon.sized(plain);
  if (!Skin.covers(theme)) return flat;
  final face = CardFace(theme);
  return switch (face.style) {
    ButtonStyleId.neubrutalism => _markSlab(face, icon, side, danger: danger),
    ButtonStyleId.neucomic => comicSymbol(face.inks, flat, burst: burst),
    _ => flat,
  };
}

Widget _markSlab(
  CardFace face,
  ArcaneGlyph icon,
  double side, {
  bool danger = false,
}) {
  final p = face.colors;
  final fill = danger ? p.destructive : p.primary;
  return Container(
    width: side,
    height: side,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: Color(fill),
      border: Border(color: Color(face.keyInk(fill)), width: 3),
      boxShadow: [BoxShadow(color: Color(face.edge), offsetX: 3, offsetY: 3)],
    ),
    child: Icon.catalogue(
      ({size = IconSize.md}) => icon.sized(size),
      size: icon.size,
      tint: Color(danger ? p.destructiveForeground : p.primaryForeground),
    ),
  );
}

Widget _emptyIcon(CardFace face, ArcaneGlyph icon, double factor) {
  final side =
      (face.shadcn
          ? 40
          : face.comic
          ? 84
          : 64) *
      factor;
  if (face.brutal) return _markSlab(face, icon, side);
  final p = face.colors;
  final int ink = switch (face.style) {
    ButtonStyleId.minimalism => Color(p.foreground).withOpacity(.6).value,
    ButtonStyleId.ascii ||
    ButtonStyleId.win95 ||
    ButtonStyleId.neon => p.mutedForeground,
    ButtonStyleId.shadcn => p.foreground,
    ButtonStyleId.neucomic => p.accentForeground,
    ButtonStyleId.neubrutalism || ButtonStyleId.knowledgeBase => p.primary,
    ButtonStyleId.arcane => p.mark,
    ButtonStyleId.studio => p.mutedForeground,
  };
  final IconSize glyph = !face.shadcn && !face.studio
      ? icon.size
      : factor < 1
      ? IconSize.sm
      : IconSize.md;
  final double height = switch (face.style) {
    ButtonStyleId.ascii => 27.6,
    ButtonStyleId.minimalism => 48,
    ButtonStyleId.win95 => 32,
    ButtonStyleId.neon => 31.6,
    ButtonStyleId.shadcn ||
    ButtonStyleId.neucomic ||
    ButtonStyleId.neubrutalism => side,
    ButtonStyleId.knowledgeBase || ButtonStyleId.arcane => 40,
    ButtonStyleId.studio => glyph.pixels,
  };
  return Container(
    width: face.comic || face.shadcn ? side : glyph.pixels,
    height: height,
    alignment: face.ascii || face.classic || face.neon
        ? Alignment.topCenter
        : Alignment.center,
    padding: face.minimal ? const EdgeInsets.only(top: 10) : null,
    decoration: face.shadcn
        ? BoxDecoration(color: Color(p.muted), borderRadius: Radius.md)
        : face.comic
        ? ComicDecoration(
            fill: p.accent,
            line: face.edge,
            edge: ComicEdge.burst,
          )
        : null,
    child: Icon.catalogue(
      ({size = IconSize.md}) => icon.sized(size),
      size: glyph,
      tint: Color(ink),
    ),
  );
}
