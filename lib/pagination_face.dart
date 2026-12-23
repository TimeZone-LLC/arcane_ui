import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/src/text_width.dart';

/// Geometry and colors for numbered page controls in every style and size.
class PaginationFace extends Skin {
  final PaginationStyle variant;
  final PaginationSize size;
  const PaginationFace(
    super.theme, {
    this.variant = PaginationStyle.outline,
    this.size = PaginationSize.md,
  });

  static PaginationFace? resolve(
    ArcaneTheme theme, {
    PaginationStyle variant = PaginationStyle.outline,
    PaginationSize size = PaginationSize.md,
  }) => Skin.covers(theme)
      ? PaginationFace(theme, variant: variant, size: size)
      : null;

  bool get modern => simple;
  bool get print => bold;

  /// Pages without a frame or fill until they are hovered or current. The
  /// steps of a classic wizard stay push buttons.
  bool get quiet =>
      variant == PaginationStyle.ghost ||
      variant == PaginationStyle.simple && !classic;
  bool raised(bool current) => classic && (!quiet || current);

  double get gap => switch (style) {
    ButtonStyleId.ascii => 2,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => 2,
    ButtonStyleId.neon => 4,
    ButtonStyleId.shadcn => 4,
    ButtonStyleId.neucomic => 8,
    ButtonStyleId.neubrutalism => 8,
    ButtonStyleId.knowledgeBase => 4,
    ButtonStyleId.arcane => 4,
    ButtonStyleId.studio => 2,
  };

  double get radius => switch (style) {
    ButtonStyleId.neon => 4,
    ButtonStyleId.shadcn => cornerControl,
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.knowledgeBase => 0,
    ButtonStyleId.arcane || ButtonStyleId.studio => cornerSm,
    _ => 0,
  };

  double get height {
    final (double small, double medium, double large) = switch (style) {
      ButtonStyleId.ascii => (28, 32, 40),
      ButtonStyleId.minimalism => (32, 36, 40),
      ButtonStyleId.win95 => (24, 28, 34),
      ButtonStyleId.neon => (32, 40, 48),
      ButtonStyleId.shadcn => (32, 36, 40),
      ButtonStyleId.neucomic => (34, 40, 48),
      ButtonStyleId.neubrutalism => (36, 44, 52),
      ButtonStyleId.knowledgeBase => (30, 36, 44),
      ButtonStyleId.arcane || ButtonStyleId.studio => (
        controls.heightSm,
        controls.heightMd,
        controls.heightLg,
      ),
    };
    return switch (size) {
      PaginationSize.sm => small,
      PaginationSize.md => medium,
      PaginationSize.lg => large,
    };
  }

  double get fontSize {
    if (classic) return 14;
    final double base = ascii
        ? 16
        : minimal
        ? 13
        : book
        ? 15
        : arcane || studio
        ? controls.fontSize
        : 14;
    return switch (size) {
      PaginationSize.sm => base - 1,
      PaginationSize.md => base,
      PaginationSize.lg => base + 2,
    };
  }

  String get font => neon && variant != PaginationStyle.simple
      ? fonts.mono
      : fonts.controlOrSans;

  double get shadow => brutal && !quiet ? 3 : 0;

  /// The slab of the current page stays pushed down.
  bool sunk(bool current) => shadow > 0 && current;

  int weight(bool current) => switch (style) {
    ButtonStyleId.ascii => 400,
    ButtonStyleId.minimalism => current ? 700 : 400,
    ButtonStyleId.win95 => 400,
    ButtonStyleId.neon => 700,
    ButtonStyleId.shadcn => 500,
    ButtonStyleId.neucomic => 700,
    ButtonStyleId.neubrutalism => 700,
    ButtonStyleId.knowledgeBase => 600,
    ButtonStyleId.arcane => 600,
    ButtonStyleId.studio => current ? 600 : 400,
  };

