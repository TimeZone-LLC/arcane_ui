import 'package:arcane_ui/arcane_ui.dart';
import 'package:arcane_ui/comic_face.dart';
import 'package:arcane_ui/neon_face.dart';
import 'package:arcane_ui/src/bevel.dart';
import 'package:arcane_ui/src/skin.dart';
import 'package:arcane_ui/studio_face.dart';

/// The sidebar owns its header, navigation list, and footer geometry.
/// Other navigation landmarks (including a table of contents) are unaffected.
class SidebarFace extends Skin {
  const SidebarFace._(super.theme);

  static SidebarFace? resolve(ArcaneTheme theme) =>
      Skin.covers(theme) ? SidebarFace._(theme) : null;

  /// Space beside the words of a row in the families that follow the theme.
  double get rowPadding => studio ? densePad : controls.paddingX * .75;

  ThemePalette get colors => palette;
  int get edge => outlineInk;
  int get ink => colors.foreground;
  int get background => switch (style) {
    ButtonStyleId.ascii => colors.background,
    ButtonStyleId.minimalism => colors.background,
    ButtonStyleId.win95 => colors.input,
    ButtonStyleId.neon => colors.card,
    ButtonStyleId.shadcn => dark ? colors.card : colors.backgroundSecondary,
    ButtonStyleId.neucomic => colors.card,
    ButtonStyleId.neubrutalism => colors.card,
    ButtonStyleId.knowledgeBase => colors.backgroundSecondary,
    ButtonStyleId.arcane => PaletteGenerator.blendColors(
      colors.muted,
      colors.background,
      .5,
    ),
    ButtonStyleId.studio => colors.backgroundSecondary,
  };
  double get gap => switch (style) {
    ButtonStyleId.ascii => 8,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => 0,
    ButtonStyleId.neon => 4,
    ButtonStyleId.shadcn => 8,
    ButtonStyleId.neucomic => 4,
    ButtonStyleId.neubrutalism => 6,
    ButtonStyleId.knowledgeBase => 2,
    ButtonStyleId.arcane => 3,
    ButtonStyleId.studio => 2,
  };
  String get font => minimal ? fonts.controlOrSans : fonts.sans;

  /// Whether the collapse action and the submenus are rows, so only the current
  /// page stands out. NeuComic and Neubrutalism keep them as buttons, and Neon
  /// does so unless they are [inside] a sidebar.
  bool folds({required bool inside}) => !bold && (!neon || inside);

  /// Name of a group of rows, no larger than the rows under it. A [muted] name
  /// stands back from them.
  static Text plainTitle(String text, {bool muted = false}) =>
      Text(text, heading: !muted, muted: muted, size: FontSize.sm);

