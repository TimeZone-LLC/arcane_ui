import 'dart:math' as math;

import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/compact.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';

typedef _RowMetrics = ({
  double x,
  double y,
  double gap,
  double icon,
  double iconHeight,
  double iconText,
  double text,
  double line,
  FontWeight weight,
  double tracking,
  double body,
  double bodyLine,
});

/// An accordion shares a frame between rows. A standalone disclosure
/// instead applies its variant to the entire expandable panel.
class DisclosureFace extends Skin {
  final bool accordion;
  final DisclosureVariant variant;
  const DisclosureFace._(super.theme, this.accordion, this.variant);

  static DisclosureFace? resolve(
    ArcaneTheme theme,
    bool accordion,
    DisclosureVariant variant,
  ) => Skin.covers(theme) ? DisclosureFace._(theme, accordion, variant) : null;

  ThemePalette get colors => palette;
  bool get wide => accordion && neon;
  bool get bevel =>
      classic && (accordion || variant == DisclosureVariant.filled);
  bool get leading => ascii || classic || studio;

  /// The plus and minus boxes of a Win95 tree.
  bool get boxed => classic;
  bool get bare => variant == DisclosureVariant.minimal;

  /// The heading of a quiet row is underlined on hover instead of filled.
  bool get underline =>
      minimal ||
      accordion && (shadcn || book) ||
      shadcn && bare ||
      classic && !bevel;

  /// Rules between rows in place of a gap.
  bool get ruled => !classic && (accordion || !neon);

  _RowMetrics get _m => accordion ? _row : _panel;

  _RowMetrics get _row => switch (style) {
    ButtonStyleId.ascii => _tree,
    ButtonStyleId.minimalism => (
      x: 0,
      y: 14,
      gap: 16,
      icon: 16,
      iconHeight: 20,
      iconText: 18,
      text: 15,
      line: 22 / 15,
      weight: FontWeight.w500,
      tracking: 0,
      body: 14,
      bodyLine: 20 / 14,
    ),
    ButtonStyleId.win95 => (
      x: 8,
      y: 6,
      gap: 8,
      icon: 11,
      iconHeight: 11,
      iconText: 14,
      text: 14,
      line: 16 / 14,
      weight: FontWeight.bold,
      tracking: 0,
      body: 14,
      bodyLine: 20 / 14,
    ),
    ButtonStyleId.neon => (
      x: 16,
      y: 14,
      gap: 16,
      icon: 16,
      iconHeight: 16,
      iconText: 16,
      text: 15,
      line: 1.45,
      weight: FontWeight.w600,
      tracking: 0,
      body: 15,
      bodyLine: 1.6,
    ),
    ButtonStyleId.shadcn => (
      x: 0,
      y: 16,
      gap: 16,
      icon: 16,
      iconHeight: 16,
      iconText: 16,
      text: 14,
      line: 20 / 14,
      weight: FontWeight.w500,
      tracking: 0,
      body: 14,
      bodyLine: 20 / 14,
    ),
    ButtonStyleId.neucomic => (
      x: 16,
      y: 16,
      gap: 12,
      icon: 24,
      iconHeight: 26,
      iconText: 16,
      text: 16,
      line: 1.35,
      weight: FontWeight.bold,
      tracking: .2,
      body: 15,
      bodyLine: 1.65,
    ),
    ButtonStyleId.neubrutalism => (
      x: 18,
      y: 14,
      gap: 12,
      icon: 24,
      iconHeight: 24,
      iconText: 16,
      text: 16,
      line: 1.5,
      weight: FontWeight.bold,
      tracking: 0,
      body: 15,
      bodyLine: 1.65,
    ),
    ButtonStyleId.knowledgeBase => (
      x: 0,
      y: 14,
      gap: 16,
      icon: 16,
      iconHeight: 16,
      iconText: 16,
      text: 18,
      line: 1.35,
      weight: FontWeight.w600,
      tracking: 0,
      body: 16,
      bodyLine: 1.6,
    ),
    ButtonStyleId.arcane => _house,
    ButtonStyleId.studio => _dense,
  };

  /// A row of a tree or a property grid behind its chevron.
  _RowMetrics get _dense => (
    x: controls.paddingX,
    y: math.max(0, (controls.heightMd - denseLine) / 2),
    gap: denseGap,
    icon: 14,
    iconHeight: 14,
    iconText: 14,
    text: denseText,
    line: denseLeading,
    weight: FontWeight.w600,
    tracking: 0,
    body: theme.bodySize,
    bodyLine: 1.5,
  );