  double width(String label) {
    final arrow = label == '←' || label == '→';
    final end = label == '«' || label == '»';
    return switch (style) {
      // Room for the marks, so a page keeps its place when it is chosen.
      ButtonStyleId.ascii => height + 12,
      ButtonStyleId.minimalism => end ? height + 6 : height,
      ButtonStyleId.win95 => height,
      ButtonStyleId.neon => height,
      ButtonStyleId.shadcn => end ? height + 6 : height,
      ButtonStyleId.neucomic => height,
      ButtonStyleId.neubrutalism => arrow ? height + 2 : height,
      ButtonStyleId.knowledgeBase => height,
      ButtonStyleId.arcane => height,
      ButtonStyleId.studio => height,
    };
  }

  bool get _drawn => simple || neon || book || arcane || studio;

  /// Shadcn draws the arrow of a worded step as a chevron beside it.
  ({ArcaneGlyph? lead, String text, ArcaneGlyph? tail}) words(String label) =>
      shadcn && label.startsWith('← ')
      ? (lead: glyph('←'), text: label.substring(2), tail: null)
      : shadcn && label.endsWith(' →')
      ? (
          lead: null,
          text: label.substring(0, label.length - 2),
          tail: glyph('→'),
        )
      : (lead: null, text: label, tail: null);

  /// Estimated width of a worded step with its text at [scale].
  double stepWidth(String label, double scale) {
    final ({ArcaneGlyph? lead, String text, ArcaneGlyph? tail}) parts = words(
      label,
    );
    final double padding = classic
        ? 8
        : studio
        ? 9
        : 12;
    return textWidth(
              parts.text,
              TextStyle(
                fontFamily: font,
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
              ),
            ) *
            scale +
        ((parts.lead ?? parts.tail) == null ? 0 : IconSize.sm.pixels + 4) +
        2 * (padding + borderWidth(false));
  }

  ArcaneGlyph? glyph(String label) => !_drawn
      ? null
      : switch (label) {
          '«' => ArcaneIcon.chevronsLeft(size: IconSize.sm),
          '»' => ArcaneIcon.chevronsRight(size: IconSize.sm),
          '←' => ArcaneIcon.chevronLeft(size: IconSize.sm),
          '→' => ArcaneIcon.chevronRight(size: IconSize.sm),
          _ => null,
        };

  bool get _filled => variant == PaginationStyle.filled;

  int ink(bool current, {bool hover = false, bool held = false}) {
    if (neon && held) {
      return palette.heldInk(ink(current, hover: true), fill(current));
    }
    if (ascii) {
      return current && _filled
          ? palette.background
          : held
          ? palette.success
          : current || hover
          ? palette.secondaryForeground
          : palette.foreground;
    }
    if (current && _filled && !classic) return palette.primaryForeground;
    switch (style) {
      case ButtonStyleId.minimalism:
        return current || hover || _filled
            ? palette.foreground
            : palette.mutedForeground;
      case ButtonStyleId.shadcn:
        if (hover) return palette.accentForeground;
        if (_filled) return palette.secondaryForeground;
        return palette.foreground;
      case ButtonStyleId.neon:
        return current
            ? palette.litInk
            : hover && !_filled
            ? palette.glow
            : palette.foreground;
      case ButtonStyleId.neucomic:
      case ButtonStyleId.neubrutalism:
        return Skin.readable(
          palette.foreground,
          Skin.over(fill(current, hover: hover), palette.background),
        );
      case ButtonStyleId.knowledgeBase:
        return current || hover || quiet ? palette.primary : palette.foreground;
      case ButtonStyleId.arcane:
        return current || hover
            ? palette.inkOn(palette.accent)
            : palette.foreground;
      case ButtonStyleId.ascii:
      case ButtonStyleId.win95:
      case ButtonStyleId.studio:
        return palette.foreground;
    }
  }