  /// The words of a [heading] in the type of this family.
  Widget title(String text, {bool muted = false}) => switch (style) {
    ButtonStyleId.ascii => Text(
      text,
      heading: true,
      style: TextStyle(
        fontFamily: font,
        fontSize: 14,
        height: 1.6,
        fontWeight: FontWeight.w600,
        color: Color(colors.secondaryForeground),
      ),
    ),
    ButtonStyleId.shadcn => Padding(
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
      child: Text(
        text,
        heading: !muted,
        style: TextStyle(
          fontFamily: font,
          fontSize: 12,
          height: 16 / 12,
          fontWeight: FontWeight.w500,
          letterSpacing: 0,
          color: Color(colors.mutedForeground),
        ),
      ),
    ),
    ButtonStyleId.knowledgeBase => Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 2),
      child: Text(
        text,
        heading: !muted,
        muted: muted,
        size: FontSize.sm,
        style: TextStyle(
          color: Color(colors.mutedForeground),
          fontSize: 15,
          height: 1.4,
          fontWeight: FontWeight.w600,
          smallCaps: true,
          letterSpacing: .5,
        ),
      ),
    ),
    ButtonStyleId.studio => Text(
      text,
      heading: !muted,
      style: TextStyle(
        fontFamily: font,
        fontSize: denseNote,
        height: 16 / 12,
        fontWeight: FontWeight.w600,
        color: Color(colors.mutedForeground),
      ),
    ),
    // Neubrutalism prints every label at full strength.
    _ => plainTitle(text, muted: muted && !brutal),
  };

  /// A [title] with an [icon] and its place above the rows. Minimalism and the
  /// house family have a design of their own only [inside] a sidebar.
  Widget heading(
    String text, {
    ArcaneGlyph? icon,
    bool muted = false,
    bool inside = true,
  }) => switch (style) {
    // Set apart from the row above it.
    ButtonStyleId.minimalism when inside => Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 2),
      child: Row(
        spacing: 8,
        children: [
          ?icon,
          Expanded(
            child: Text(
              text,
              heading: true,
              transform: TextTransform.uppercase,
              style: TextStyle(
                color: Color(colors.mutedForeground),
                fontFamily: font,
                fontSize: 11,
                height: 16 / 11,
                letterSpacing: .66,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    ),
    // A heading starts where the text of its rows starts.
    ButtonStyleId.arcane when inside => Padding(
      padding: EdgeInsets.fromLTRB(rowPadding, theme.gap * .5, rowPadding, 2),
      child: beside(icon, title(text, muted: muted)),
    ),
    ButtonStyleId.studio => Padding(
      padding: EdgeInsets.fromLTRB(rowPadding, 6, rowPadding, 4),
      child: beside(icon, title(text, muted: muted), gap: denseGap),
    ),
    ButtonStyleId.neon => beside(
      icon,
      Padding(
        padding: const EdgeInsets.fromLTRB(11, 10, 11, 2),
        child: Text(
          text,
          transform: TextTransform.uppercase,
          style: TextStyle(
            fontFamily: fonts.mono,
            fontSize: 11,
            height: 1.5,
            letterSpacing: .55,
            fontWeight: FontWeight.w700,
            color: Color(colors.mutedForeground),
          ),
        ),
      ),
    ),
    ButtonStyleId.neucomic => beside(
      icon,
      Padding(
        padding: const EdgeInsets.fromLTRB(2, 10, 0, 4),
        child: comicCaption(theme, text),
      ),
    ),
    // The words bring the room beside them.
    ButtonStyleId.shadcn when icon != null => beside(
      Padding(
        padding: const EdgeInsets.only(left: 8),
        child: icon.sized(IconSize.xs),
      ),
      title(text, muted: muted),
      gap: 0,
    ),
    _ => beside(icon, title(text, muted: muted)),
  };

  static Widget beside(Widget? icon, Widget name, {double gap = 6}) =>
      icon == null
      ? name
      : Wrap(
          spacing: gap,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [icon, name],
        );

  /// Name of a group of rows in a menu.
  Widget menuHeading(String text) => switch (style) {
    ButtonStyleId.minimalism => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
      child: Text(
        text,
        heading: true,
        style: TextStyle(
          color: Color(ink),
          fontFamily: font,
          fontSize: 13,
          height: 20 / 13,
          fontWeight: FontWeight.w700,
        ),
      ),
    ),
    ButtonStyleId.arcane => Padding(
      padding: EdgeInsets.symmetric(horizontal: rowPadding),
      child: title(text),
    ),
    _ => heading(text),
  };

  /// Space between the rows of one list.
  double get rowGap => switch (style) {
    ButtonStyleId.win95 => 0,
    ButtonStyleId.shadcn || ButtonStyleId.studio => 2,
    _ => 4,
  };

  /// How far the rows of an open submenu start behind its name. Neon moves them
  /// only [inside] a sidebar.
  double submenuInset({required bool inside}) => switch (style) {
    ButtonStyleId.arcane => 28,
    ButtonStyleId.neon when inside => 28,
    // The labels line up with those of rows that have a mark.
    ButtonStyleId.knowledgeBase || ButtonStyleId.shadcn => 24,
    _ => 0,
  };

  /// Places the note of a menu item under its label, past its [icon]. Null
  /// where the note starts at the edge of the item.
  EdgeInsets? noteInset(ArcaneGlyph icon) => switch (style) {
    ButtonStyleId.neon => const EdgeInsets.only(left: 39),
    ButtonStyleId.neucomic => const EdgeInsets.only(left: 42, bottom: 6),
    ButtonStyleId.neubrutalism => EdgeInsets.fromLTRB(
      24.6 + icon.size.pixels,
      0,
      15,
      12,
    ),
    ButtonStyleId.knowledgeBase => const EdgeInsets.only(left: 34),
    ButtonStyleId.win95 => const EdgeInsets.only(left: 28, bottom: 3),
    ButtonStyleId.arcane => EdgeInsets.fromLTRB(
      rowPadding + IconSize.sm.pixels + 8,
      0,
      rowPadding,
      6,
    ),
    _ => null,
  };

  Widget _label(Widget child, {required bool header}) {
    if (child is! Text ||
        child.style != null ||
        child.role != TextRole.inline ||
        child.size != null ||
        child.family != null ||
        child.heading ||
        child.muted ||
        child.color != null ||
        child.weight != null) {
      return child;
    }
    return Text(
      child.data,
      key: child.key,
      textAlign: child.textAlign,
      selectable: child.selectable,
      softWrap: child.softWrap,
      maxLines: child.maxLines,
      overflow: child.overflow,
      transform: child.transform,
      decoration: child.decoration,
      fontStyle: child.fontStyle,
      whiteSpace: child.whiteSpace,
      letterSpacing: child.letterSpacing,
      style: TextStyle(
        color: Color(ink),
        fontFamily: header && (bold || arcane) ? fonts.headingOrSans : font,
        fontSize: minimal
            ? 13
            : !header && bold
            ? 14
            : arcane
            ? (header ? theme.bodySize + 1 : theme.controls.fontSize)
            : studio
            ? (header ? theme.bodySize + 1 : denseNote)
            : header && comic
            ? 27.2
            : header && brutal
            ? 20
            : header && book
            ? 19
            : shadcn
            ? (header ? 14 : 12)
            : theme.bodySize,
        height:
            child.lineHeight?.scale ??
            (classic
                ? 16 / 14
                : bold
                ? (header ? (comic ? 1.1 : 1.4) : (comic ? 1.5 : 1.7))
                : studio
                ? 1.4
                : 1.6),
        fontWeight: !header
            ? FontWeight.normal
            : brutal
            ? FontWeight.w800
            : minimal
            ? FontWeight.w700
            : book || shadcn || arcane || studio
            ? FontWeight.w600
            : FontWeight.normal,
      ),
    );
  }

  Widget _header(Widget child, bool compact) {
    final label = _label(child, header: true);
    if (classic) {
      return beveled(
        colors,
        Bevel.band,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        child: label,
      );
    }
    final pad = compact
        ? 4.0
        : neon
        ? 12.0
        : simple
        ? 8.0
        : book || arcane
        ? 14.0
        : 16.0;
    return Container(
      alignment: bold && label is Text ? Alignment.centerLeft : null,
      padding: comic && !compact
          ? const EdgeInsets.symmetric(vertical: 20, horizontal: 18)
          : shadcn && !compact
          ? const EdgeInsets.symmetric(vertical: 12, horizontal: 16)
          : studio && !compact
          ? EdgeInsets.symmetric(vertical: 9, horizontal: denseInset)
          : EdgeInsets.all(pad),
      child: label,
    );
  }

  Widget panel(ArcaneSidebar sidebar, List<Widget> items, bool compact) {
    final pad = compact
        ? 2.0
        : classic
        ? 2.0
        : simple
        ? 8.0
        : studio
        ? 6.0
        : 12.0;
    final body = Collection(
      gap: 0,
      children: [
        if (sidebar.header case final header?) ...[
          _header(header, compact),
          if (!ascii && !classic && !comic)
            Container(height: brutal ? 3 : 1, color: Color(edge)),
        ],
        Padding(
          padding: EdgeInsets.fromLTRB(pad, comic ? 0 : pad, pad, pad),
          child: Collection(gap: gap, children: items),
        ),
        if (sidebar.footer case final footer? when classic)
          beveled(
            colors,
            Bevel.band,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
            child: _label(footer, header: false),
          )
        else if (sidebar.footer case final footer?) ...[
          if (brutal || studio)
            Container(height: brutal ? 3 : 1, color: Color(edge)),
          Container(
            alignment: bold && footer is Text ? Alignment.centerLeft : null,
            padding: compact
                ? const EdgeInsets.all(4)
                : shadcn
                ? const EdgeInsets.fromLTRB(16, 4, 16, 12)
                : simple
                ? const EdgeInsets.all(8)
                : bold
                ? const EdgeInsets.fromLTRB(16, 12, 16, 16)
                : EdgeInsets.symmetric(
                    vertical: studio ? 4 : 10,
                    horizontal: 12,
                  ),
            child: _label(footer, header: false),
          ),
        ],
      ],
    );
    if (comic) {
      return Container(decoration: ComicDecoration.panel(inks), child: body);
    }
    if (brutal) {
      return Container(
        decoration: BoxDecoration(
          color: Color(background),
          border: Border(color: Color(edge), width: 3),
          boxShadow: [BoxShadow(color: Color(edge), offsetX: 5, offsetY: 5)],
        ),
        child: body,
      );
    }
    final right = sidebar.rightSide;
    if (classic) {
      final ClassicEdges e = edges;
      Widget line(
        int color, {
        double? left,
        double? top,
        double? right,
        double? bottom,
      }) => Positioned(
        left: left,
        top: top,
        right: right,
        bottom: bottom,
        width: left != null && right != null ? null : 1,
        height: top != null && bottom != null ? null : 1,
        child: Container(color: Color(color)),
      );
      // A tree well as tall as the panel, however few rows it holds.
      return Container(
        color: Color(background),
        child: Stack(
          children: [
            Padding(padding: const EdgeInsets.all(2), child: body),
            line(e.highlight, left: 0, right: 0, bottom: 0),
            line(e.highlight, top: 0, bottom: 0, right: 0),
            line(e.light, left: 1, right: 1, bottom: 1),
            line(e.light, top: 1, bottom: 1, right: 1),
            line(e.shade, left: 0, right: 0, top: 0),
            line(e.shade, top: 0, bottom: 0, left: 0),
            line(e.dark, left: 1, right: 1, top: 1),
            line(e.dark, top: 1, bottom: 1, left: 1),
          ],
        ),
      );
    }
    return Container(
      color: Color(background),
      child: Stack(
        children: [
          Padding(
            padding: EdgeInsets.only(left: right ? 1 : 0, right: right ? 0 : 1),
            child: body,
          ),
          // A panel laid over its rule would show the rule at every edge that
          // falls between two pixels.
          Positioned(
            top: 0,
            bottom: 0,
            width: 1,
            right: right ? null : 0,
            left: right ? 0 : null,
            child: Container(color: Color(edge)),
          ),
        ],
      ),
    );
  }
}

/// Place of a row among its siblings in a terminal tree.
enum SidebarBranch { fork, end }

class SidebarButton extends Button {
  final SidebarFace face;
  final bool selected;

  /// Secondary text at the end of the row.
  final String? detail;

  /// Muted line under the label, and the room above and below the two.
  final String? note;
  double get noteSize => face.studio ? face.denseNote : 13;
  double get noteLine => face.studio ? 16 : 18;
  double get noteRoom => face.studio ? 5 : 8;
  int get noteWeight => face.studio ? 400 : 500;

  /// Null for a row outside a navigation tree.
  final SidebarBranch? branch;

  /// Whether the row belongs to a submenu.
  final bool nested;

  /// Whether a rule divides the row from the next one.
  final bool divided;

  /// A row of a dropdown, which marks the active row the way menus do.
  final bool menu;

  /// The levels above a terminal row, true where the line of a level goes on.
  final List<bool> rails;

  /// Whether the rows under this one show. Terminal and Win95 trees mark the
  /// state in front of the label. Null for a row without children.
  final bool? open;
  SidebarButton(
    this.face,
    Button source, {
    required this.selected,
    this.branch,
    this.rails = const [],
    this.detail,
    this.nested = false,
    this.divided = true,
    this.menu = false,
    this.note,
    this.open,
  }) : super(
         variant: source.variant,
         semanticLabel: source.semanticLabel,
         label: source.label,
         icon: source.icon,
         iconPosition: source.iconPosition,
         disabled: source.disabled,
         fullWidth: true,
         size: source.size,
         href: source.href,
         onPressed: source.onPressed,
         onNavigate: source.onNavigate,
       );
  bool get compact => label == null;
  bool get tree => face.ascii && !compact && branch == null;

  /// Characters in front of a terminal row that opens or closes others.
  String? get mark => !tree || open == null
      ? null
      : open!
      ? face.theme.icons.collapse
      : face.theme.icons.expand;

  /// Whether lines join this row to its siblings.
  bool get joined => face.ascii && !compact && branch != null;
  String get prefix => mark ?? (selected ? activePrefix : ' ·');

  /// Mark of the selected row and of the row under the pointer.
  String get activePrefix => mark ?? ' ▸';

  /// The line of the deepest level and the start of the label after it.
  double get stem => 12 + 16.0 * rails.length;
  double get lead => stem + 21;
  double get arm => 11;

  /// Viewports up to this width enlarge the shorter rows to a 44px target.
  /// Studio only asks for a finger, since its windows are often narrow.
  int? get touchBreakpoint => height >= 44 || face.studio
      ? null
      : face.ascii
      ? 720
      : 900;

  double heightFor(double viewportWidth) =>
      viewportWidth <= (touchBreakpoint ?? -1) ? 44 : height;

  double get height => compact && !face.studio
      ? 32
      : switch (face.style) {
          ButtonStyleId.ascii => 32,
          ButtonStyleId.minimalism => 32,
          ButtonStyleId.win95 => 22,
          ButtonStyleId.neon => 36,
          ButtonStyleId.shadcn => 32,
          ButtonStyleId.neucomic => 40,
          ButtonStyleId.neubrutalism => 46,
          ButtonStyleId.knowledgeBase => 34,
          ButtonStyleId.arcane => face.controls.heightSm,
          ButtonStyleId.studio => face.controls.heightMd,
        };

  /// Marks in the measure of the label, or null to keep their own size.
  double? get iconSize => face.shadcn ? 16 : null;
  double get fontSize => switch (face.style) {
    ButtonStyleId.ascii => 14,
    ButtonStyleId.minimalism => 13,
    ButtonStyleId.win95 => 14,
    ButtonStyleId.neon => 14,
    ButtonStyleId.shadcn => 14,
    ButtonStyleId.neucomic => 15,
    ButtonStyleId.neubrutalism => 15,
    ButtonStyleId.knowledgeBase => 15,
    ButtonStyleId.arcane => face.controls.fontSize,
    ButtonStyleId.studio => face.denseText,
  };
  double get line => switch (face.style) {
    ButtonStyleId.win95 => 16 / 14,
    ButtonStyleId.minimalism => 20 / 13,
    ButtonStyleId.shadcn => 20 / 14,
    ButtonStyleId.studio => face.denseLeading,
    _ => 1.4,
  };
  double get gap => switch (face.style) {
    ButtonStyleId.ascii => 6.74,
    ButtonStyleId.neucomic => 9.6,
    ButtonStyleId.neubrutalism => 9.6,
    ButtonStyleId.win95 => 6,
    ButtonStyleId.studio => face.denseGap,
    _ => 8,
  };
  double get pad => compact
      ? 0
      : switch (face.style) {
          ButtonStyleId.ascii => 0,
          ButtonStyleId.minimalism => 8,
          ButtonStyleId.win95 => 6,
          ButtonStyleId.neon => 10,
          ButtonStyleId.shadcn => 8,
          ButtonStyleId.neucomic => 10,
          ButtonStyleId.neubrutalism => 12,
          ButtonStyleId.knowledgeBase => 10,
          ButtonStyleId.arcane => face.rowPadding,
          ButtonStyleId.studio => face.rowPadding,
        };

  /// Room after the text, which keeps a detail off the end of the highlight.
  double get endPad => face.ascii && detail != null ? 8 : pad;

  /// Keeps a detail that wraps below its label clear of the rule.
  double get padY => face.minimal && detail != null ? 6 : 0;

  /// Added at the start of a nested row. Minimalism and Studio take a step past
  /// the icon and the gap that precede the name of its parent.
  double get indent => !nested || compact
      ? 0
      : face.minimal
      ? 40
      : face.classic
      ? 18
      : face.studio
      ? IconSize.sm.pixels + face.denseGap
      : 0;

  /// Whether a Win95 row hangs from the node above it.
  bool get hangs => face.classic && indent > 0;
  double get radius => switch (face.style) {
    ButtonStyleId.neon => 4,
    ButtonStyleId.shadcn => face.cornerSm,
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.knowledgeBase => 0,
    ButtonStyleId.arcane || ButtonStyleId.studio => face.cornerSm,
    _ => 0,
  };
  double get border => switch (face.style) {
    ButtonStyleId.neon => 1,
    ButtonStyleId.neucomic => 2,
    ButtonStyleId.neubrutalism => 3,
    _ => 0,
  };

  /// Depth of the slab under the selected row.
  double get shadow => face.brutal && selected ? 3 : 0;
  String get font => face.bold ? face.fonts.controlOrSans : face.font;
  int get weight => switch (face.style) {
    ButtonStyleId.ascii => mark != null ? 600 : 400,
    ButtonStyleId.minimalism => selected ? 700 : 400,
    ButtonStyleId.win95 => 400,
    ButtonStyleId.neon => selected ? 600 : 400,
    ButtonStyleId.shadcn => selected ? 500 : 400,
    ButtonStyleId.neucomic => 700,
    ButtonStyleId.neubrutalism => 700,
    ButtonStyleId.knowledgeBase => selected ? 600 : 400,
    ButtonStyleId.arcane => selected ? 600 : 400,
    ButtonStyleId.studio => selected ? 600 : 400,
  };
  int get selectedFill => switch (face.style) {
    ButtonStyleId.ascii => face.colors.primaryContainer,
    ButtonStyleId.minimalism => 0,
    ButtonStyleId.win95 => face.colors.primary,
    ButtonStyleId.neon => face.colors.latched(face.colors.card),
    ButtonStyleId.shadcn => face.colors.accentHover,
    ButtonStyleId.neucomic => face.inks.tone,
    ButtonStyleId.neubrutalism => face.colors.primary,
    ButtonStyleId.knowledgeBase => face.colors.background,
    ButtonStyleId.arcane => face.colors.accent,
    ButtonStyleId.studio => face.colors.accentContainer,
  };
  int get fill => selected ? selectedFill : 0;

  /// Fill under the pointer. Neubrutalism answers with its outline, the
  /// terminal tree with its branch marks and the Win95 tree with an underline.
  int get hoverFill => face.neon
      ? face.colors.touched(fill)
      : selected
      ? fill
      : switch (face.style) {
          ButtonStyleId.ascii => 0,
          ButtonStyleId.minimalism => face.colors.accent,
          ButtonStyleId.win95 => 0,
          ButtonStyleId.neon => fill,
          ButtonStyleId.shadcn => face.colors.accent,
          ButtonStyleId.neucomic => face.inks.hover,
          ButtonStyleId.neubrutalism =>
            menu ? face.colors.primary : face.colors.muted,
          ButtonStyleId.knowledgeBase => face.colors.secondary,
          ButtonStyleId.arcane => PaletteGenerator.blendColors(
            face.colors.accent,
            face.colors.muted,
            .5,
          ),
          ButtonStyleId.studio => face.colors.accent,
        };
  int get heldFill => face.neon
      ? face.colors.touched(fill, held: true)
      : face.studio && !selected
      ? face.denseHeld
      : hoverFill;
  int get hoverInk => face.brutal && menu ? face.colors.primaryForeground : ink;

  /// Outline under the pointer in the bold families.
  int get hoverEdge => face.brutal && menu ? face.keyInk(hoverFill) : face.edge;
  int get ink => switch (face.style) {
    ButtonStyleId.ascii =>
      selected
          ? face.colors.primary
          : mark != null
          ? face.colors.secondaryForeground
          : face.ink,
    ButtonStyleId.minimalism => face.ink,
    ButtonStyleId.win95 => selected ? face.colors.primaryForeground : face.ink,
    ButtonStyleId.neon => selected ? face.colors.glow : face.ink,
    ButtonStyleId.shadcn => selected ? face.colors.accentForeground : face.ink,
    ButtonStyleId.neucomic => face.ink,
    ButtonStyleId.neubrutalism =>
      selected ? face.colors.primaryForeground : face.ink,
    ButtonStyleId.knowledgeBase => selected ? face.colors.primary : face.ink,
    ButtonStyleId.arcane =>
      selected ? face.colors.inkOn(face.colors.accent) : face.ink,
    ButtonStyleId.studio => face.ink,
  };

  /// Rule under a row. The one under the current page is ink, the others
  /// divide the rows of a group.
  double get rule => !face.minimal
      ? 0
      : selected
      ? 2
      : compact || !divided
      ? 0
      : 1;
  int get ruleInk => selected ? face.colors.foreground : face.colors.border;
  double get detailSize => face.minimal
      ? 12
      : face.studio
      ? face.denseNote
      : fontSize;
  int get heldInk => face.neon ? face.colors.heldInk(ink, fill) : ink;
  int get detailInk => selected ? ink : face.colors.mutedForeground;

  /// Comic lettering is for names. What follows them is set like body text.
  String get detailFont => face.comic ? face.font : font;
  int get detailWeight => face.comic
      ? 500
      : face.studio
      ? 400
      : weight;
  int get edge => !selected
      ? 0
      : switch (face.style) {
          ButtonStyleId.neon => face.colors.ring,
          _ => face.keyInk(selectedFill),
        };
}