  /// Rows and panels of the house family share one set of measures.
  _RowMetrics get _house => (
    x: controls.paddingX,
    y: controls.paddingX * .8,
    gap: 12,
    icon: math.min(theme.icons.size, 24),
    iconHeight: math.min(theme.icons.size, 24),
    iconText: math.min(theme.icons.size, 24),
    text: theme.bodySize,
    line: 1.4,
    weight: FontWeight.w600,
    tracking: 0,
    body: theme.bodySize,
    bodyLine: 1.6,
  );

  /// The mark takes three cells and the summary starts in the fifth.
  static const double _cell = 16 * Skin.cellWidth;
  static const _RowMetrics _tree = (
    x: 0,
    y: 9,
    gap: _cell,
    icon: 3 * _cell,
    iconHeight: 26,
    iconText: 16,
    text: 16,
    line: 26 / 16,
    weight: FontWeight.normal,
    tracking: 0,
    body: 16,
    bodyLine: 26 / 16,
  );

  _RowMetrics get _panel => switch (style) {
    ButtonStyleId.arcane => _house,
    ButtonStyleId.studio => _dense,
    ButtonStyleId.ascii => _tree,
    ButtonStyleId.minimalism => (
      x: 0,
      y: 10,
      gap: 16,
      icon: 16,
      iconHeight: 20,
      iconText: 18,
      text: 15,
      line: 22 / 15,
      weight: FontWeight.w500,
      tracking: 0,
      body: 15,
      bodyLine: 1.6,
    ),
    ButtonStyleId.win95 => (
      x: 2,
      y: 4,
      gap: 8,
      icon: 11,
      iconHeight: 11,
      iconText: 14,
      text: 14,
      line: 16 / 14,
      weight: FontWeight.normal,
      tracking: 0,
      body: 14,
      bodyLine: 20 / 14,
    ),
    ButtonStyleId.neon => (
      x: 14,
      y: 10,
      gap: 12,
      icon: 16,
      iconHeight: 16,
      iconText: 16,
      text: 15,
      line: 1.45,
      weight: FontWeight.w600,
      tracking: 0,
      body: 15,
      bodyLine: 1.6,
    ),
    ButtonStyleId.shadcn => (
      x: 12,
      y: 8,
      gap: 12,
      icon: 16,
      iconHeight: 16,
      iconText: 16,
      text: 14,
      line: 20 / 14,
      weight: FontWeight.w500,
      tracking: 0,
      body: 14,
      bodyLine: 20 / 14,
    ),
    ButtonStyleId.neucomic => (
      x: 16,
      y: 16,
      gap: 12,
      icon: 24,
      iconHeight: 26,
      iconText: 16,
      text: 16,
      line: 1.35,
      weight: FontWeight.bold,
      tracking: .2,
      body: 16,
      bodyLine: 1.65,
    ),
    ButtonStyleId.neubrutalism => (
      x: 18,
      y: 14,
      gap: 12,
      icon: 24,
      iconHeight: 24,
      iconText: 16,
      text: 16,
      line: 1.5,
      weight: FontWeight.bold,
      tracking: 0,
      body: 16,
      bodyLine: 1.65,
    ),
    ButtonStyleId.knowledgeBase => (
      x: 14,
      y: 10,
      gap: 12,
      icon: 16,
      iconHeight: 16,
      iconText: 16,
      text: 17,
      line: 1.4,
      weight: FontWeight.w600,
      tracking: 0,
      body: 16,
      bodyLine: 1.6,
    ),
  };

  double get gap => classic ? 3 : 0;
  double get iconGap => _m.gap;

  // Standalone glyphs take their advance and line box from the active font.
  double get iconWidth => _m.icon;
  double get iconHeight => _m.iconHeight;
  double get iconSize => _m.iconText;
  double get radius => switch (style) {
    ButtonStyleId.arcane || ButtonStyleId.studio => cornerMd,
    ButtonStyleId.neon => cornerSm,
    ButtonStyleId.shadcn when _boxed =>
      cornerMd - (variant == DisclosureVariant.bordered ? 1 : 0),
    ButtonStyleId.shadcn => cornerControl,
    _ => 0,
  };
  bool roundTopOnly(bool expanded) =>
      expanded && radius > 0 && (shadcn ? _boxed : !accordion && !bare);

  /// A frame or fill of its own keeps the heading off its edge.
  bool get _boxed =>
      !(ascii && variant == DisclosureVariant.bordered) &&
      !accordion &&
      (variant == DisclosureVariant.bordered ||
          variant == DisclosureVariant.filled);
  double get horizontal => bare
      ? 0
      : shadcn && accordion && variant == DisclosureVariant.bordered
      ? 16
      : _boxed
      ? math.max(_m.x, 10)
      : _m.x;
  double get vertical => _boxed ? math.max(_m.y, 6) : _m.y;