  int fill(bool current, {bool hover = false, bool held = false}) {
    if (ascii) {
      return current && _filled
          ? palette.secondaryForeground
          : held
          ? palette.successContainer
          : hover
          ? palette.accentContainer
          : 0;
    }
    if (neon && (hover || held)) {
      return palette.touched(fill(current), held: held);
    }
    if (current && _filled && !classic) return palette.primary;
    if (studio && !current && (hover || held)) {
      if (!_filled) return held ? palette.accentHover : palette.accent;
      final ButtonFace step = theme.buttonFace(
        ButtonVariant.secondary,
        ButtonSize.md,
      )!;
      return held ? step.heldFill : step.hoverFill;
    }
    if (!current && !hover) {
      if (quiet) return 0;
      if (_filled) return palette.secondary;
    }
    return switch (style) {
      ButtonStyleId.ascii => 0,
      ButtonStyleId.minimalism => hover ? palette.accent : 0,
      // A pressed button is a step away from the panel as well as sunken.
      ButtonStyleId.win95 => !current ? palette.card : edges.light,
      ButtonStyleId.neon => current ? palette.lit : 0,
      ButtonStyleId.shadcn =>
        current && quiet
            ? palette.accentHover
            : hover
            ? palette.accent
            : current || dark
            ? 0
            : palette.background,
      ButtonStyleId.neucomic =>
        current
            ? palette.primary
            : hover
            ? inks.hover
            : palette.card,
      ButtonStyleId.neubrutalism =>
        current
            ? palette.accent
            : hover
            ? palette.muted
            : palette.card,
      ButtonStyleId.knowledgeBase =>
        hover
            ? palette.muted
            : current
            ? palette.card
            : 0,
      ButtonStyleId.arcane =>
        current
            ? palette.accent
            : hover
            ? palette.muted
            : palette.card,
      ButtonStyleId.studio => current ? palette.accentContainer : 0,
    };
  }

  /// Weight of the rule a page stands on. The current folio of a book has a
  /// second one under its frame.
  double rule(bool current) => _filled
      ? 0
      : minimal
      ? (current
            ? 2
            : quiet
            ? 0
            : 1)
      : book && current
      ? 2
      : 0;
  int ruleInk(bool current) => book
      ? edge(current)
      : current
      ? palette.foreground
      : palette.input;

  double borderWidth(bool current) => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => 0,
    ButtonStyleId.neucomic => quiet && !current ? 0 : 2,
    ButtonStyleId.neubrutalism => quiet && !current ? 0 : 3,
    _ => 1,
  };

  int edge(bool current) {
    if (quiet && !current) return 0;
    return switch (style) {
      ButtonStyleId.ascii => 0,
      ButtonStyleId.minimalism => 0,
      ButtonStyleId.win95 => 0,
      ButtonStyleId.neon => current ? palette.litLine : palette.controlLine,
      ButtonStyleId.shadcn =>
        _filled || quiet
            ? 0
            : current
            ? palette.primary
            : palette.input,
      ButtonStyleId.neucomic => outlineInk,
      ButtonStyleId.neubrutalism => current ? keyInk(fill(true)) : outlineInk,
      ButtonStyleId.knowledgeBase => current ? palette.primary : palette.input,
      ButtonStyleId.arcane => current ? palette.mark : palette.input,
      ButtonStyleId.studio =>
        _filled
            ? 0
            : current
            ? palette.ring
            : palette.input,
    };
  }

  String caption(PageButton button) => !ascii || !button.current || _filled
      ? button.label!
      : quiet
      ? '‹${button.label}›'
      : '[${button.label}]';

  Widget get ellipsis {
    if (_drawn) {
      return SizedBox(
        width: height,
        height: height,
        child: Center(child: ArcaneIcon.ellipsis(size: IconSize.sm)),
      );
    }
    final dots = Text(
      '…',
      style: TextStyle(
        fontSize: fontSize,
        fontFamily: classic ? fonts.sans : null,
        color: Color(classic ? palette.foreground : palette.mutedForeground),
        height: switch (style) {
          ButtonStyleId.neucomic => 1.5,
          ButtonStyleId.neubrutalism => 1.7,
          ButtonStyleId.win95 => 16 / 14,
          _ => 1.6,
        },
      ),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      // Isolate the dots from the surrounding line height while preserving
      // their intrinsic width inside the wrapping page controls.
      child: classic ? dots : Wrap(children: [dots]),
    );
  }
}