  int get iconInk => switch (style) {
    ButtonStyleId.ascii => colors.primary,
    ButtonStyleId.minimalism => colors.foreground,
    ButtonStyleId.shadcn || ButtonStyleId.studio => colors.mutedForeground,
    ButtonStyleId.knowledgeBase => colors.primary,
    ButtonStyleId.arcane => colors.inkOn(colors.card),
    ButtonStyleId.neon => colors.glow,
    _ => colors.foreground,
  };
  bool get _headed => !accordion && !bare && (neon || book);
  int get fill => bevel
      ? colors.card
      : !shadcn && variant == DisclosureVariant.filled || _headed
      ? (ascii ? colors.primaryContainer : colors.muted)
      : 0;
  int get hoverFill => switch (style) {
    ButtonStyleId.ascii => colors.accentContainer,
    ButtonStyleId.minimalism =>
      variant == DisclosureVariant.filled ? colors.accent : fill,
    ButtonStyleId.win95 =>
      !bevel
          ? 0
          : PaletteGenerator.blendColors(0xffffffff, fill, dark ? .07 : .3),
    ButtonStyleId.neon => colors.touched(fill),
    ButtonStyleId.shadcn =>
      accordion || bare
          ? fill
          : variant == DisclosureVariant.filled
          ? colors.accentHover
          : colors.accent,
    ButtonStyleId.neucomic => inks.hover,
    ButtonStyleId.neubrutalism => colors.muted,
    ButtonStyleId.knowledgeBase => _headed ? colors.accent : fill,
    ButtonStyleId.arcane => colors.muted,
    ButtonStyleId.studio => colors.accent,
  };
  int get heldFill => switch (style) {
    ButtonStyleId.neon => colors.touched(fill, held: true),
    ButtonStyleId.studio => denseHeld,
    ButtonStyleId.ascii => colors.successContainer,
    _ => hoverFill,
  };
  int get well => colors.input;

  String? mark(bool expanded) {
    if (minimal) return expanded ? '−' : '+';
    if (classic) return expanded ? '-' : '+';
    if (ascii ||
        (arcane || studio) && theme.icons.expand != const ThemeIcons().expand) {
      return expanded ? theme.icons.collapse : theme.icons.expand;
    }
    return null;
  }

  /// Turns of the chevron, which points down when it is not turned.
  double turns(bool expanded) => switch (style) {
    ButtonStyleId.ascii => 0,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => 0,
    ButtonStyleId.arcane => expanded && mark(true) == null ? .5 : 0,
    // In front of its row it points at the name until the row opens.
    ButtonStyleId.studio => expanded || mark(true) != null ? 0 : -.25,
    _ => expanded ? .5 : 0,
  };

  Widget frame(Widget child) {
    if (minimal && accordion && variant != DisclosureVariant.bordered) {
      return Container(
        decoration: BoxDecoration(border: panelBorder(outlineInk)),
        child: child,
      );
    }
    if (shadcn && variant == DisclosureVariant.filled) {
      return Container(
        decoration: BoxDecoration(
          color: Color(colors.muted),
          borderRadius: Radius.md,
        ),
        child: child,
      );
    }
    if (bare ||
        !bold &&
            !((neon || arcane) && accordion) &&
            variant != DisclosureVariant.bordered) {
      return child;
    }
    if (comic) {
      return Container(decoration: ComicDecoration.panel(inks), child: child);
    }
    if (ascii) {
      return AsciiFrame(horizontalPadding: 16, child: child);
    }
    final shadow = accordion ? 5.0 : 3.0;
    return Container(
      decoration: BoxDecoration(
        color: brutal || neon || arcane || studio ? Color(colors.card) : null,
        border: Border(
          color: Color(outlineInk),
          width: brutal
              ? 3
              : arcane || studio
              ? math.max(1, theme.borderWidth)
              : 1,
        ),
        borderRadius: neon || book
            ? Radius.sm
            : radius > 0
            ? Radius.md
            : null,
        boxShadow: [
          if (brutal)
            BoxShadow(
              color: Color(outlineInk),
              offsetX: shadow,
              offsetY: shadow,
            ),
          if (arcane) ...lift(),
        ],
      ),
      child: child,
    );
  }

  Widget get divider => ascii
      ? ArcaneSeparator.dashed(color: Color(outlineInk), margin: 0)
      : Container(
          height: brutal ? 3 : 1,
          color: Color(comic ? inks.rule : outlineInk),
        );

  // Replace inherited defaults only. Keep user-supplied typography and
  // arbitrary summary widgets intact.
  Widget typography(Widget child, {required bool summary}) {
    if (child is! Text ||
        child.role != TextRole.inline ||
        child.heading ||
        child.muted ||
        child.style != null ||
        child.size != null ||
        child.weight != null ||
        child.family != null ||
        child.color != null ||
        child.letterSpacing != null ||
        child.lineHeight != null ||
        child.fontStyle != null ||
        child.decoration != null) {
      return summary ? child : compactCopy(child, theme);
    }
    return Text(
      child.data,
      key: child.key,
      textAlign: child.textAlign,
      selectable: !summary && child.selectable,
      maxLines: child.maxLines,
      whiteSpace: child.whiteSpace,
      softWrap: child.softWrap,
      overflow: child.overflow,
      transform: child.transform,
      style: TextStyle(
        color: Color(
          !summary && (wide || shadcn)
              ? colors.mutedForeground
              : colors.foreground,
        ),
        fontSize: summary ? _m.text : _m.body,
        height: summary ? _m.line : _m.bodyLine,
        fontWeight: summary ? _m.weight : FontWeight.normal,
        fontFamily: !summary
            ? null
            : bold
            ? fonts.controlOrSans
            : accordion && neon
            ? fonts.headingOrSans
            : null,
        letterSpacing: summary ? _m.tracking : 0,
      ),
    );
  }

  /// Open content starts under the summary, joined to its mark by a branch.
  Widget _branch(Widget child, bool tree) {
    final body = typography(child, summary: false);
    final joined = tree && !accordion;
    return Container(
      padding: EdgeInsets.fromLTRB(horizontal, 0, horizontal, vertical + 3),
      child: joined
          ? DisclosureContent(child: body, showTreeLines: true)
          : Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(width: 4 * _cell),
                Expanded(child: body),
              ],
            ),
    );
  }

  Widget content(Widget child, bool tree) {
    if (ascii) return _branch(child, tree);
    final branch = !accordion && tree && (minimal || book || arcane || studio);
    final pad = accordion
        ? switch (style) {
            ButtonStyleId.minimalism => const EdgeInsets.only(bottom: 16),
            ButtonStyleId.win95 => const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 8,
            ),
            ButtonStyleId.neon => const EdgeInsets.fromLTRB(16, 0, 16, 16),
            ButtonStyleId.shadcn => EdgeInsets.fromLTRB(
              horizontal,
              4,
              horizontal,
              16,
            ),
            ButtonStyleId.neucomic => const EdgeInsets.fromLTRB(16, 0, 16, 16),
            ButtonStyleId.neubrutalism => const EdgeInsets.fromLTRB(
              18,
              0,
              18,
              18,
            ),
            ButtonStyleId.knowledgeBase => const EdgeInsets.only(bottom: 18),
            ButtonStyleId.ascii => EdgeInsets.zero,
            ButtonStyleId.arcane => EdgeInsets.fromLTRB(
              horizontal,
              2,
              horizontal,
              theme.gap,
            ),
            ButtonStyleId.studio => EdgeInsets.fromLTRB(
              horizontal + iconWidth + iconGap,
              2,
              horizontal,
              theme.gap,
            ),
          }
        : shadcn
        ? EdgeInsets.fromLTRB(
            horizontal,
            variant == DisclosureVariant.bordered ? 12 : 4,
            horizontal,
            12,
          )
        : bold
        ? EdgeInsets.fromLTRB(comic && tree ? 24 : 18, 0, 18, 18)
        : classic
        ? EdgeInsets.fromLTRB(tree ? 21 : horizontal, 2, horizontal, 6)
        : _headed
        ? EdgeInsets.all(book ? 14 : 16)
        : studio
        ? EdgeInsets.fromLTRB(
            horizontal + (branch ? 0 : iconWidth + iconGap),
            2,
            horizontal,
            _boxed ? theme.gap : 4,
          )
        : EdgeInsets.fromLTRB(
            tree && !branch ? 24 : horizontal,
            0,
            horizontal,
            _boxed ? 8 : 0,
          );
    final body = Container(
      padding: pad,
      child: DisclosureContent(
        child: typography(child, summary: false),
        showTreeLines: branch,
      ),
    );
    if (bevel) return beveled(colors, Bevel.pane, child: body);
    if (_headed ||
        shadcn && !accordion && variant == DisclosureVariant.bordered) {
      return Collection(gap: 0, children: [divider, body]);
    }
    return body;
  }
}
